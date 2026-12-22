import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/plus/plus_state.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/ui/screens/plus_screen.dart';

Map<String, dynamic> _plans({bool play = true, bool card = true, bool manual = true}) => {
      'plans': [
        {'code': 'free', 'priceCents': 0, 'currency': 'USD', 'features': []},
        {'code': 'monthly', 'priceCents': 299, 'currency': 'USD', 'features': [
          {'titleAr': 'كل أنماط النافذة العائمة', 'titleEn': 'All overlay styles', 'freeIncluded': false, 'plusIncluded': true},
          {'titleAr': 'أيقونات بديلة', 'titleEn': 'Alternate icons', 'freeIncluded': false, 'plusIncluded': true},
        ]},
        {'code': 'yearly', 'priceCents': 2499, 'currency': 'USD', 'features': []},
        {'code': 'lifetime', 'priceCents': 5999, 'currency': 'USD', 'features': []},
      ],
      'paymentMethods': [
        {'id': 'play_billing', 'enabled': play, 'channel': 'store', 'labelAr': 'Google Play', 'labelEn': 'Google Play'},
        {'id': 'hosted_card', 'enabled': card, 'channel': 'external', 'labelAr': 'بطاقة مصرفية', 'labelEn': 'Bank card'},
        {'id': 'manual_transfer', 'enabled': manual, 'channel': 'external', 'labelAr': 'تحويل يدوي', 'labelEn': 'Manual transfer', 'options': [
          {'id': 'bank', 'labelAr': 'حوالة بنكية', 'labelEn': 'Bank transfer', 'instructionsAr': 'حوّل إلى الحساب 123', 'instructionsEn': 'Send to account 123'}
        ]},
        {'id': 'redeem_code', 'enabled': true, 'channel': 'any', 'labelAr': 'كود', 'labelEn': 'Code'},
      ],
    };

Map<String, dynamic> _overview({
  String source = 'external',
  bool signedIn = true,
  Map<String, dynamic>? membership,
  Map<String, dynamic>? plans,
  String? membershipError,
}) =>
    {
      'plansJson': jsonEncode(plans ?? _plans()),
      'membershipJson': membership == null ? null : jsonEncode({'membership': membership}),
      'membershipError': membershipError,
      'signedIn': signedIn,
      'installSource': source,
      'playPrices': source == 'play' ? {'monthly': '\$2.99', 'yearly': '\$24.99', 'lifetime': '\$59.99'} : {},
    };

class _FakeGateway implements PlusGateway {
  _FakeGateway(this.data);
  Map<String, dynamic> data;
  final calls = <String>[];
  @override
  Future<Map<String, dynamic>> overview() async => data;
  @override
  Future<Map<String, dynamic>> purchasePlay(String planCode) async {
    calls.add('play:$planCode');
    return {'status': 'success'};
  }
  @override
  Future<Map<String, dynamic>> restorePlay() async {
    calls.add('restore');
    return {'status': 'nothing_to_restore'};
  }
  @override
  Future<Map<String, dynamic>> startCheckout(String planCode) async {
    calls.add('checkout:$planCode');
    return {'status': 'opened'};
  }
  @override
  Future<Map<String, dynamic>> redeem(String code) async {
    calls.add('redeem:$code');
    throw PlatformException(code: 'INVALID_CODE');
  }
  @override
  Future<Map<String, dynamic>> manualRequest(String o, String p, String r, String n) async {
    calls.add('manual:$o:$p:$r');
    return {'status': 'submitted'};
  }
}

