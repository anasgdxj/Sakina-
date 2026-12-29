import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/features/countdown/data/ramadan_date_service.dart';

class _FakeRemoteConfig implements RamadanRemoteConfigSource {
  final String? value;
  final Object? error;
  String? requestedKey;
  String? requestedDefault;

  _FakeRemoteConfig({this.value, this.error});

  @override
  Future<String?> fetchRamadanStartIso({
    required String key,
    required String defaultValue,
  }) async {
    requestedKey = key;
    requestedDefault = defaultValue;
    if (error != null) throw error!;
    return value;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('loads the Remote Config date and caches its local ISO value', () async {
    final remote = _FakeRemoteConfig(value: '2027-02-10T00:00:00');
    final service = RamadanDateService(remoteConfigSource: remote);

    final result = await service.loadStartDate();
    final preferences = await SharedPreferences.getInstance();

    expect(result, DateTime(2027, 2, 10));
    expect(remote.requestedKey, RamadanDateService.remoteConfigKey);
    expect(remote.requestedDefault, RamadanDateService.defaultStartIso);
    expect(
      preferences.getString(RamadanDateService.cachedDatePreferenceKey),
      DateTime(2027, 2, 10).toIso8601String(),
    );
  });

  test('uses the required default date when the first Remote Config fetch fails', () async {
    final service = RamadanDateService(
      remoteConfigSource: _FakeRemoteConfig(error: Exception('offline')),
    );

    final result = await service.loadStartDate();
    final preferences = await SharedPreferences.getInstance();

    expect(result, DateTime(2027, 2, 8));
    expect(
      preferences.getString(RamadanDateService.cachedDatePreferenceKey),
      DateTime(2027, 2, 8).toIso8601String(),
    );
  });

  test('keeps the last valid cached date when a later fetch fails', () async {
    SharedPreferences.setMockInitialValues({
      RamadanDateService.cachedDatePreferenceKey: '2027-02-12T00:00:00',
    });
    final service = RamadanDateService(
      remoteConfigSource: _FakeRemoteConfig(error: Exception('offline')),
    );

    final result = await service.loadStartDate();

    expect(result, DateTime(2027, 2, 12));
  });

  test('ignores malformed Remote Config values and uses the default', () async {
    final service = RamadanDateService(
      remoteConfigSource: _FakeRemoteConfig(value: 'not-an-iso-date'),
    );

    final result = await service.loadStartDate();

    expect(result, DateTime(2027, 2, 8));
  });

  test('persists the seen_transition flag', () async {
    final service = RamadanDateService(
      remoteConfigSource: _FakeRemoteConfig(value: '2027-02-08T00:00:00'),
    );

    expect(await service.hasSeenTransition(), isFalse);
    await service.markTransitionSeen();
    expect(await service.hasSeenTransition(), isTrue);
  });
}
