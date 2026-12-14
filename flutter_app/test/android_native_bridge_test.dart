import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';

const _nativeChannel = MethodChannel('com.aistudio.sakeenah/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, null);
  });

  test('requests city-specific prayer times from the Kotlin bridge', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'FAJR': <String, dynamic>{'minutes': 312, 'time': '05:12'},
        'SUNRISE': <String, dynamic>{'minutes': 389, 'time': '06:29'},
        'DHUHR': <String, dynamic>{'minutes': 744, 'time': '12:24'},
        'ASR': <String, dynamic>{'minutes': 966, 'time': '16:06'},
        'MAGHRIB': <String, dynamic>{'minutes': 1134, 'time': '18:54'},
        'ISHA': <String, dynamic>{'minutes': 1254, 'time': '20:54'},
      };
    });

    final schedule = await AndroidNativeBridge.calculatePrayerTimes(
      latitude: 41.0082,
      longitude: 28.9784,
      methodId: 'DIYANET',
    );

    expect(receivedCall?.method, 'calculatePrayerTimes');
    expect(receivedCall?.arguments, {
      'latitude': 41.0082,
      'longitude': 28.9784,
      'methodId': 'DIYANET',
    });
    expect(schedule['FAJR']?['time'], '05:12');
    expect(schedule['ISHA']?['minutes'], 1254);
  });
}
