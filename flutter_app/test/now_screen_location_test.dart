import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/features/now/now_screen.dart';

const _nativeChannel = MethodChannel('com.aistudio.sakeenah/native');

const _prayerCalculation = <String, dynamic>{
  'prayers': <String, dynamic>{
    'FAJR': <String, dynamic>{'time': '05:00', 'minutes': 300},
    'SUNRISE': <String, dynamic>{'time': '06:30', 'minutes': 390},
    'DHUHR': <String, dynamic>{'time': '12:30', 'minutes': 750},
    'ASR': <String, dynamic>{'time': '15:45', 'minutes': 945},
    'MAGHRIB': <String, dynamic>{'time': '18:05', 'minutes': 1085},
    'ISHA': <String, dynamic>{'time': '19:30', 'minutes': 1170},
  },
  'currentLocalMinutes': 600,
  'utcOffsetMinutes': 180,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, null);
  });

  Future<void> pumpNowScreen(
    WidgetTester tester, {
    required bool Function() hasExplicitLocation,
    required Future<void> Function() onOpenPrayerTimes,
    SakeenahThemeMode themeMode = SakeenahThemeMode.clayLight,
    ValueChanged<SakeenahThemeMode>? onThemeModeChanged,
    ValueChanged<SakeenahMaterialStyle>? onMaterialStyleChanged,
  }) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      switch (call.method) {
        case 'getPrayerPreferences':
          return <String, dynamic>{
            'hasExplicitLocation': hasExplicitLocation(),
            'cityName': hasExplicitLocation() ? 'Bucharest' : 'مكة المكرمة',
            'latitude': hasExplicitLocation() ? 44.4268 : 21.4225,
            'longitude': hasExplicitLocation() ? 26.1025 : 39.8262,
            'methodId': 'MWL',
            'timeZoneId': 'Europe/Bucharest',
            'usesDeviceTimeZone': false,
          };
        case 'calculatePrayerTimes':
          return _prayerCalculation;
        case 'getHijriSnapshot':
          return <String, dynamic>{'formattedHijriArabic': '١ رجب ١٤٤٨ هـ'};
        case 'getHabitLogs':
          return <Map<String, dynamic>>[];
        case 'getQuranBookmarks':
          return <String>[];
        case 'getPersonalProgressSnapshot':
          return <String, dynamic>{
            'lastReadSurah': 1,
            'lastReadAyah': 1,
            'tasbihTotalCount': 0,
            'dailyQuranGoalPages': 4,
          };
        default:
          return null;
      }
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NowScreen(
            palette: SakeenahV4Palette.light,
            isArabic: true,
            themeMode: themeMode,
            onThemeModeChanged: onThemeModeChanged,
            onMaterialStyleChanged: onMaterialStyleChanged,
            onOpenQuran: () {},
            onOpenAdhkar: () {},
            onOpenSettings: () {},
            onOpenPrayerTimes: onOpenPrayerTimes,
          ),
        ),
      ),
    );
    for (var attempt = 0;
        attempt < 30 &&
            find.byKey(const ValueKey('now_location_setup')).evaluate().isEmpty &&
            !hasExplicitLocation();
        attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('shows a prominent location setup action for reference times',
      (tester) async {
    var openedPrayerTimes = false;
    var hasExplicitLocation = false;
    await pumpNowScreen(
      tester,
      hasExplicitLocation: () => hasExplicitLocation,
      onOpenPrayerTimes: () async {
        openedPrayerTimes = true;
        hasExplicitLocation = true;
      },
    );

    expect(find.text('اضبط موقعك'), findsOneWidget);
    expect(find.text('هذه مواقيت مرجعية لمكة المكرمة. اختر مدينتك لضبطها بدقة.'),
        findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('now_location_setup')));
    await tester.pumpAndSettle();
    expect(openedPrayerTimes, isTrue);
    expect(find.byKey(const ValueKey('now_location_setup')), findsNothing);
  });

  testWidgets('appearance picker is available on the home screen', (tester) async {
    final themeChanges = <SakeenahThemeMode>[];
    final materialChanges = <SakeenahMaterialStyle>[];
    await pumpNowScreen(
      tester,
      hasExplicitLocation: () => true,
      onOpenPrayerTimes: () async {},
      onThemeModeChanged: themeChanges.add,
      onMaterialStyleChanged: materialChanges.add,
    );

    expect(find.text('زجاجي'), findsOneWidget);
    expect(find.text('مسطح'), findsOneWidget);
    await tester.tap(find.text('مسطح'));
    await tester.pumpAndSettle();
    expect(materialChanges, [SakeenahMaterialStyle.flat]);

    await tester.tap(find.byTooltip('تخصيص المظهر'));
    await tester.pumpAndSettle();
    expect(find.text('ورقي دافئ'), findsOneWidget);
    expect(find.text('فحمي دافئ'), findsOneWidget);
    expect(find.text('تلقائي حسب الوقت'), findsOneWidget);
    await tester.tap(find.text('تلقائي حسب الوقت'));
    await tester.pumpAndSettle();
    expect(themeChanges, [SakeenahThemeMode.system]);
  });

  testWidgets('hides the reference-location action after a city is saved',
      (tester) async {
    await pumpNowScreen(
      tester,
      hasExplicitLocation: () => true,
      onOpenPrayerTimes: () async {},
    );

    expect(find.byKey(const ValueKey('now_location_setup')), findsNothing);
  });
}
