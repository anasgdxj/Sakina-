import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/main.dart';
import 'package:sakeenah/ui/screens/adhkar_tasbih_screen.dart';
import 'package:sakeenah/ui/screens/more_hub_screen.dart';
import 'package:sakeenah/ui/screens/observatory_sakinah_hub_screen.dart';
import 'package:sakeenah/ui/screens/prayer_qibla_screen.dart';
import 'package:sakeenah/ui/screens/quran_reader_screen.dart';
import 'package:sakeenah/ui/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');

void _installNativeMocks() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_native, (call) async {
    switch (call.method) {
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _installNativeMocks();
  });

  testWidgets('the three worlds keep Quran, prayer, adhkar and tools reachable',
      (tester) async {
    await tester.pumpWidget(const SakeenahFlutterApp());
    await tester.pumpAndSettle();

    expect(find.text('اللحظة'), findsOneWidget);
    expect(find.text('آية للتدبّر'), findsOneWidget);

    await tester.tap(find.text('المصحف والأثر'));
    await tester.pumpAndSettle();
    expect(find.byType(QuranReaderScreen), findsOneWidget);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('مكتبة الأثر'), findsOneWidget);

    await tester.tap(find.text('مكتبة الأثر'));
    await tester.pumpAndSettle();
    expect(find.text('مكتبة الأثر'), findsOneWidget);

    await tester.tap(find.text('المرصد والسكينة'));
    await tester.pumpAndSettle();
    expect(find.byType(ObservatorySakinahHubScreen), findsOneWidget);

    await tester.tap(find.text('مواقيت الصلاة والقبلة'));
    await tester.pumpAndSettle();
    expect(find.byType(PrayerQiblaScreen), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('٠٥:٠٠'), findsNothing);
    expect(find.text('05:00'), findsOneWidget);

    await tester.tap(find.text('المرصد والسكينة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مرافق الحال والأذكار'));
    await tester.pumpAndSettle();
    expect(find.byType(AdhkarTasbihScreen), findsOneWidget);

    await tester.tap(find.text('المرصد والسكينة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مساحة الأدوات والميزات'));
    await tester.pumpAndSettle();
    expect(find.byType(MoreHubScreen), findsOneWidget);

    await tester.tap(find.text('المرصد والسكينة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الحساب والبيانات والتحديث'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('an explicit dark theme is restored from local preferences',
      (tester) async {
    SharedPreferences.setMockInitialValues({'app_theme_mode': 'obsidian_night'});
    await tester.pumpWidget(const SakeenahFlutterApp());
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const SakeenahFlutterApp());
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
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
