import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/features/account/account_screen.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <MethodCall>[];
  var quietHours = <String, dynamic>{
    'enabled': false,
    'startMinute': 22 * 60,
    'endMinute': 7 * 60,
    'allowPrayerReminders': true,
  };

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = true;
    calls.clear();
    quietHours = <String, dynamic>{
      'enabled': false,
      'startMinute': 22 * 60,
      'endMinute': 7 * 60,
      'allowPrayerReminders': true,
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getGoogleAccountStatus':
          return <String, dynamic>{'signedIn': false};
        case 'getQuietHoursSettings':
          return Map<String, dynamic>.from(quietHours);
        case 'saveQuietHoursSettings':
          quietHours = Map<String, dynamic>.from(call.arguments as Map);
          return Map<String, dynamic>.from(quietHours);
        default:
          return null;
      }
    });
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, null);
  });

  testWidgets(
      'keeps language selection in account settings without appearance controls',
      (tester) async {
    final localeChanges = <Locale>[];
    final themeChanges = <SakeenahThemeMode>[];

    await tester.pumpWidget(MaterialApp(
      home: SakeenahAccountScreen(
        locale: const Locale('ar'),
        themeMode: SakeenahThemeMode.system,
        onLocaleChanged: localeChanges.add,
        onThemeModeChanged: themeChanges.add,
      ),
    ));
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    final localeTile = find.ancestor(
      of: find.text('English'),
      matching: find.byType(RadioListTile<String>),
    );
    await tester.scrollUntilVisible(
      localeTile,
      240,
      scrollable: scrollable,
    );
    await tester.ensureVisible(localeTile.first);
    await tester.tap(localeTile.first);
    await tester.pumpAndSettle();

    expect(localeChanges, [const Locale('en')]);
    expect(tester.widget<RadioListTile<String>>(localeTile.first).groupValue, 'en');
    expect(find.text('المظهر'), findsNothing);
    expect(find.text('Day'), findsNothing);
    expect(find.text('Night'), findsNothing);
    expect(themeChanges, isEmpty);
  });

  testWidgets('shows appearance controls in settings and persists selections',
      (tester) async {
    final themeChanges = <SakeenahThemeMode>[];
    final materialChanges = <SakeenahMaterialStyle>[];
    await tester.pumpWidget(MaterialApp(
      home: SakeenahAccountScreen(
        locale: const Locale('ar'),
        themeMode: SakeenahThemeMode.obsidianNight,
        materialStyle: SakeenahMaterialStyle.glass,
        onLocaleChanged: (_) {},
        onThemeModeChanged: themeChanges.add,
        onMaterialStyleChanged: materialChanges.add,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('المظهر'), findsOneWidget);
    expect(find.text('تلقائي'), findsOneWidget);
    expect(find.text('نهاري'), findsOneWidget);
    expect(find.text('ليلي'), findsOneWidget);
    expect(find.text('زجاجي'), findsOneWidget);
    expect(find.text('مسطح'), findsOneWidget);

    await tester.tap(find.text('مسطح'));
    await tester.pumpAndSettle();
    expect(materialChanges, [SakeenahMaterialStyle.flat]);

    await tester.tap(find.text('نهاري'));
    await tester.pumpAndSettle();
    expect(themeChanges, [SakeenahThemeMode.clayLight]);
  });

  testWidgets('loads and persists quiet-hours settings through Android DataStore',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SakeenahAccountScreen(
        locale: const Locale('ar'),
        themeMode: SakeenahThemeMode.system,
        onLocaleChanged: (_) {},
        onThemeModeChanged: (_) {},
      ),
    ));
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('ساعات الهدوء'),
      360,
      scrollable: scrollable,
    );
    await tester.ensureVisible(find.byKey(const Key('quiet-hours-toggle')));
    expect(find.byKey(const Key('quiet-hours-toggle')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quiet-hours-toggle')));
    await tester.pumpAndSettle();

    final firstSave = calls.lastWhere(
      (call) => call.method == 'saveQuietHoursSettings',
    );
    expect(firstSave.arguments, {
      'enabled': true,
      'startMinute': 22 * 60,
      'endMinute': 7 * 60,
      'allowPrayerReminders': true,
    });
    expect(quietHours['enabled'], isTrue);

    await tester.ensureVisible(
      find.byKey(const Key('quiet-hours-prayer-exemption-toggle')),
    );
    await tester.tap(
      find.byKey(const Key('quiet-hours-prayer-exemption-toggle')),
    );
    await tester.pumpAndSettle();

    final lastSave = calls.lastWhere(
      (call) => call.method == 'saveQuietHoursSettings',
    );
    expect(lastSave.arguments, {
      'enabled': true,
      'startMinute': 22 * 60,
      'endMinute': 7 * 60,
      'allowPrayerReminders': false,
    });
    expect(quietHours['allowPrayerReminders'], isFalse);

    expect(
      calls.where((call) => call.method == 'getQuietHoursSettings'),
      hasLength(1),
    );
  });

  testWidgets('manual backup and restore are not exposed in account settings',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SakeenahAccountScreen(
        locale: const Locale('ar'),
        themeMode: SakeenahThemeMode.system,
        onLocaleChanged: (_) {},
        onThemeModeChanged: (_) {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('بياناتك والنسخ الاحتياطي'), findsNothing);
    expect(find.text('إنشاء نسخة احتياطية'), findsNothing);
    expect(find.text('استعادة من ملف'), findsNothing);
    expect(
      calls.where((call) =>
          call.method == 'exportBackup' || call.method == 'importBackup'),
      isEmpty,
    );
  });
}
