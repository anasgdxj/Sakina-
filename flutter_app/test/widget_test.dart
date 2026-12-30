import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/main.dart';
import 'package:sakeenah/features/worship/worship_screen.dart';
import 'package:sakeenah/features/worship/zakat/zakat_calculator_screen.dart';
import 'package:sakeenah/ui/screens/quran_reader_screen.dart' show QuranReaderScreen;
import 'package:sakeenah/features/worship/prayer/qibla_compass_screen.dart';
import 'package:sakeenah/features/worship/prayer/prayer_times_screen.dart';
import 'package:sakeenah/features/worship/khatmah/khatmah_screen.dart';
import 'package:sakeenah/features/worship/hifz/hifz_screen.dart';
import 'package:sakeenah/features/worship/hajj/hajj_umrah_guide_screen.dart';
import 'package:sakeenah/features/worship/calendar/hijri_calendar_screen.dart';
import 'package:sakeenah/features/worship/adhkar/adhkar_screen.dart';
import 'package:sakeenah/features/worship/adhkar/floating_adhkar_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');
bool _failLegacyMigration = false;
final List<MethodCall> _nativeCalls = <MethodCall>[];

void _installNativeMocks() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_native, (call) async {
    _nativeCalls.add(call);
    switch (call.method) {
      case 'ensureLegacyNoorDataMigrated':
        if (_failLegacyMigration) {
          throw PlatformException(
            code: 'NOOR_DATA_MIGRATION_FAILED',
            message: 'Archive verification is temporarily unavailable.',
          );
        }
        return <String, Object?>{'status': 'complete'};
      case 'getGoogleAccountStatus':
        return <String, Object?>{'signedIn': false};
      case 'checkAndRequestPermissions':
        return <String, Object?>{'notifications': false, 'location': false};
      case 'calculatePrayerTimes':
        return <String, Object?>{
          'prayers': <String, Object?>{
            'FAJR': <String, Object?>{'time': '٠٥:٠٠', 'minutes': 300},
            'SUNRISE': <String, Object?>{'time': '٠٦:٣٠', 'minutes': 390},
            'DHUHR': <String, Object?>{'time': '١٢:٣٠', 'minutes': 750},
            'ASR': <String, Object?>{'time': '١٥:٤٥', 'minutes': 945},
            'MAGHRIB': <String, Object?>{'time': '١٨:٠٥', 'minutes': 1085},
            'ISHA': <String, Object?>{'time': '١٩:٣٠', 'minutes': 1170},
          },
          'currentLocalMinutes': 600,
          'utcOffsetMinutes': 180,
        };
      case 'getPrayerPreferences':
        return <String, Object?>{
          'hasExplicitLocation': true,
          'latitude': 41.0082,
          'longitude': 28.9784,
          'methodId': 'DIYANET',
          'timeZoneId': 'Europe/Istanbul',
          'usesDeviceTimeZone': false,
          'cityName': 'إسطنبول',
        };
      case 'getHijriSnapshot':
        return <String, Object?>{
          'formattedHijriArabic': '١٥ رجب ١٤٤٨ هـ',
        };
      case 'getFloatingAdhkarStyles':
        return List<Object?>.generate(30, (index) {
          final id = index + 1;
          return <String, Object?>{
            'id': id,
            'nameAr': 'نمط $id',
            'descriptionAr': 'ذكر قصير يظهر في موضع مناسب',
            'category': 'أنماط العرض',
            'position': 'أعلى المنتصف',
          };
        });
      case 'getFloatingAdhkarSettings':
        return <String, Object?>{
          'selectedStyleId': 1,
          'opacity': 0.92,
          'fontSizeSp': 15.0,
          'autoDismissSeconds': 6,
          'repeatIntervalSeconds': 30,
          'repeatIntervalMinutes': 15,
          'hapticEnabled': true,
          'animationPreset': 'slide',
          'passThroughEnabled': false,
          'autoSpeak': false,
          'quietHoursEnabled': false,
          'quietHoursStartMinute': 1380,
          'quietHoursEndMinute': 360,
        };
      case 'updateFloatingAdhkarSettings':
        final arguments = Map<Object?, Object?>.from(call.arguments as Map);
        return <String, Object?>{
          'selectedStyleId': arguments['selectedStyleId'] ?? 1,
        };
      case 'showFloatingAdhkarNow':
        return <String, Object?>{'status': 'shown', 'running': true};
      case 'getFloatingAdhkarStatus':
        return <String, Object?>{'permissionGranted': false, 'running': false};
      case 'getFloatingAdhkarStats':
        return <String, Object?>{
          'dailyCount': 0,
          'lifetimeTotal': 0,
          'streakDays': 0,
          'dailyGoal': 100,
        };
      case 'getPersonalProgressSnapshot':
        return <String, Object?>{
          'schemaVersion': 1,
          'hasReadingPosition': false,
          'lastReadSurah': 1,
          'lastReadAyah': 1,
          'hasTasbihTotal': false,
          'tasbihTotalCount': 0,
          'hasDailyQuranGoal': false,
          'dailyQuranGoalPages': 4,
        };
      case 'getQuranBookmarks':
      case 'getHifzProgress':
        return <Object?>[];
      case 'getHabitLogs':
      case 'updateHabitLog':
      case 'getCustomDhikrs':
      case 'getDhikrBookmarks':
      case 'addCustomDhikr':
      case 'incrementCustomDhikr':
      case 'deleteCustomDhikr':
      case 'addDhikrBookmark':
      case 'deleteDhikrBookmark':
        return <Map<String, Object?>>[];
      case 'getLaunchDestination':
        return null;
      default:
        return null;
    }
  });
}


Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxFrames = 20,
}) async {
  for (var frame = 0; frame < maxFrames; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  expect(finder, findsOneWidget);
}

Future<void> _pumpTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  setUp(() {
    _failLegacyMigration = false;
    _nativeCalls.clear();
    SharedPreferences.setMockInitialValues({});
    _installNativeMocks();
  });

  testWidgets('the three new worlds expose their core destinations',
      (tester) async {
    await tester.pumpWidget(const SakeenahFlutterApp());
    await _pumpUntilFound(tester, find.text('الآن'));
    expect(find.byKey(const ValueKey<String>('ramadan-countdown')), findsNothing);
    expect(find.byKey(const ValueKey<String>('ramadan-bottom-navigation')), findsNothing);

    expect(find.text('الآن'), findsOneWidget);
    expect(find.text('العبادة'), findsOneWidget);
    expect(find.text('الزاد'), findsOneWidget);
    for (final label in const ['الآن', 'العبادة', 'الزاد']) {
      final tab = find.byKey(ValueKey<String>('world-dock-item-$label'));
      expect(tab, findsOneWidget);
      expect(
        find.descendant(of: tab, matching: find.byType(AnimatedContainer)),
        findsNothing,
        reason: 'The $label tab must not show the legacy marker below its label.',
      );
    }

    await tester.tap(find.text('العبادة'));
    await _pumpTransition(tester);
    expect(find.text('مواقيت الصلاة'), findsOneWidget);
    expect(find.text('اتجاه القبلة'), findsOneWidget);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('الختمة والورد'), findsOneWidget);
    expect(find.text('الحفظ'), findsOneWidget);

    final worshipScrollable = find.descendant(
      of: find.byType(WorshipScreen),
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(
      find.text('الأذكار'),
      260,
      scrollable: worshipScrollable,
    );
    expect(find.text('الأذكار'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(find.text('التسبيح'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('حاسبة الزكاة'),
      260,
      scrollable: worshipScrollable,
    );
    expect(find.text('حاسبة الزكاة'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('دليل الحج والعمرة'),
      260,
      scrollable: worshipScrollable,
    );
    expect(find.text('دليل الحج والعمرة'), findsOneWidget);

    await tester.tap(find.text('الزاد'));
    await _pumpTransition(tester);
    await _pumpUntilFound(tester, find.text('من المكتبة'));
    expect(find.text('معرفة تعود إليها. نصوص ومصادر وقراءات تحفظها وتراجعها.'),
        findsOneWidget);
    expect(find.text('من المكتبة'), findsOneWidget);
    expect(find.text('ابحث في الموضوع أو المصدر'), findsOneWidget);

    await tester.tap(find.text('الآن'));
    await _pumpTransition(tester);
    await _pumpUntilFound(tester, find.text('الصلاة التالية'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('migration failure never blocks the three Sakeenah worlds', (tester) async {
    _failLegacyMigration = true;

    await tester.pumpWidget(const SakeenahFlutterApp(ramadanGateEnabled: false));
    final migrationError = find.text(
      'تعذّر استيراد بعض بيانات نور. لم تُحذف بيانات المصدر، ويمكن إعادة المحاولة.',
    );
    await _pumpUntilFound(tester, migrationError);

    expect(find.text('الآن'), findsOneWidget);
    expect(find.text('العبادة'), findsOneWidget);
    expect(find.text('الزاد'), findsOneWidget);

    await tester.tap(find.text('العبادة'));
    await _pumpTransition(tester);
    expect(find.text('مواقيت الصلاة'), findsOneWidget);

    _failLegacyMigration = false;
    await tester.tap(find.byKey(const ValueKey('migration_retry')));
    for (var frame = 0; frame < 20 && migrationError.evaluate().isNotEmpty; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('الآن'), findsOneWidget);
    expect(find.text('مواقيت الصلاة'), findsOneWidget);
    expect(migrationError, findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('an explicit dark theme is restored from local preferences',
      (tester) async {
    SharedPreferences.setMockInitialValues({'app_theme_mode': 'obsidian_night'});
    await tester.pumpWidget(const SakeenahFlutterApp(ramadanGateEnabled: false));

    Future<void> waitForDarkTheme() async {
      final appFinder = find.byType(MaterialApp);
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (appFinder.evaluate().isNotEmpty &&
            tester.widget<MaterialApp>(appFinder).themeMode == ThemeMode.dark) {
          return;
        }
      }
    }

    await waitForDarkTheme();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(const SakeenahFlutterApp(ramadanGateEnabled: false));
    await waitForDarkTheme();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('the three Sakeenah palettes remain distinct and never use pure black', () {
    final paper = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.clayLight,
      platformBrightness: Brightness.light,
      now: DateTime(2026, 12, 16, 8),
    );
    final charcoal = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.obsidianNight,
      platformBrightness: Brightness.dark,
      now: DateTime(2026, 12, 16, 22),
    );
    final sage = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.system,
      platformBrightness: Brightness.dark,
      now: DateTime(2026, 12, 16, 22),
    );

    expect(paper.isDark, isFalse);
    expect(paper.canvas, const Color(0xFFF2EBDD));
    expect(charcoal.isDark, isTrue);
    expect(charcoal.canvas, const Color(0xFF211D1A));
    expect(sage.isDark, isTrue);
    expect(sage.canvas, const Color(0xFF1D302C));
    expect(charcoal.canvas, isNot(const Color(0xFF000000)));
    expect(sage.canvas, isNot(const Color(0xFF000000)));
  });

  testWidgets('every worship destination opens a concrete screen without a blank route',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SakeenahFlutterApp(ramadanGateEnabled: false));
    await _pumpUntilFound(tester, find.text('الآن'));

    await tester.tap(find.text('العبادة'));
    await _pumpTransition(tester);

    final worshipScrollable = find.descendant(
      of: find.byType(WorshipScreen),
      matching: find.byType(Scrollable),
    ).first;

    Future<void> openDestination(String label, Type screenType) async {
      final target = find.text(label).last;
      if (target.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          target,
          240,
          scrollable: worshipScrollable,
        );
      }
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await _pumpUntilFound(tester, find.byType(screenType));
      if (screenType == FloatingAdhkarScreen) {
        await _pumpUntilFound(tester, find.text('أنماط العرض'));
        expect(find.text('PLUS'), findsNothing);
        expect(find.text('نسخ النمط'), findsNothing);
        expect(find.text('نسخ الإعدادات بصيغة JSON'), findsNothing);
        expect(find.text('إظهار الذكر الآن'), findsOneWidget);
        final floatingScrollable = find.descendant(
          of: find.byType(FloatingAdhkarScreen),
          matching: find.byType(Scrollable),
        ).first;
        await tester.scrollUntilVisible(
          find.text('نمط 30'),
          260,
          scrollable: floatingScrollable,
        );
        final style30 = find.text('نمط 30');
        expect(style30, findsOneWidget);
        await tester.ensureVisible(style30);
        await tester.pumpAndSettle();

        await tester.tap(style30);
        await tester.pumpAndSettle();
        final styleUpdate = _nativeCalls.lastWhere(
          (call) => call.method == 'updateFloatingAdhkarSettings',
        );
        expect(
          (styleUpdate.arguments as Map<Object?, Object?>)['selectedStyleId'],
          30,
        );
        expect(
          _nativeCalls.where((call) => call.method == 'showFloatingAdhkarNow').length,
          1,
        );

        final showNow = find.text('إظهار الذكر الآن');
        await tester.scrollUntilVisible(
          showNow,
          -260,
          scrollable: floatingScrollable,
        );
        await tester.tap(showNow);
        await tester.pumpAndSettle();
        expect(
          _nativeCalls.where((call) => call.method == 'showFloatingAdhkarNow').length,
          2,
          reason: 'Manual display must reach Android even when the service was stopped.',
        );
      }
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester.takeException(),
        isNull,
        reason: 'Opening "$label" must not throw a Flutter rendering exception.',
      );
      expect(
        find.byType(ErrorWidget),
        findsNothing,
        reason: 'Opening "$label" must not render a blank/error widget.',
      );
      Navigator.of(tester.element(find.byType(screenType))).pop();
      await _pumpTransition(tester);
      expect(
        tester.takeException(),
        isNull,
        reason: 'Returning from "$label" must not throw.',
      );
    }

    await openDestination('مواقيت الصلاة', PrayerTimesScreen);
    await openDestination('اتجاه القبلة', QiblaCompassScreen);
    await openDestination('المصحف', QuranReaderScreen);
    await openDestination('الختمة والورد', KhatmahScreen);
    await openDestination('الحفظ والمراجعة', HifzScreen);
    await openDestination('الأذكار', SakeenahAdhkarScreen);
    await openDestination('الأذكار العائمة', FloatingAdhkarScreen);
    await openDestination('التسبيح', SakeenahAdhkarScreen);
    await openDestination('التقويم الهجري والصيام', HijriCalendarScreen);
    await openDestination('حاسبة الزكاة', ZakatCalculatorScreen);
    await openDestination('دليل الحج والعمرة', HajjUmrahGuideScreen);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

}
