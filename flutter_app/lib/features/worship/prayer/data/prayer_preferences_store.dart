import 'package:shared_preferences/shared_preferences.dart';

import 'prayer_models.dart';

class PrayerPreferencesStore {
  static const String cityNameKey = 'prayer_city_name';
  static const String latitudeKey = 'prayer_latitude';
  static const String longitudeKey = 'prayer_longitude';
  static const String timeZoneKey = 'prayer_timezone_id';
  static const String methodKey = 'prayer_method';
  static const String madhabKey = 'prayer_madhab';
  static const String usesDeviceTimeZoneKey = 'prayer_uses_device_timezone';
  static const String usesDeviceLocationKey = 'prayer_uses_device_location';
  static const String remindersEnabledKey = 'prayer_reminders_enabled';
  static const String reminderMinutesKey = 'prayer_reminder_minutes_before';
  static const String cityConfiguredKey = 'prayer_city_user_selected';

  final Future<SharedPreferences> Function() _preferencesProvider;

  PrayerPreferencesStore({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  Future<PrayerSettings> load() async {
    final preferences = await _preferencesProvider();
    final defaults = PrayerSettings.initial;
    final latitude = _readDouble(preferences.get(latitudeKey), defaults.latitude, -90, 90);
    final longitude = _readDouble(preferences.get(longitudeKey), defaults.longitude, -180, 180);
    final hasStoredCoordinates =
        preferences.containsKey(latitudeKey) &&
        preferences.containsKey(longitudeKey);

    final rawMethod = preferences.getString(methodKey);
    final reminderMinutes = preferences.getInt(reminderMinutesKey) ?? 10;
    return PrayerSettings(
      cityName: preferences.getString(cityNameKey) ?? defaults.cityName,
      latitude: latitude,
      longitude: longitude,
      timeZoneId: _validTimeZone(
        preferences.getString(timeZoneKey),
        defaults.timeZoneId,
      ),
      calculationMethod: PrayerCalculationMethod.fromId(
        rawMethod ?? defaults.calculationMethod.id,
      ),
      madhab: PrayerMadhab.fromId(preferences.getString(madhabKey)),
      isConfigured: preferences.getBool(cityConfiguredKey) ??
          (hasStoredCoordinates && preferences.getString(cityNameKey) != null),
      usesDeviceLocation:
          preferences.getBool(usesDeviceLocationKey) ?? false,
      remindersEnabled:
          preferences.getBool(remindersEnabledKey) ?? false,
      reminderMinutesBefore: [5, 10, 15, 20, 30].contains(reminderMinutes)
          ? reminderMinutes
          : 10,
    );
  }

  Future<void> save(PrayerSettings settings) async {
    if (!settings.latitude.isFinite ||
        settings.latitude < -90 ||
        settings.latitude > 90 ||
        !settings.longitude.isFinite ||
        settings.longitude < -180 ||
        settings.longitude > 180 ||
        settings.cityName.trim().isEmpty ||
        settings.timeZoneId.trim().isEmpty) {
      throw const FormatException('Prayer location settings are invalid.');
    }
    if (![5, 10, 15, 20, 30].contains(settings.reminderMinutesBefore)) {
      throw const FormatException('Choose a supported reminder interval.');
    }

    final preferences = await _preferencesProvider();
    await preferences.setString(cityNameKey, settings.cityName.trim());
    await preferences.setDouble(latitudeKey, settings.latitude);
    await preferences.setDouble(longitudeKey, settings.longitude);
    await preferences.setString(timeZoneKey, settings.timeZoneId);
    await preferences.setString(methodKey, settings.calculationMethod.id);
    await preferences.setString(
      madhabKey,
      settings.madhab == PrayerMadhab.hanafi ? 'hanafi' : 'shafi',
    );
    await preferences.setBool(
      usesDeviceTimeZoneKey,
      settings.usesDeviceLocation,
    );
    await preferences.setBool(
      usesDeviceLocationKey,
      settings.usesDeviceLocation,
    );
    await preferences.setBool(cityConfiguredKey, settings.isConfigured);
    await preferences.setBool(remindersEnabledKey, settings.remindersEnabled);
    await preferences.setInt(
      reminderMinutesKey,
      settings.reminderMinutesBefore,
    );
  }

  double _readDouble(
    Object? value,
    double fallback,
    double minimum,
    double maximum,
  ) {
    final parsed = value is num ? value.toDouble() : double.tryParse('$value');
    if (parsed == null ||
        !parsed.isFinite ||
        parsed < minimum ||
        parsed > maximum) {
      return fallback;
    }
    return parsed;
  }

  String _validTimeZone(String? value, String fallback) {
    if (value == null || value.trim().isEmpty) return fallback;
    return value.trim();
  }
}
