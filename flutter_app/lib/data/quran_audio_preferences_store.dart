import 'package:shared_preferences/shared_preferences.dart';

import '../core/bridge/android_native_bridge.dart';

/// Stores the selected Quran reciter in Android DataStore, with a verified
/// SharedPreferences migration/fallback for older builds and non-Android previews.
class QuranAudioPreferencesStore {
  static const String _legacyReciterKey = 'quran_reciter_id';
  static const String defaultReciterId = 'ar.alafasy';

  static Future<String> loadPreferredReciter({
    required Set<String> supportedReciterIds,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final legacy = preferences.getString(_legacyReciterKey);
    final validLegacy = supportedReciterIds.contains(legacy) ? legacy : null;

    if (!AndroidNativeBridge.usesAndroidNativeStorage) {
      return validLegacy ?? defaultReciterId;
    }

    try {
      final native = await AndroidNativeBridge.getQuranReciterPreference();
      final nativeId = native['reciterId']?.toString();
      if (native['hasExplicitValue'] == true &&
          nativeId != null &&
          supportedReciterIds.contains(nativeId)) {
        await preferences.remove(_legacyReciterKey);
        return nativeId;
      }

      if (validLegacy != null) {
        final saved = await AndroidNativeBridge.setQuranReciterPreference(validLegacy);
        final verified = await AndroidNativeBridge.getQuranReciterPreference();
        if (saved == validLegacy &&
            verified['hasExplicitValue'] == true &&
            verified['reciterId'] == validLegacy) {
          await preferences.remove(_legacyReciterKey);
        }
        return validLegacy;
      }
      return defaultReciterId;
    } catch (_) {
      // Keep the old preference until Android confirms a durable DataStore write.
      return validLegacy ?? defaultReciterId;
    }
  }

  static Future<void> savePreferredReciter({
    required String reciterId,
    required Set<String> supportedReciterIds,
  }) async {
    if (!supportedReciterIds.contains(reciterId)) {
      throw ArgumentError.value(reciterId, 'reciterId', 'Unsupported Quran reciter.');
    }

    final preferences = await SharedPreferences.getInstance();
    if (AndroidNativeBridge.usesAndroidNativeStorage) {
      try {
        final saved = await AndroidNativeBridge.setQuranReciterPreference(reciterId);
        final verified = await AndroidNativeBridge.getQuranReciterPreference();
        if (saved == reciterId &&
            verified['hasExplicitValue'] == true &&
            verified['reciterId'] == reciterId) {
          await preferences.remove(_legacyReciterKey);
          return;
        }
      } catch (_) {
        // Fall back without discarding the user's selected reciter.
      }
    }
    await preferences.setString(_legacyReciterKey, reciterId);
  }
}
