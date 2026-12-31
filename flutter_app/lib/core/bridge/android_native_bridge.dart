import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// الجسر الأساسي بين Flutter (Dart) والوظائف الأصلية في أندرويد (Kotlin):
/// 1. قنوات الإشعارات والمنبهات المجدولة للصلوات (+ إعادة الجدولة بعد إعادة التشغيل).
/// 2. خدمة التلاوة الصوتية بالخلفية مع إدارة AudioFocusRequest وإشعار الوسائط.
/// 3. مستشعر اتجاه القبلة عبر EventChannel (TYPE_ROTATION_VECTOR).
/// 4. أذونات نظام أندرويد ومشاركة الملفات المحلية عبر FileProvider.
class AndroidNativeBridge {
  static const MethodChannel _method = MethodChannel('com.aistudio.sakeenah/native');
  static const EventChannel _qiblaEvents = EventChannel('com.aistudio.sakeenah/qibla_azimuth');
  static const EventChannel _audioEvents = EventChannel('com.aistudio.sakeenah/audio_state');

  static bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// جدولة منبهات الصلوات الخمس على أندرويد عبر AlarmManager + BootRescheduleReceiver
  static Future<bool> schedulePrayerReminders({
    required double latitude,
    required double longitude,
    required String methodId,
    required String languageCode,
    required bool enabled,
  }) async {
    if (!_isAndroid) return true; // على iOS تُدار عبر UNUserNotificationCenter
    try {
      final result = await _method.invokeMethod<bool>('schedulePrayerReminders', {
        'latitude': latitude,
        'longitude': longitude,
        'methodId': methodId,
        'languageCode': languageCode,
        'enabled': enabled,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens Android's explicit battery-optimization exemption prompt for background reminders.
  static Future<bool> requestAdhkarBatteryProtection() async {
    if (!_isAndroid) return true;
    try {
      return await _method.invokeMethod<bool>('requestAdhkarBatteryProtection') ?? false;
    } on PlatformException catch (error) {
      debugPrint('Sakinah battery protection request failed: ${error.code}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> isAdhkarBatteryProtected() async {
    if (!_isAndroid) return true;
    try {
      return await _method.invokeMethod<bool>('isAdhkarBatteryProtected') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Android draw-over-other-apps permission for the user-controlled floating dhikr pill.
  static Future<bool> isFloatingIslandPermissionGranted() async {
    if (!_isAndroid) return true;
    try {
      return await _method.invokeMethod<bool>('isFloatingIslandPermissionGranted') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Opens Android's special-access screen. The user must explicitly grant the permission.
  static Future<bool> requestFloatingIslandPermission() async {
    if (!_isAndroid) return true;
    try {
      return await _method.invokeMethod<bool>('requestFloatingIslandPermission') ?? false;
    } on PlatformException catch (error) {
      debugPrint('Sakinah floating permission request failed: ${error.code}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<Map<String, dynamic>> getFloatingDhikrSettings() async {
    if (!_isAndroid) return const {};
    try {
      return await _method.invokeMapMethod<String, dynamic>('getFloatingDhikrSettings') ?? const {};
    } on PlatformException {
      return const {};
    } on MissingPluginException {
      return const {};
    }
  }

  static Future<bool> configureFloatingDhikr({
    required bool enabled,
    required int styleId,
    required int durationSeconds,
    required int intervalMinutes,
    required int snoozeMinutes,
  }) async {
    if (!_isAndroid) return false;
    try {
      return await _method.invokeMethod<bool>('configureFloatingDhikr', {
        'enabled': enabled,
        'styleId': styleId,
        'durationSeconds': durationSeconds,
        'intervalMinutes': intervalMinutes,
        'snoozeMinutes': snoozeMinutes,
      }) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> startFloatingIsland() async {
    if (!_isAndroid) return false;
    try {
      return await _method.invokeMethod<bool>('startFloatingIsland') ?? false;
    } on PlatformException catch (error) {
      debugPrint('Sakinah floating island start failed: ${error.code}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> stopFloatingIsland() async {
    if (!_isAndroid) return false;
    try {
      return await _method.invokeMethod<bool>('stopFloatingIsland') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Read cached tafsir and translations from the original Room-backed Quran repository.
  static Future<Map<String, dynamic>?> loadSurahDetails(int surahNumber) async {
    if (!_isAndroid) return null;
    try {
      return await _method.invokeMapMethod<String, dynamic>(
        'loadSurahDetails',
        {'surahNumber': surahNumber},
      );
    } on PlatformException catch (error) {
      debugPrint('Sakinah surah details unavailable: ${error.code}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Read the existing native DataStore preferences without replacing already-saved Flutter values.
  static Future<Map<String, dynamic>?> getNativePreferences() async {
    if (!_isAndroid) return null;
    try {
      return await _method.invokeMapMethod<String, dynamic>('getNativePreferences');
    } on PlatformException catch (error) {
      debugPrint('Sakinah native preferences read failed: ${error.code}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Keep the original Android DataStore in sync with changes made in the v2 UI.
  static Future<bool> syncNativePreferences({
    required String languageCode,
    required String themeMode,
    required String cityName,
    required double latitude,
    required double longitude,
    required String calculationMethod,
    required int dailyGoalPages,
    required int lastReadSurah,
    required int lastReadAyah,
    required int tasbihCount,
    required bool notificationsEnabled,
  }) async {
    if (!_isAndroid) return true;
    try {
      return await _method.invokeMethod<bool>('syncNativePreferences', {
        'languageCode': languageCode,
        'themeMode': themeMode,
        'cityName': cityName,
        'latitude': latitude,
        'longitude': longitude,
        'calculationMethod': calculationMethod,
        'dailyGoalPages': dailyGoalPages,
        'lastReadSurah': lastReadSurah,
        'lastReadAyah': lastReadAyah,
        'tasbihCount': tasbihCount,
        'notificationsEnabled': notificationsEnabled,
      }) ?? false;
    } on PlatformException catch (error) {
      debugPrint('Sakinah native preferences sync failed: ${error.code}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// التحقق من إذن الإشعارات (Android 13+ POST_NOTIFICATIONS) والموقع التقريبي (ACCESS_COARSE_LOCATION)
  static Future<Map<String, bool>> checkAndRequestPermissions({
    bool requestNotifications = false,
    bool requestLocation = false,
  }) async {
    if (!_isAndroid) {
      return {'notifications': true, 'location': true};
    }
    try {
      final raw = await _method.invokeMapMethod<String, bool>('checkPermissions', {
        'requestNotifications': requestNotifications,
        'requestLocation': requestLocation,
      });
      return raw ?? {'notifications': false, 'location': false};
    } on PlatformException {
      return {'notifications': false, 'location': false};
    }
  }

  /// يطلب موقعاً حديثاً بعد موافقة المستخدم، ويعيد null عند تعذّر الحصول عليه.
  static Future<Map<String, dynamic>?> getCurrentLocation() async {
    if (!_isAndroid) return null;
    try {
      final result = await _method.invokeMapMethod<String, dynamic>('getCurrentLocation');
      return result;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// تشغيل التلاوة في خدمة الخلفية (QuranPlaybackService) مع AudioFocusRequest
  static Future<void> playQuranAudio({
    required int surahNumber,
    required int ayahNumber,
    required String audioUrl,
    required String reciterArabicName,
    int repeatTarget = 1,
  }) async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('playQuranAudio', {
      'surahNumber': surahNumber,
      'ayahNumber': ayahNumber,
      'audioUrl': audioUrl,
      'reciterArabicName': reciterArabicName,
      'repeatTarget': repeatTarget,
    });
  }

  static Future<void> playQuranSurah({
    required int surahNumber,
    required List<Map<String, dynamic>> ayahs,
    required String reciterArabicName,
  }) async {
    if (!_isAndroid || ayahs.isEmpty) return;
    await _method.invokeMethod<void>('playQuranSurah', {
      'surahNumber': surahNumber,
      'ayahs': ayahs,
      'reciterArabicName': reciterArabicName,
    });
  }

  static Future<void> toggleQuranAudio() async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('toggleQuranAudio');
  }

  static Future<void> stopQuranAudio() async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('stopQuranAudio');
  }

  /// مشاركة نص أو ملف محلي آمن عبر FileProvider في أندرويد
  static Future<void> shareLocalNoteOrFile({
    required String title,
    required String content,
    String? fileName,
  }) async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('shareContent', {
      'title': title,
      'content': content,
      'fileName': fileName,
    });
  }

  /// بث اتجاه البوصلة الفوري بالدرجات من مستشعرات أندرويد الأصلية
  static Stream<double> observeQiblaAzimuth() {
    if (!_isAndroid) return const Stream.empty();
    return _qiblaEvents
        .receiveBroadcastStream()
        .map((event) => (event as num).toDouble());
  }

  /// بث حالة مشغل القرآن بالخلفية لحظياً للواجهة
  static Stream<Map<String, dynamic>> observeAudioState() {
    if (!_isAndroid) return const Stream.empty();
    return _audioEvents
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
  }
}
