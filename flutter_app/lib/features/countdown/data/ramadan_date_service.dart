import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class RamadanRemoteConfigSource {
  Future<String?> fetchRamadanStartIso({
    required String key,
    required String defaultValue,
  });
}

class FirebaseRamadanRemoteConfigSource implements RamadanRemoteConfigSource {
  const FirebaseRamadanRemoteConfigSource();

  @override
  Future<String?> fetchRamadanStartIso({
    required String key,
    required String defaultValue,
  }) async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }

    final remoteConfig = FirebaseRemoteConfig.instance;
    await remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 6),
      ),
    );
    await remoteConfig.setDefaults(<String, Object>{key: defaultValue});
    await remoteConfig.fetchAndActivate();

    final value = remoteConfig.getString(key).trim();
    return value.isEmpty ? null : value;
  }
}

class RamadanDateService {
  static const String remoteConfigKey = 'ramadan_start_iso';
  static const String cachedDatePreferenceKey = 'ramadan_start_iso_last_value';
  static const String seenTransitionPreferenceKey = 'seen_transition';

  static const String defaultStartIso = '2027-02-08T00:00:00';
  static final DateTime defaultStartDate = DateTime(2027, 2, 8);

  final RamadanRemoteConfigSource _remoteConfigSource;
  final Future<SharedPreferences> Function() _preferencesProvider;

  RamadanDateService({
    RamadanRemoteConfigSource? remoteConfigSource,
    Future<SharedPreferences> Function()? preferencesProvider,
  })  : _remoteConfigSource =
            remoteConfigSource ?? const FirebaseRamadanRemoteConfigSource(),
        _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  Future<DateTime> loadStartDate() async {
    SharedPreferences? preferences;
    DateTime? cachedDate;

    try {
      preferences = await _preferencesProvider();
      cachedDate = _parseDate(preferences.getString(cachedDatePreferenceKey));
    } catch (_) {
      preferences = null;
    }

    try {
      final remoteValue = await _remoteConfigSource.fetchRamadanStartIso(
        key: remoteConfigKey,
        defaultValue: defaultStartIso,
      );
      final remoteDate = _parseDate(remoteValue);
      if (remoteDate != null) {
        await _cacheDate(preferences, remoteDate);
        return remoteDate;
      }
    } catch (_) {
      // Offline, missing Firebase configuration, and Remote Config errors
      // all fall back to the last valid local date or the in-app default.
    }

    final fallbackDate = cachedDate ?? defaultStartDate;
    await _cacheDate(preferences, fallbackDate);
    return fallbackDate;
  }

  Future<bool> hasSeenTransition() async {
    try {
      final preferences = await _preferencesProvider();
      return preferences.getBool(seenTransitionPreferenceKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> markTransitionSeen() async {
    try {
      final preferences = await _preferencesProvider();
      await preferences.setBool(seenTransitionPreferenceKey, true);
    } catch (_) {
      // The current process still completes the transition if local storage
      // is temporarily unavailable.
    }
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    try {
      return DateTime.parse(value.trim()).toLocal();
    } on FormatException {
      return null;
    }
  }

  Future<void> _cacheDate(
    SharedPreferences? preferences,
    DateTime date,
  ) async {
    if (preferences == null) return;
    try {
      await preferences.setString(
        cachedDatePreferenceKey,
        date.toIso8601String(),
      );
    } catch (_) {
      // A cache write failure must not prevent the countdown from opening.
    }
  }
}
