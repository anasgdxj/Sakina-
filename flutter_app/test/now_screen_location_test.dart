import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/now/now_screen.dart';
import 'package:sakeenah/features/now/now_day_repository.dart';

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


class _FixedNowDayRepository extends NowDayRepository {
  @override
  Future<NowDaySnapshot> load() async {
    return const NowDaySnapshot(
      prayers: <SakeenahPrayerMoment>[
        SakeenahPrayerMoment(
          id: 'FAJR',
          nameArabic: 'الفجر',
          nameEnglish: 'Fajr',
          formattedTime: '05:00',
          minuteOfDay: 300,
        ),
        SakeenahPrayerMoment(
          id: 'SUNRISE',
          nameArabic: 'الشروق',
          nameEnglish: 'Sunrise',
          formattedTime: '06:30',
          minuteOfDay: 390,
        ),
        SakeenahPrayerMoment(
          id: 'DHUHR',
          nameArabic: 'الظهر',
          nameEnglish: 'Dhuhr',
          formattedTime: '12:30',
          minuteOfDay: 750,
        ),
        SakeenahPrayerMoment(
          id: 'ASR',
          nameArabic: 'العصر',
          nameEnglish: 'Asr',
          formattedTime: '15:45',
          minuteOfDay: 945,
        ),
        SakeenahPrayerMoment(
          id: 'MAGHRIB',
          nameArabic: 'المغرب',
          nameEnglish: 'Maghrib',
          formattedTime: '18:05',
          minuteOfDay: 1085,
        ),
        SakeenahPrayerMoment(
          id: 'ISHA',
          nameArabic: 'العشاء',
          nameEnglish: 'Isha',
          formattedTime: '19:30',
          minuteOfDay: 1170,
        ),
      ],
      currentLocalMinutes: 600,
      utcOffsetMinutes: 180,
      cityName: 'Bucharest',
      locationIsExplicit: true,
      hijriDate: '١ رجب ١٤٤٨ هـ',
      pagesReadToday: 2,
      lastReadSurah: 1,
      lastReadAyah: 1,
    );
  }
}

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
    VoidCallback? onOpenQuran,
    VoidCallback? onOpenAdhkar,
    VoidCallback? onOpenMore,
    NowDayRepository? repository,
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
            onOpenQuran: onOpenQuran ?? () {},
            onOpenAdhkar: onOpenAdhkar ?? () {},
            onOpenMore: onOpenMore ?? () {},
            onOpenSettings: () {},
            onOpenPrayerTimes: onOpenPrayerTimes,
            repository: repository,
          ),
        ),
      ),
    );
    final ready = hasExplicitLocation()
        ? find.text('Bucharest')
        : find.byKey(const ValueKey('now_location_setup'));
    for (var attempt = 0; attempt < 50 && ready.evaluate().isEmpty; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 250));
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
    for (var attempt = 0;
        attempt < 40 &&
            find.byKey(const ValueKey('now_location_setup')).evaluate().isNotEmpty;
        attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 200));
    expect(openedPrayerTimes, isTrue);
    expect(find.byKey(const ValueKey('now_location_setup')), findsNothing);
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

  testWidgets('home presents prayer first and a single clear quick-access group',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var openedQuran = false;
    var openedAdhkar = false;
    var openedMore = false;

    await pumpNowScreen(
      tester,
      hasExplicitLocation: () => true,
      onOpenPrayerTimes: () async {},
      onOpenQuran: () => openedQuran = true,
      onOpenAdhkar: () => openedAdhkar = true,
      onOpenMore: () => openedMore = true,
      repository: _FixedNowDayRepository(),
    );

    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('الصلاة التالية'), findsOneWidget,
        reason: 'The prayer card should remain the primary home content.');
    expect(find.text('الصلاة التالية'), findsOneWidget);
    expect(find.text('Bucharest'), findsOneWidget);
    expect(find.text('ابدأ من هنا'), findsOneWidget);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('الأذكار'), findsOneWidget);
    expect(find.text('المزيد'), findsOneWidget);
    expect(find.text('تابع القراءة'), findsNothing);
    expect(find.text('حين تحتاجها'), findsNothing);

    final scrollable = find.descendant(
      of: find.byType(NowScreen),
      matching: find.byType(Scrollable),
    ).first;

    final mushaf = find.text('المصحف');
    await tester.scrollUntilVisible(mushaf, 220, scrollable: scrollable);
    await tester.tap(mushaf);

    final adhkar = find.text('الأذكار');
    await tester.ensureVisible(adhkar);
    await tester.tap(adhkar);

    final more = find.text('المزيد');
    await tester.ensureVisible(more);
    await tester.tap(more);

    expect(openedQuran, isTrue);
    expect(openedAdhkar, isTrue);
    expect(openedMore, isTrue);
    expect(tester.takeException(), isNull);
  });

}