Future<void> _loadFonts() async {
  Future<void> load(String family, String path, {int weight = 400}) async {
    final bytes = File(path).readAsBytesSync();
    final loader = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
  await load('IBMPlexSansArabic', 'assets/fonts/IBMPlexSansArabic-Medium.ttf');
  await load('MaterialIcons', '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
}

Widget _host(PlusGateway g, {bool ar = true, bool dark = false}) {
  final palette = SakeenahSanctuaryPalette.resolve(
    mode: dark ? SakeenahThemeMode.obsidianNight : SakeenahThemeMode.clayLight,
    platformBrightness: dark ? Brightness.dark : Brightness.light,
    now: DateTime(2026, 12, 22, 12),
  );
  return MaterialApp(
    theme: ThemeData(useMaterial3: true, fontFamily: 'IBMPlexSansArabic'),
    locale: Locale(ar ? 'ar' : 'en'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(
      backgroundColor: palette.canvas,
      body: PlusScreen(palette: palette, isArabic: ar, onBack: () {}, onOpenSettings: () {}, gateway: g),
    ),
  );
}

void main() {
  group('PlusState.parse', () {
    test('old server without paymentMethods yields no purchasable methods', () {
      final plans = _plans()..remove('paymentMethods');
      final s = PlusState.parse(_overview(plans: plans));
      expect(s.methods, isEmpty);
      expect(s.canPurchase, isFalse);
      expect(s.plans.where((p) => p.isPaid).length, 3);
    });

    test('Play-installed builds only offer store + code channels (Play policy)', () {
      final s = PlusState.parse(_overview(source: 'play'));
      expect(s.availableMethods.map((m) => m.id), ['play_billing', 'redeem_code']);
    });

    test('sideloaded builds offer external channels but never Play Billing', () {
      final s = PlusState.parse(_overview());
      expect(s.availableMethods.map((m) => m.id), ['hosted_card', 'manual_transfer', 'redeem_code']);
    });

    test('disabled channels are never offered', () {
      final s = PlusState.parse(_overview(plans: _plans(card: false, manual: false)));
      expect(s.availableMethods.map((m) => m.id), ['redeem_code']);
    });

    test('membership states', () {
      final plus = PlusState.parse(_overview(membership: {'planCode': 'yearly', 'isPlus': true, 'effectiveStatus': 'active', 'expiresAt': '2027-12-22T00:00:00.000Z'}));
      expect(plus.isPlus, isTrue);
      expect(plus.isLifetime, isFalse);
      expect(plus.expiresAt, isNotNull);
      final life = PlusState.parse(_overview(membership: {'planCode': 'lifetime', 'isPlus': true, 'effectiveStatus': 'active'}));
      expect(life.isLifetime, isTrue);
      final expired = PlusState.parse(_overview(membership: {'planCode': 'monthly', 'isPlus': true, 'effectiveStatus': 'expired'}));
      expect(expired.isPlus, isFalse);
      final unverified = PlusState.parse(_overview(membershipError: 'offline'));
      expect(unverified.unverified, isTrue);
      expect(unverified.isPlus, isFalse);
    });

    test('malformed payloads do not throw', () {
      final s = PlusState.parse({'plansJson': '{oops', 'membershipJson': 5});
      expect(s.plans, isEmpty);
      expect(s.isPlus, isFalse);
    });

    test('every error code has a localized message', () {
      for (final code in ['SIGN_IN_REQUIRED', 'INVALID_CODE', 'NETWORK', 'UNKNOWN_X']) {
        expect(plusErrorMessage(code, isArabic: true), isNotEmpty);
        expect(plusErrorMessage(code, isArabic: false), isNotEmpty);
      }
    });
  });

  group('PlusScreen', () {
    testWidgets('sideload: card checkout starts for the selected plan', (tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      final g = _FakeGateway(_overview());
      await tester.pumpWidget(_host(g));
      await tester.pumpAndSettle();
      expect(find.text('سكينة بلس'), findsWidgets);
      expect(find.text('المتابعة إلى الدفع الآمن'), findsOneWidget);
      expect(find.text('اشترك عبر Google Play'), findsNothing);
      await tester.tap(find.text('شهري'));
      await tester.pump();
      await tester.tap(find.text('المتابعة إلى الدفع الآمن'));
      await tester.pumpAndSettle();
      expect(g.calls, ['checkout:monthly']);
    });

    testWidgets('Play build: only Play Billing is shown, restore available', (tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      final g = _FakeGateway(_overview(source: 'play'));
      await tester.pumpWidget(_host(g, ar: false));
      await tester.pumpAndSettle();
      expect(find.text('Subscribe with Google Play'), findsOneWidget);
      expect(find.text('Bank card'), findsNothing);
      expect(find.text('Manual transfer'), findsNothing);
      expect(find.text('\$24.99'), findsOneWidget);
      await tester.tap(find.text('Subscribe with Google Play'));
      await tester.pumpAndSettle();
      expect(g.calls, ['play:yearly']);
      await tester.ensureVisible(find.text('Restore purchases'));
      await tester.pump();
      await tester.tap(find.text('Restore purchases'));
      await tester.pumpAndSettle();
      expect(g.calls.last, 'restore');
    });

    testWidgets('guest sees sign-in prompt and no purchase controls', (tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_host(_FakeGateway(_overview(signedIn: false))));
      await tester.pumpAndSettle();
      expect(find.text('اربط حساب Google أولاً'), findsOneWidget);
      expect(find.text('المتابعة إلى الدفع الآمن'), findsNothing);
    });

    testWidgets('invalid redeem code shows a localized error', (tester) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      final g = _FakeGateway(_overview());
      await tester.pumpWidget(_host(g));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'ABCD-1234');
      await tester.tap(find.text('تفعيل'));
      await tester.pumpAndSettle();
      expect(find.text('الكود غير صحيح أو مستخدم.'), findsOneWidget);
    });

    testWidgets('lifetime members get no purchase card', (tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      final g = _FakeGateway(_overview(membership: {'planCode': 'lifetime', 'isPlus': true, 'effectiveStatus': 'active'}));
      await tester.pumpWidget(_host(g));
      await tester.pumpAndSettle();
      expect(find.text('عضو بلس مدى الحياة'), findsOneWidget);
      expect(find.text('اختر خطتك'), findsNothing);
    });
  });

  group('visual snapshots', () {
    for (final dark in [false, true]) {
      testWidgets('render ${dark ? 'dark' : 'light'}', (tester) async {
        await _loadFonts();
        tester.view.physicalSize = const Size(1080, 3400);
        tester.view.devicePixelRatio = 2.5;
        addTearDown(tester.view.reset);
        final key = GlobalKey();
        final g = _FakeGateway(_overview());
        await tester.pumpWidget(RepaintBoundary(key: key, child: _host(g, dark: dark)));
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('/tmp/plus_shots')..createSync(recursive: true);
          File('${dir.path}/plus_${dark ? 'dark' : 'light'}.png').writeAsBytesSync(data!.buffer.asUint8List());
        });
      });
    }
  });
}
