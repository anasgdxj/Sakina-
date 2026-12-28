import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/worship/prayer/prayer_times_screen.dart';
import 'package:sakeenah/features/worship/prayer/qibla_compass_screen.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');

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

void _installMocks({
  required List<MethodCall> calls,
  required bool hasExplicitLocation,
  bool notificationsGranted = true,
}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_native, (call) async {
    calls.add(call);
    switch (call.method) {
      case 'getPrayerPreferences':
        return <String, dynamic>{
          'hasExplicitLocation': hasExplicitLocation,
          'cityName': 'Bucharest',
          'latitude': 44.4268,
          'longitude': 26.1025,
          'methodId': 'MWL',
          'timeZoneId': 'Europe/Bucharest',
          'usesDeviceTimeZone': false,
          'notificationsEnabled': false,
        };
      case 'calculatePrayerTimes':
        return _prayerCalculation;
      case 'getHijriSnapshot':
        return <String, dynamic>{'formattedHijriArabic': '١٥ جمادى الآخرة ١٤٤٨ هـ'};
      case 'getHabitLogs':
        return <Map<String, dynamic>>[];
      case 'getPersonalProgressSnapshot':
        return <String, dynamic>{
          'lastReadSurah': 1,
          'lastReadAyah': 1,
          'tasbihTotalCount': 0,
          'dailyQuranGoalPages': 4,
        };
      case 'checkPermissions':
        return <String, bool>{
          'notifications': notificationsGranted,
          'location': false,
        };
      case 'schedulePrayerReminders':
        return true;
      case 'savePrayerPreferences':
        return true;
      default:
        return null;
    }
  });
}

Widget _screen({
  Locale locale = const Locale('en'),
  bool isArabic = true,
}) =>
    MaterialApp(
      locale: locale,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
        Locale('tr'),
      ],
      home: Scaffold(
        body: PrayerTimesScreen(
          palette: SakeenahV4Palette.light,
          isArabic: isArabic,
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, null);
  });

  testWidgets('does not open the Qibla compass using the Makkah reference location',
      (tester) async {
    final calls = <MethodCall>[];
    _installMocks(
      calls: calls,
      hasExplicitLocation: false,
    );

    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('القبلة'));
    await tester.pumpAndSettle();

    expect(find.text('اختر مدينتك'), findsOneWidget);
    expect(find.byType(QiblaCompassScreen), findsNothing);
    expect(
      calls.where((call) => call.method == 'getPrayerPreferences'),
      isNotEmpty,
    );
  });

  testWidgets('does not request notification permission before an explicit opt-in',
      (tester) async {
    final calls = <MethodCall>[];
    _installMocks(
      calls: calls,
      hasExplicitLocation: false,
    );

    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();

    expect(find.text('تنبيهات الصلوات'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    expect(
      calls.where((call) => call.method == 'checkPermissions'),
      isEmpty,
    );
    expect(
      calls.where((call) => call.method == 'schedulePrayerReminders'),
      isEmpty,
    );
  });

  testWidgets('requires a chosen city before enabling prayer reminders',
      (tester) async {
    final calls = <MethodCall>[];
    _installMocks(
      calls: calls,
      hasExplicitLocation: false,
    );

    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(
      find.text('اختر مدينتك أو استخدم موقعك الحالي أولاً حتى تكون التنبيهات صحيحة.'),
      findsOneWidget,
    );
    expect(
      calls.where((call) => call.method == 'checkPermissions'),
      isEmpty,
    );
    expect(
      calls.where((call) => call.method == 'schedulePrayerReminders'),
      isEmpty,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('prayer_reminders_enabled'), isNot(true));
  });

  testWidgets('requests notification permission only on opt-in and schedules in the selected timezone',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'prayer_city_name': 'Bucharest',
      'prayer_latitude': 44.4268,
      'prayer_longitude': 26.1025,
      'prayer_method': 'MWL',
      'prayer_timezone_id': 'Europe/Bucharest',
      'prayer_uses_device_timezone': false,
    });
    final calls = <MethodCall>[];
    _installMocks(
      calls: calls,
      hasExplicitLocation: true,
    );

    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();

    expect(
      calls.where((call) => call.method == 'checkPermissions'),
      isEmpty,
    );
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    final permissionCall = calls.singleWhere(
      (call) => call.method == 'checkPermissions',
    );
    expect(permissionCall.arguments, {
      'requestNotifications': true,
      'requestLocation': false,
    });

    final scheduleCall = calls.singleWhere(
      (call) => call.method == 'schedulePrayerReminders',
    );
    expect(scheduleCall.arguments, {
      'latitude': 44.4268,
      'longitude': 26.1025,
      'methodId': 'MWL',
      'languageCode': 'ar',
      'timeZoneId': 'Europe/Bucharest',
      'usesDeviceTimeZone': false,
      'cityName': 'Bucharest',
      'enabled': true,
    });

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('prayer_reminders_enabled'), isTrue);
    expect(find.text('فُعّلت تنبيهات الصلوات الخمس لهذا الموقع.'), findsOneWidget);
  });

  testWidgets('keeps reminders disabled when notification permission is denied',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'prayer_city_name': 'Bucharest',
      'prayer_latitude': 44.4268,
      'prayer_longitude': 26.1025,
      'prayer_method': 'MWL',
      'prayer_timezone_id': 'Europe/Bucharest',
      'prayer_uses_device_timezone': false,
    });
    final calls = <MethodCall>[];
    _installMocks(
      calls: calls,
      hasExplicitLocation: true,
      notificationsGranted: false,
    );

    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(
      find.text('لم يُمنح إذن الإشعارات. يمكنك تفعيله من إعدادات الجهاز ثم إعادة المحاولة.'),
      findsOneWidget,
    );
    expect(
      calls.where((call) => call.method == 'schedulePrayerReminders'),
      isEmpty,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('prayer_reminders_enabled'), isNot(true));
  });
  testWidgets('uses the selected Turkish locale for native prayer reminders',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'prayer_city_name': 'Bucharest',
      'prayer_latitude': 44.4268,
      'prayer_longitude': 26.1025,
      'prayer_method': 'MWL',
      'prayer_timezone_id': 'Europe/Bucharest',
      'prayer_uses_device_timezone': false,
    });
    final calls = <MethodCall>[];
    _installMocks(
      calls: calls,
      hasExplicitLocation: true,
    );

    await tester.pumpWidget(_screen(
      locale: const Locale('tr'),
      isArabic: false,
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    final scheduleCall = calls.singleWhere(
      (call) => call.method == 'schedulePrayerReminders',
    );
    expect(scheduleCall.arguments['languageCode'], 'tr');
  });

}
