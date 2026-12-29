import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/bridge/android_native_bridge.dart';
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
    final storedCoordinates =
        preferences.containsKey(latitudeKey) && preferences.containsKey(longitudeKey);
    Map<String, dynamic> native = const <String, dynamic>{};
    if (!storedCoordinates) {
      try {
        native = await AndroidNativeBridge.getPrayerPreferences();
      } catch (_) {
        native = const <String, dynamic>{};
      }
    }
    final latitude = _readDouble(
      preferences.get(latitudeKey) ?? native['latitude'],
      defaults.latitude,
      -90,
      90,
    );
    final longitude = _readDouble(
      preferences.get(longitudeKey) ?? native['longitude'],
      defaults.longitude,
      -180,
      180,
    );
    final hasStoredCoordinates = storedCoordinates ||
        (native['latitude'] is num && native['longitude'] is num);

    final rawMethod = preferences.getString(methodKey) ??
        native['methodId']?.toString();
    final reminderMinutes = preferences.getInt(reminderMinutesKey) ?? 10;
    final importedSettings = PrayerSettings(
      cityName: preferences.getString(cityNameKey) ??
          native['cityName']?.toString() ??
          defaults.cityName,
      latitude: latitude,
      longitude: longitude,
      timeZoneId: _validTimeZone(
        preferences.getString(timeZoneKey) ??
            native['timeZoneId']?.toString(),
        defaults.timeZoneId,
      ),
      calculationMethod: PrayerCalculationMethod.fromId(
        rawMethod ?? defaults.calculationMethod.id,
      ),
      madhab: PrayerMadhab.fromId(preferences.getString(madhabKey)),
      isConfigured: preferences.getBool(cityConfiguredKey) ??
          (hasStoredCoordinates &&
              (preferences.getString(cityNameKey) != null ||
                  native['cityName'] != null ||
                  native['hasExplicitLocation'] == true)),
      usesDeviceLocation: preferences.getBool(usesDeviceLocationKey) ??
          native['usesDeviceTimeZone'] == true,
      remindersEnabled: preferences.getBool(remindersEnabledKey) ?? false,
      reminderMinutesBefore: [5, 10, 15, 20, 30].contains(reminderMinutes)
          ? reminderMinutes
          : 10,
    );
    if (!preferences.containsKey(remindersEnabledKey) &&
        native['notificationsEnabled'] == true) {
      // New local notifications replace the older Android-native alarm path.
      // Disable legacy alarms once while importing the old city configuration.
      await AndroidNativeBridge.savePrayerPreferences(
        cityName: importedSettings.cityName,
        latitude: importedSettings.latitude,
        longitude: importedSettings.longitude,
        methodId: importedSettings.calculationMethod.id,
        timeZoneId: importedSettings.timeZoneId,
        usesDeviceTimeZone: importedSettings.usesDeviceLocation,
        notificationsEnabled: false,
      );
    }
    return importedSettings;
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
    await AndroidNativeBridge.savePrayerPreferences(
      cityName: settings.cityName.trim(),
      latitude: settings.latitude,
      longitude: settings.longitude,
      methodId: settings.calculationMethod.id,
      timeZoneId: settings.timeZoneId,
      usesDeviceTimeZone: settings.usesDeviceLocation,
      // The Flutter notification scheduler is now authoritative; prevent duplicate legacy alarms.
      notificationsEnabled: false,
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
