import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/data/quran_audio_preferences_store.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');
const _supported = <String>{
  'ar.alafasy',
  'ar.abdulbasitmurattal',
  'ar.husary',
  'ar.minshawi',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, null);
  });

  test('uses the default reciter when no preference exists', () async {
    expect(
      await QuranAudioPreferencesStore.loadPreferredReciter(
        supportedReciterIds: _supported,
      ),
      QuranAudioPreferencesStore.defaultReciterId,
    );
  });

  test('loads a legacy preference outside Android', () async {
    SharedPreferences.setMockInitialValues({'quran_reciter_id': 'ar.husary'});

    expect(
      await QuranAudioPreferencesStore.loadPreferredReciter(
        supportedReciterIds: _supported,
      ),
      'ar.husary',
    );
  });

  test('migrates a legacy reciter into DataStore only after read-back verification',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({'quran_reciter_id': 'ar.husary'});
    var hasExplicitValue = false;
    var nativeReciter = 'ar.alafasy';

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      switch (call.method) {
        case 'getQuranReciterPreference':
          return <String, dynamic>{
            'hasExplicitValue': hasExplicitValue,
            'reciterId': nativeReciter,
          };
        case 'setQuranReciterPreference':
          nativeReciter = (call.arguments as Map)['reciterId'] as String;
          hasExplicitValue = true;
          return nativeReciter;
        default:
          return null;
      }
    });

    expect(
      await QuranAudioPreferencesStore.loadPreferredReciter(
        supportedReciterIds: _supported,
      ),
      'ar.husary',
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('quran_reciter_id'), isNull);
    expect(nativeReciter, 'ar.husary');
    expect(hasExplicitValue, isTrue);
  });

  test('an explicit native preference wins over a stale Flutter value', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({'quran_reciter_id': 'ar.husary'});

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      if (call.method == 'getQuranReciterPreference') {
        return <String, dynamic>{
          'hasExplicitValue': true,
          'reciterId': 'ar.minshawi',
        };
      }
      return null;
    });

    expect(
      await QuranAudioPreferencesStore.loadPreferredReciter(
        supportedReciterIds: _supported,
      ),
      'ar.minshawi',
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('quran_reciter_id'), isNull);
  });

  test('keeps the legacy value when native migration cannot be confirmed',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({'quran_reciter_id': 'ar.husary'});

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      if (call.method == 'getQuranReciterPreference') {
        return <String, dynamic>{
          'hasExplicitValue': false,
          'reciterId': 'ar.alafasy',
        };
      }
      if (call.method == 'setQuranReciterPreference') return null;
      return null;
    });

    expect(
      await QuranAudioPreferencesStore.loadPreferredReciter(
        supportedReciterIds: _supported,
      ),
      'ar.husary',
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('quran_reciter_id'), 'ar.husary');
  });

  test('saves and verifies the selected reciter in Android DataStore', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({'quran_reciter_id': 'ar.alafasy'});
    var nativeReciter = 'ar.alafasy';
    var hasExplicitValue = false;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      switch (call.method) {
        case 'setQuranReciterPreference':
          nativeReciter = (call.arguments as Map)['reciterId'] as String;
          hasExplicitValue = true;
          return nativeReciter;
        case 'getQuranReciterPreference':
          return <String, dynamic>{
            'hasExplicitValue': hasExplicitValue,
            'reciterId': nativeReciter,
          };
        default:
          return null;
      }
    });

    await QuranAudioPreferencesStore.savePreferredReciter(
      reciterId: 'ar.minshawi',
      supportedReciterIds: _supported,
    );

    expect(nativeReciter, 'ar.minshawi');
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('quran_reciter_id'), isNull);
  });

  test('rejects unsupported reciter IDs', () async {
    await expectLater(
      QuranAudioPreferencesStore.savePreferredReciter(
        reciterId: 'unknown',
        supportedReciterIds: _supported,
      ),
      throwsArgumentError,
    );
  });
}
