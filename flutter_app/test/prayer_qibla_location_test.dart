import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/ui/screens/prayer_qibla_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Widget _prayerScreen({
  void Function(double latitude, double longitude)? onLocationChanged,
  String? qiblaError,
}) {
  final palette = SakeenahSanctuaryPalette.resolve(
    mode: SakeenahThemeMode.clayLight,
    platformBrightness: Brightness.light,
    now: DateTime(2026, 12, 27, 11),
  );

  return MaterialApp(
    home: Scaffold(
      body: PrayerQiblaScreen(
        palette: palette,
        isArabic: true,
        deviceAzimuth: 0,
        notificationsEnabled: false,
        qiblaError: qiblaError,
        onLocationChanged: onLocationChanged,
      ),
    ),
  );
}

void _installNativeMocks({
  required List<MethodCall> calls,
  required bool locationGranted,
  Map<String, dynamic> prayerCalculation = _prayerCalculation,
}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_nativeChannel, (call) async {
    calls.add(call);
    switch (call.method) {
      case 'calculatePrayerTimes':
        return prayerCalculation;
      case 'savePrayerPreferences':
        return true;
      case 'checkPermissions':
        return <String, bool>{
          'notifications': false,
          'location': locationGranted,
        };
      case 'getCurrentLocation':
        return <String, dynamic>{
          'latitude': 44.4268,
          'longitude': 26.1025,
          'timeZoneId': 'Europe/Bucharest',
        };
      default:
        return null;
    }
  });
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

  testWidgets(
    'first visit calculates fallback prayer times before asking location and never repeats after denial',
    (tester) async {
      final calls = <MethodCall>[];
      final locations = <List<double>>[];
      _installNativeMocks(calls: calls, locationGranted: false);

      await tester.pumpWidget(_prayerScreen(
        onLocationChanged: (latitude, longitude) {
          locations.add([latitude, longitude]);
        },
      ));
      await tester.pumpAndSettle();

      final calculationIndex = calls.indexWhere(
        (call) => call.method == 'calculatePrayerTimes',
      );
      final permissionIndex = calls.indexWhere(
        (call) => call.method == 'checkPermissions',
      );

      expect(calculationIndex, greaterThanOrEqualTo(0));
      expect(permissionIndex, greaterThan(calculationIndex));
      expect(calls[permissionIndex].arguments, {
        'requestNotifications': false,
        'requestLocation': true,
      });
      expect(
        calls.where((call) => call.method == 'getCurrentLocation'),
        isEmpty,
      );

      var prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('prayer_location_prompted'), isTrue);
      expect(prefs.getBool('prayer_uses_device_location'), isNot(true));
      expect(locations, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_prayerScreen());
      await tester.pumpAndSettle();

      expect(
        calls.where((call) => call.method == 'checkPermissions'),
        hasLength(1),
      );
      expect(
        calls.where((call) => call.method == 'calculatePrayerTimes'),
        hasLength(2),
      );
      prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('prayer_location_prompted'), isTrue);
    },
  );

  testWidgets('a previously selected city does not trigger an automatic location prompt',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'prayer_city_index': 4,
      'prayer_city_name': 'إسطنبول',
      'prayer_latitude': 41.0082,
      'prayer_longitude': 28.9784,
      'prayer_method': 'DIYANET',
      'prayer_timezone_id': 'Europe/Istanbul',
      'prayer_uses_device_timezone': false,
      'prayer_uses_device_location': false,
      'prayer_city_user_selected': true,
    });
    final calls = <MethodCall>[];
    final locations = <List<double>>[];
    _installNativeMocks(calls: calls, locationGranted: false);

    await tester.pumpWidget(_prayerScreen(
      onLocationChanged: (latitude, longitude) {
        locations.add([latitude, longitude]);
      },
    ));
    await tester.pumpAndSettle();

    expect(
      calls.where((call) => call.method == 'calculatePrayerTimes'),
      hasLength(1),
    );
    expect(
      calls.where((call) => call.method == 'checkPermissions'),
      isEmpty,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('prayer_city_index'), 4);
    expect(prefs.getString('prayer_method'), 'DIYANET');
    expect(prefs.getBool('prayer_location_prompted'), isNull);
    expect(locations, [
      [41.0082, 28.9784],
    ]);
  });

  testWidgets(
    'does not consume the first-visit prompt when the fallback schedule is incomplete',
    (tester) async {
      final calls = <MethodCall>[];
      final incompletePrayers = Map<String, dynamic>.from(
        _prayerCalculation['prayers']! as Map,
      )..remove('ISHA');
      _installNativeMocks(
        calls: calls,
        locationGranted: false,
        prayerCalculation: {
          ..._prayerCalculation,
          'prayers': incompletePrayers,
        },
      );

      await tester.pumpWidget(_prayerScreen());
      await tester.pumpAndSettle();

      expect(
        calls.where((call) => call.method == 'calculatePrayerTimes'),
        hasLength(1),
      );
      expect(
        calls.where((call) => call.method == 'checkPermissions'),
        isEmpty,
      );
      expect(
        calls.where((call) => call.method == 'getCurrentLocation'),
        isEmpty,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('prayer_location_prompted'), isNull);
    },
  );

  testWidgets('granted first-visit permission applies the actual device coordinates',
      (tester) async {
    final calls = <MethodCall>[];
    final locations = <List<double>>[];
    _installNativeMocks(calls: calls, locationGranted: true);

    await tester.pumpWidget(_prayerScreen(
      onLocationChanged: (latitude, longitude) {
        locations.add([latitude, longitude]);
      },
    ));
    await tester.pumpAndSettle();

    final firstCalculation = calls.indexWhere(
      (call) => call.method == 'calculatePrayerTimes',
    );
    final permission = calls.indexWhere(
      (call) => call.method == 'checkPermissions',
    );
    final currentLocation = calls.indexWhere(
      (call) => call.method == 'getCurrentLocation',
    );
    final secondCalculation = calls.lastIndexWhere(
      (call) => call.method == 'calculatePrayerTimes',
    );

    expect(firstCalculation, greaterThanOrEqualTo(0));
    expect(permission, greaterThan(firstCalculation));
    expect(currentLocation, greaterThan(permission));
    expect(secondCalculation, greaterThan(currentLocation));
    expect(calls[secondCalculation].arguments, {
      'latitude': 44.4268,
      'longitude': 26.1025,
      'methodId': 'MWL',
      'timeZoneId': 'Europe/Bucharest',
      'usesDeviceTimeZone': true,
    });

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('prayer_location_prompted'), isTrue);
    expect(prefs.getBool('prayer_uses_device_location'), isTrue);
    expect(prefs.getDouble('prayer_latitude'), 44.4268);
    expect(prefs.getDouble('prayer_longitude'), 26.1025);
    expect(prefs.getString('prayer_timezone_id'), 'Europe/Bucharest');
    expect(locations, [
      [44.4268, 26.1025],
    ]);
  });

  testWidgets('Qibla errors are shown in Arabic when the sensor is unavailable',
      (tester) async {
    _installNativeMocks(calls: <MethodCall>[], locationGranted: false);

    await tester.pumpWidget(_prayerScreen(qiblaError: 'QIBLA_SENSOR_UNAVAILABLE'));
    await tester.pumpAndSettle();

    expect(
      find.text('مستشعر اتجاه الجهاز غير متاح. تحقق من المستشعرات وأعد المحاولة.'),
      findsOneWidget,
    );
  });
}
