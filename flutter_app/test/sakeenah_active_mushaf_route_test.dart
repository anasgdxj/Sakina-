import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadMushafFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('IBMPlexSansArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]);
  await load('Amiri', [
    'assets/fonts/Amiri-Regular.ttf',
    'assets/fonts/Amiri-Bold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    await load('MaterialIcons', [
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.aistudio.sakeenah/native'),
      (call) async {
        switch (call.method) {
          case 'getGoogleAccountStatus':
            return <String, Object?>{'signedIn': false};
          case 'getPrayerPreferences':
            return <String, Object?>{
              'hasExplicitLocation': false,
              'cityName': 'مكة المكرمة',
              'latitude': 21.4225,
              'longitude': 39.8262,
              'methodId': 'UMM_AL_QURA',
              'timeZoneId': 'Asia/Riyadh',
              'usesDeviceTimeZone': false,
            };
          case 'calculatePrayerTimes':
            return <String, Object?>{
              'prayers': <String, Object?>{
                'FAJR': <String, Object?>{'time': '05:00', 'minutes': 300},
                'SUNRISE': <String, Object?>{'time': '06:30', 'minutes': 390},
                'DHUHR': <String, Object?>{'time': '12:30', 'minutes': 750},
                'ASR': <String, Object?>{'time': '15:45', 'minutes': 945},
                'MAGHRIB': <String, Object?>{'time': '18:05', 'minutes': 1085},
                'ISHA': <String, Object?>{'time': '19:30', 'minutes': 1170},
              },
              'currentLocalMinutes': 600,
              'utcOffsetMinutes': 180,
            };
          case 'getHijriSnapshot':
            return <String, Object?>{
              'formattedHijriArabic': '١ رجب ١٤٤٨ هـ',
            };
          case 'getPersonalProgressSnapshot':
            return <String, Object?>{
              'hasReadingPosition': false,
              'lastReadSurah': 1,
              'lastReadAyah': 1,
              'hasTasbihTotal': false,
              'tasbihTotalCount': 0,
              'dailyQuranGoalPages': 4,
            };
          case 'getHabitLogs':
          case 'getQuranBookmarks':
          case 'getHifzProgress':
            return <Object?>[];
          case 'getLaunchDestination':
            return null;
          default:
            return null;
        }
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.aistudio.sakeenah/native'),
      null,
    );
  });

  testWidgets('the active Worship route opens the 604-page Mushaf reader',
      (tester) async {
    await _loadMushafFonts();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SakeenahFlutterApp());
    for (var frame = 0;
        frame < 30 && find.text('الآن').evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.text('العبادة'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.ensureVisible(find.text('المصحف'));
    await tester.tap(find.text('المصحف'));

    for (var frame = 0;
        frame < 80 && find.byType(PageView).evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(PageView), findsOneWidget);
    expect(find.text('المصحف الشريف'), findsOneWidget);
    expect(find.textContaining('صفحة ١ من ٦٠٤'), findsOneWidget);

    final mushafPager = tester.widget<PageView>(find.byType(PageView));
    final pageController = mushafPager.controller as PageController;
    debugPrint('MUSHAF_PAGE_BEFORE=${pageController.page}');
    await tester.fling(
      find.byType(PageView),
      const Offset(-320, 0),
      1400,
    );
    await tester.pumpAndSettle();
    debugPrint('MUSHAF_PAGE_AFTER_LEFT=${pageController.page}');
    if ((pageController.page ?? 0).round() == 0) {
      await tester.fling(
        find.byType(PageView),
        const Offset(320, 0),
        1400,
      );
      await tester.pumpAndSettle();
      debugPrint('MUSHAF_PAGE_AFTER_RIGHT=${pageController.page}');
    }
    expect(
      pageController.page?.round(),
      1,
      reason: 'The full Mushaf must turn from page one to page two by a horizontal swipe.',
    );
    expect(find.textContaining('صفحة ٢ من ٦٠٤'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
