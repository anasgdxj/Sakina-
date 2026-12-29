import 'package:shared_preferences/shared_preferences.dart';

abstract final class TransitionPreferences {
  static const String soundEnabledKey = 'ramadan_transition_sound_enabled';
  static const bool defaultSoundEnabled = true;

  static Future<bool> loadSoundEnabled() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getBool(soundEnabledKey) ?? defaultSoundEnabled;
    } catch (_) {
      return defaultSoundEnabled;
    }
  }

  static Future<void> saveSoundEnabled(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(soundEnabledKey, enabled);
  }
}
