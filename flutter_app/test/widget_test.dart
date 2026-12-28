import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/main.dart';
import 'package:sakeenah/features/worship/worship_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');
bool _failLegacyMigration = false;

void _installNativeMocks() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_native, (call) async {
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
    SharedPreferences.setMockInitialValues({});
    _installNativeMocks();
  });

  testWidgets('the three new worlds expose their core destinations',
      (tester) async {
    await tester.pumpWidget(const SakeenahFlutterApp());
    await _pumpUntilFound(tester, find.text('الآن'));

    expect(find.text('الآن'), findsOneWidget);
    expect(find.text('العبادة'), findsOneWidget);
    expect(find.text('الزاد'), findsOneWidget);

    await tester.tap(find.text('العبادة'));
    await _pumpTransition(tester);
    expect(find.text('مواقيت الصلاة'), findsOneWidget);
    expect(find.text('اتجاه القبلة'), findsOneWidget);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('الختمة والورد'), findsOneWidget);
    expect(find.text('الحفظ والمراجعة'), findsOneWidget);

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

    await tester.pumpWidget(const SakeenahFlutterApp());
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
    await tester.pumpWidget(const SakeenahFlutterApp());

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
    await tester.pumpWidget(const SakeenahFlutterApp());
    await waitForDarkTheme();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('Sanctuary Light changes with time and avoids green palette accents', () {
    final dawn = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.system,
      platformBrightness: Brightness.light,
      now: DateTime(2026, 12, 16, 8),
    );
    final night = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.system,
      platformBrightness: Brightness.light,
      now: DateTime(2026, 12, 16, 22),
    );

    expect(dawn.period, SakeenahChronoPhase.dawn);
    expect(dawn.isDark, isFalse);
    expect(night.period, SakeenahChronoPhase.night);
    expect(night.isDark, isTrue);
    expect(dawn.canvas, const Color(0xFFF3EFE7));
    expect(night.canvas, const Color(0xFF0B1019));
  });
}
