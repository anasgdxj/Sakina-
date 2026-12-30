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
  static const EventChannel _ambientSoundEvents = EventChannel('com.aistudio.sakeenah/ambient_sound');
  static const EventChannel _assistantEvents = EventChannel('com.aistudio.sakeenah/assistant_stream');

  /// Read spaced-repetition memorization records from the shared Android Room database.
  static Future<Set<String>> getQuranBookmarks() async {
    if (!_isAndroid) return <String>{};
    final rows = await _method.invokeListMethod<dynamic>('getQuranBookmarks') ?? const [];
    return rows.whereType<String>().where((value) {
      final parts = value.split(':');
      if (parts.length != 2) return false;
      final surah = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      return surah != null && ayah != null && surah >= 1 && surah <= 114 && ayah >= 1;
    }).toSet();
  }

  static Future<Map<String, dynamic>> getQuranReciterPreference() async {
    if (!_isAndroid) {
      return const <String, dynamic>{
        'hasExplicitValue': false,
        'reciterId': 'ar.alafasy',
      };
    }
    final result = await _method.invokeMapMethod<String, dynamic>(
      'getQuranReciterPreference',
    );
    if (result == null) {
      throw PlatformException(
        code: 'EMPTY_QURAN_RECITER_PREFERENCE',
        message: 'Android did not return the saved Quran reciter.',
      );
    }
    return result;
  }

  static Future<String> setQuranReciterPreference(String reciterId) async {
    if (!_isAndroid) return reciterId;
    final saved = await _method.invokeMethod<String>(
      'setQuranReciterPreference',
      <String, Object?>{'reciterId': reciterId},
    );
    if (saved != reciterId) {
      throw PlatformException(
        code: 'QURAN_RECITER_SAVE_NOT_CONFIRMED',
        message: 'Android did not confirm the selected Quran reciter.',
      );
    }
    return saved!;
  }

  static Future<bool> setQuranBookmark({
    required int surahNumber,
    required int ayahNumber,
    required bool saved,
  }) async {
    if (!_isAndroid) return saved;
    return await _method.invokeMethod<bool>('setQuranBookmark', {
          'surahNumber': surahNumber,
          'ayahNumber': ayahNumber,
          'saved': saved,
        }) ??
        false;
  }

  static Future<List<Map<String, dynamic>>> getHifzProgress() async {
    if (!_isAndroid) return const [];
    final rows = await _method.invokeListMethod<dynamic>('getHifzProgress') ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<List<Map<String, dynamic>>> updateAyahHifzMastery({
    required int surahNumber,
    required int ayahNumber,
    required String level,
  }) async {
    if (!_isAndroid) throw UnsupportedError('Memorization tracking requires the Android local database.');
    final rows = await _method.invokeListMethod<dynamic>('updateAyahHifzMastery', {
      'surahNumber': surahNumber,
      'ayahNumber': ayahNumber,
      'level': level,
    }) ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  /// Personal adhkar are stored in the same Android Room database as the legacy app.
  static Future<List<Map<String, dynamic>>> getCustomDhikrs() async {
    if (!_isAndroid) return const [];
    final rows = await _method.invokeListMethod<dynamic>('getCustomDhikrs') ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<List<Map<String, dynamic>>> addCustomDhikr({
    required String arabicText,
    required String sourceNote,
    required int targetCount,
  }) async {
    if (!_isAndroid) throw UnsupportedError('Custom adhkar require the Android local database.');
    final rows = await _method.invokeListMethod<dynamic>('addCustomDhikr', {
      'arabicText': arabicText,
      'sourceNote': sourceNote,
      'targetCount': targetCount,
    }) ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<List<Map<String, dynamic>>> incrementCustomDhikr(String id) async {
    if (!_isAndroid) throw UnsupportedError('Custom adhkar require the Android local database.');
    final rows = await _method.invokeListMethod<dynamic>('incrementCustomDhikr', {'id': id}) ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<List<Map<String, dynamic>>> deleteCustomDhikr(String id) async {
    if (!_isAndroid) throw UnsupportedError('Custom adhkar require the Android local database.');
    final rows = await _method.invokeListMethod<dynamic>('deleteCustomDhikr', {'id': id}) ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<List<Map<String, dynamic>>> getDhikrBookmarks() async {
    if (!_isAndroid) return const [];
    final rows = await _method.invokeListMethod<dynamic>('getDhikrBookmarks') ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<List<Map<String, dynamic>>> addDhikrBookmark({
    required String referenceId,
    required String title,
    required String subtitle,
  }) async {
    if (!_isAndroid) throw UnsupportedError('Saved adhkar require the Android local database.');
    final rows = await _method.invokeListMethod<dynamic>('addDhikrBookmark', {
      'referenceId': referenceId,
      'title': title,
      'subtitle': subtitle,
    }) ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<List<Map<String, dynamic>>> deleteDhikrBookmark(String id) async {
    if (!_isAndroid) throw UnsupportedError('Saved adhkar require the Android local database.');
    final rows = await _method.invokeListMethod<dynamic>('deleteDhikrBookmark', {'id': id}) ?? const [];
    return rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }
  /// Archive and import Noor user data exactly once before the redesigned experience opens.
  /// The native importer verifies SHA-256 manifests and keeps the source archive for recovery.
  static Future<Map<String, dynamic>> ensureLegacyNoorDataMigrated() async {
    if (!_isAndroid) return const <String, dynamic>{'status': 'not_required'};
    try {
      final result = await _method.invokeMapMethod<String, dynamic>(
        'ensureLegacyNoorDataMigrated',
      );
      if (result == null || result['status'] != 'complete') {
        throw PlatformException(
          code: 'NOOR_DATA_MIGRATION_FAILED',
          message: 'Android did not confirm the Noor data archive and import.',
        );
      }
      return result;
    } on MissingPluginException {
      if (kReleaseMode) rethrow;
      return const <String, dynamic>{'status': 'not_available_in_preview'};
    }
  }

  static const EventChannel _shortcutEvents = EventChannel('com.aistudio.sakeenah/shortcut_events');

  @visibleForTesting
  static bool? androidOverrideForTesting;

  static bool get _isAndroid =>
      !kIsWeb && (androidOverrideForTesting ?? (defaultTargetPlatform == TargetPlatform.android));

  /// True when persistent personal records are backed by the Android Room database.
  static bool get usesAndroidNativeStorage => _isAndroid;

  static Future<List<Map<String, dynamic>>> getLocalJournalEntries() async {
    if (!_isAndroid) return const <Map<String, dynamic>>[];
    final rows = await _method.invokeListMethod<dynamic>('getLocalJournalEntries') ?? const [];
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  static Future<Map<String, dynamic>?> saveLocalJournalEntry({
    required String id,
    required String title,
    required String body,
    required String moodKey,
    required String hijriDate,
    required int createdAtMillis,
  }) async {
    if (!_isAndroid) return null;
    return _method.invokeMapMethod<String, dynamic>('saveLocalJournalEntry', {
      'id': id,
      'title': title,
      'body': body,
      'moodKey': moodKey,
      'hijriDate': hijriDate,
      'createdAtMillis': createdAtMillis,
    });
  }

  static Future<bool> deleteLocalJournalEntry(String id) async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>(
          'deleteLocalJournalEntry',
          <String, Object?>{'id': id},
        ) ??
        false;
  }


  /// Read the current Hijri date and lunar phase from the native Android calendar engine.
  static Future<Map<String, dynamic>> getHijriSnapshot() async {
    if (!_isAndroid) {
      throw UnsupportedError('Hijri calendar currently requires the native Android engine.');
    }
    final snapshot = await _method.invokeMapMethod<String, dynamic>('getHijriSnapshot');
    if (snapshot == null) {
      throw PlatformException(
        code: 'EMPTY_HIJRI_SNAPSHOT',
        message: 'Native Hijri calendar returned no data.',
      );
    }
    return snapshot;
  }

  /// Read the saved Kotlin prayer configuration so the Flutter UI can migrate it once.
  static Future<Map<String, dynamic>> getPrayerPreferences() async {
    if (!_isAndroid) {
      return <String, dynamic>{'hasExplicitLocation': false};
    }
    final settings = await _method.invokeMapMethod<String, dynamic>('getPrayerPreferences');
    if (settings == null) {
      throw PlatformException(
        code: 'EMPTY_PRAYER_SETTINGS',
        message: 'Native prayer settings returned no data.',
      );
    }
    return settings;
  }

  /// Persist prayer settings in Android DataStore as a fallback when
  /// Flutter SharedPreferences is unavailable in a release build.
  static Future<bool> savePrayerPreferences({
    required String cityName,
    required double latitude,
    required double longitude,
    required String methodId,
    required String timeZoneId,
    required bool usesDeviceTimeZone,
    bool? notificationsEnabled,
  }) async {
    if (!_isAndroid) return true;
    return await _method.invokeMethod<bool>('savePrayerPreferences', {
          'cityName': cityName,
          'latitude': latitude,
          'longitude': longitude,
          'methodId': methodId,
          'timeZoneId': timeZoneId,
          'usesDeviceTimeZone': usesDeviceTimeZone,
          if (notificationsEnabled != null)
            'notificationsEnabled': notificationsEnabled,
        }) ??
        false;
  }

  static Future<Map<String, dynamic>> getPersonalProgressSnapshot() async {
    if (!_isAndroid) {
      return const <String, dynamic>{
        'schemaVersion': 1,
        'hasReadingPosition': false,
        'lastReadSurah': 1,
        'lastReadAyah': 1,
        'hasTasbihTotal': false,
        'tasbihTotalCount': 0,
        'hasDailyQuranGoal': false,
        'dailyQuranGoalPages': 4,
      };
    }
    final result = await _method.invokeMapMethod<String, dynamic>('getPersonalProgressSnapshot');
    if (result == null) {
      throw PlatformException(
        code: 'EMPTY_PERSONAL_PROGRESS',
        message: 'Android did not return the saved worship progress.',
      );
    }
    return result;
  }

  static Future<Map<String, dynamic>> mergePersonalProgressSnapshot({
    required Map<String, dynamic> snapshot,
  }) async {
    if (!_isAndroid) return Map<String, dynamic>.from(snapshot);
    final result = await _method.invokeMapMethod<String, dynamic>(
      'mergePersonalProgressSnapshot',
      <String, dynamic>{'snapshot': snapshot},
    );
    if (result == null) {
      throw PlatformException(
        code: 'EMPTY_PERSONAL_PROGRESS_RESTORE',
        message: 'Android did not confirm the restored worship progress.',
      );
    }
    return result;
  }

  static Future<bool> saveQuranReadingPosition({
    required int surahNumber,
    required int ayahNumber,
  }) async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>('saveQuranReadingPosition', {
          'surahNumber': surahNumber,
          'ayahNumber': ayahNumber,
        }) ??
        false;
  }

  static Future<int> saveTasbihTotalCount(int totalCount) async {
    if (totalCount < 0) throw ArgumentError.value(totalCount, 'totalCount');
    if (!_isAndroid) return totalCount;
    final value = await _method.invokeMethod<int>('saveTasbihTotalCount', {
      'totalCount': totalCount,
    });
    if (value == null) {
      throw PlatformException(
        code: 'EMPTY_TASBIH_SAVE',
        message: 'Android did not confirm the saved tasbih count.',
      );
    }
    return value;
  }

  static Future<Map<String, dynamic>> getQuietHoursSettings() async {
    if (!_isAndroid) {
      return <String, dynamic>{
        'enabled': false,
        'startMinute': 22 * 60,
        'endMinute': 7 * 60,
        'allowPrayerReminders': true,
      };
    }
    final settings = await _method.invokeMapMethod<String, dynamic>('getQuietHoursSettings');
    return settings ?? <String, dynamic>{
      'enabled': false,
      'startMinute': 22 * 60,
      'endMinute': 7 * 60,
      'allowPrayerReminders': true,
    };
  }

  static Future<Map<String, dynamic>> saveQuietHoursSettings({
    required bool enabled,
    required int startMinute,
    required int endMinute,
    required bool allowPrayerReminders,
  }) async {
    if (!_isAndroid) {
      return <String, dynamic>{
        'enabled': enabled,
        'startMinute': startMinute,
        'endMinute': endMinute,
        'allowPrayerReminders': allowPrayerReminders,
      };
    }
    final value = await _method.invokeMapMethod<String, dynamic>(
      'saveQuietHoursSettings',
      <String, dynamic>{
        'enabled': enabled,
        'startMinute': startMinute,
        'endMinute': endMinute,
        'allowPrayerReminders': allowPrayerReminders,
      },
    );
    if (value == null) {
      throw PlatformException(
        code: 'EMPTY_QUIET_HOURS_SETTINGS',
        message: 'Android did not return the saved quiet-hours settings.',
      );
    }
    return value;
  }

  /// حساب مواقيت اليوم في Kotlin باستخدام إحداثيات المدينة وطريقة الحساب المختارة.
  static Future<({
    Map<String, Map<String, dynamic>> prayers,
    int currentLocalMinutes,
    int utcOffsetMinutes,
  })> calculatePrayerTimes({
    required double latitude,
    required double longitude,
    required String methodId,
    required String timeZoneId,
    required bool usesDeviceTimeZone,
  }) async {
    if (!_isAndroid) {
      throw UnsupportedError('Prayer-time calculation currently requires the native Android engine.');
    }
    final raw = await _method.invokeMapMethod<String, dynamic>('calculatePrayerTimes', {
      'latitude': latitude,
      'longitude': longitude,
      'methodId': methodId,
      'timeZoneId': timeZoneId,
      'usesDeviceTimeZone': usesDeviceTimeZone,
    });
    if (raw == null || raw['prayers'] is! Map) {
      throw PlatformException(code: 'EMPTY_PRAYER_SCHEDULE', message: 'Native prayer calculator returned no schedule.');
    }
    final prayerMap = Map<String, dynamic>.from(raw['prayers'] as Map);
    final currentLocalMinutes = raw['currentLocalMinutes'];
    final utcOffsetMinutes = raw['utcOffsetMinutes'];
    if (currentLocalMinutes is! num || utcOffsetMinutes is! num) {
      throw PlatformException(code: 'INVALID_PRAYER_TIME_ZONE', message: 'Native prayer calculator returned no local-time metadata.');
    }
    return (
      prayers: prayerMap.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      ),
      currentLocalMinutes: currentLocalMinutes.toInt(),
      utcOffsetMinutes: utcOffsetMinutes.toInt(),
    );
  }

  /// جدولة منبهات الصلوات الخمس على أندرويد عبر AlarmManager + BootRescheduleReceiver
  static Future<bool> schedulePrayerReminders({
    required double latitude,
    required double longitude,
    required String methodId,
    required String languageCode,
    required bool enabled,
    required String timeZoneId,
    required bool usesDeviceTimeZone,
    String? cityName,
  }) async {
    if (!_isAndroid) return true; // على iOS تُدار عبر UNUserNotificationCenter
    try {
      final result = await _method.invokeMethod<bool>('schedulePrayerReminders', {
        'latitude': latitude,
        'longitude': longitude,
        'methodId': methodId,
        'languageCode': languageCode,
        'timeZoneId': timeZoneId,
        'usesDeviceTimeZone': usesDeviceTimeZone,
        'cityName': cityName,
        'enabled': enabled,
      });
      return result ?? false;
    } on PlatformException {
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

  /// Get a one-time approximate location only after the user grants permission.
  /// Coordinates are returned to the local UI for on-device prayer calculations.
  static Future<Map<String, dynamic>> getCurrentLocation() async {
    if (!_isAndroid) {
      throw UnsupportedError('Current location currently requires Android.');
    }
    final result = await _method.invokeMapMethod<String, dynamic>('getCurrentLocation');
    if (result == null) {
      throw PlatformException(
        code: 'LOCATION_UNAVAILABLE',
        message: 'The device did not provide a location.',
      );
    }
    return result;
  }

  /// تشغيل التلاوة في خدمة الخلفية (QuranPlaybackService) مع AudioFocusRequest
  static Future<void> playQuranAudio({
    required int surahNumber,
    required int ayahNumber,
    required String audioUrl,
    required String reciterArabicName,
    required String reciterId,
    int repeatTarget = 1,
  }) async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('playQuranAudio', {
      'surahNumber': surahNumber,
      'ayahNumber': ayahNumber,
      'audioUrl': audioUrl,
      'reciterArabicName': reciterArabicName,
      'reciterId': reciterId,
      'repeatTarget': repeatTarget,
    });
  }

  /// Play every ayah in the selected surah in order, keeping playback in Android's media service.
  static Future<void> playQuranSurahAudio({
    required int surahNumber,
    required List<Map<String, int>> ayahs,
    required String reciterArabicName,
    required String reciterId,
    int repeatTarget = 1,
  }) async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('playQuranSurahAudio', {
      'surahNumber': surahNumber,
      'ayahs': ayahs,
      'reciterArabicName': reciterArabicName,
      'reciterId': reciterId,
      'repeatTarget': repeatTarget,
    });
  }

  /// Stream download progress from the Android app-private Quran audio cache.
  static Stream<Map<String, dynamic>> observeQuranAudioDownloadProgress() {
    if (!_isAndroid) return const Stream.empty();
    return const EventChannel('com.aistudio.sakeenah/audio_download')
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
  }

  static Future<Map<String, dynamic>> getQuranAudioDownloadStatus({
    required int surahNumber,
    required String reciterId,
  }) async {
    if (!_isAndroid) {
      return <String, dynamic>{
        'status': 'unsupported',
        'downloadedAyahs': 0,
        'totalAyahs': 0,
        'downloadedBytes': 0,
      };
    }
    final status = await _method.invokeMapMethod<String, dynamic>(
      'getQuranAudioDownloadStatus',
      {'surahNumber': surahNumber, 'reciterId': reciterId},
    );
    if (status == null) {
      throw PlatformException(
        code: 'EMPTY_AUDIO_DOWNLOAD_STATUS',
        message: 'Native audio download manager returned no status.',
      );
    }
    return status;
  }

  static Future<bool> downloadQuranSurah({
    required int surahNumber,
    required String reciterId,
  }) async {
    if (!_isAndroid) {
      throw UnsupportedError('Offline Quran audio downloads require Android storage services.');
    }
    return await _method.invokeMethod<bool>('downloadQuranSurah', {
          'surahNumber': surahNumber,
          'reciterId': reciterId,
        }) ??
        false;
  }

  static Future<bool> cancelQuranSurahDownload() async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>('cancelQuranSurahDownload') ?? false;
  }

  static Future<bool> deleteQuranSurahAudio({
    required int surahNumber,
    required String reciterId,
  }) async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>('deleteQuranSurahAudio', {
          'surahNumber': surahNumber,
          'reciterId': reciterId,
        }) ??
        false;
  }

  static Future<void> toggleQuranAudio() async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('toggleQuranAudio');
  }

  static Future<void> stopQuranAudio() async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('stopQuranAudio');
  }

  static Future<Map<String, dynamic>> getQuranRecitationTimer() async {
    if (!_isAndroid) return <String, dynamic>{'mode': 'OFF'};
    final value = await _method.invokeMapMethod<String, dynamic>('getQuranRecitationTimer');
    return value ?? <String, dynamic>{'mode': 'OFF'};
  }

  static Future<Map<String, dynamic>> setQuranRecitationTimer({
    required String mode,
    int? durationMinutes,
  }) async {
    if (!_isAndroid) {
      throw UnsupportedError('The recitation timer requires Android background audio services.');
    }
    final value = await _method.invokeMapMethod<String, dynamic>(
      'setQuranRecitationTimer',
      <String, dynamic>{
        'mode': mode,
        if (durationMinutes != null) 'durationMinutes': durationMinutes,
      },
    );
    if (value == null) {
      throw PlatformException(
        code: 'EMPTY_RECITATION_TIMER',
        message: 'Android did not return the recitation timer state.',
      );
    }
    return value;
  }

  static Future<bool> cancelQuranRecitationTimer() async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>('cancelQuranRecitationTimer') ?? false;
  }

  /// Read the initial launcher shortcut destination for cold-start navigation.
  static Future<String?> getLaunchDestination() async {
    if (!_isAndroid) return null;
    return _method.invokeMethod<String>('getLaunchDestination');
  }

  /// Listen for shortcut taps while the app is already running.
  static Stream<String> observeShortcutDestinations() {
    if (!_isAndroid) return const Stream.empty();
    return _shortcutEvents
        .receiveBroadcastStream()
        .map((event) => event.toString());
  }

  /// Return the optional Google account status without exposing email or phone details.
  static Future<Map<String, dynamic>> getGoogleAccountStatus() async {
    if (!_isAndroid) return <String, dynamic>{'signedIn': false, 'supported': false};
    final status = await _method.invokeMapMethod<String, dynamic>('getGoogleAccountStatus');
    return status ?? <String, dynamic>{'signedIn': false};
  }

  /// Optional Google Sign-In. Local guest usage remains available without an account.
  static Future<Map<String, dynamic>> signInWithGoogle() async {
    if (!_isAndroid) return <String, dynamic>{'status': 'unsupported'};
    final status = await _method.invokeMapMethod<String, dynamic>('signInWithGoogle');
    return status ?? <String, dynamic>{'status': 'failed'};
  }

  static Future<bool> signOutGoogle() async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>('signOutGoogle') ?? false;
  }

  /// Read and update the guest-first habit journal stored in the Android Room database.
  static Future<List<Map<String, dynamic>>> getHabitLogs() async {
    if (!_isAndroid) return const <Map<String, dynamic>>[];
    final rows = await _method.invokeListMethod<dynamic>('getHabitLogs') ?? const [];
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  static Future<List<Map<String, dynamic>>> updateHabitLog({
    required String field,
    bool? enabled,
    int? pagesDelta,
  }) async {
    if (!_isAndroid) {
      throw UnsupportedError('Habit tracking currently requires the native Android database.');
    }
    final rows = await _method.invokeListMethod<dynamic>('updateHabitLog', {
      'field': field,
      if (enabled != null) 'enabled': enabled,
      if (pagesDelta != null) 'pagesDelta': pagesDelta,
    }) ?? const [];
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  /// Streaming events emitted by the native Firebase AI research assistant.
  static Stream<Map<String, dynamic>> observeAssistantEvents() {
    if (!_isAndroid) return const Stream.empty();
    return _assistantEvents
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
  }

  static Future<String> askIslamicAssistant({
    required String prompt,
    required List<Map<String, String>> history,
    required String languageCode,
    required bool useDeepThinking,
  }) async {
    if (!_isAndroid) {
      throw UnsupportedError('The research assistant currently requires Android Firebase services.');
    }
    return await _method.invokeMethod<String>('askIslamicAssistant', {
      'prompt': prompt,
      'history': history,
      'languageCode': languageCode,
      'useDeepThinking': useDeepThinking,
    }) ?? '';
  }

  static Future<void> cancelIslamicAssistant() async {
    if (!_isAndroid) return;
    await _method.invokeMethod<bool>('cancelIslamicAssistant');
  }

  /// Check the latest public Sakeenah GitHub release and select the best APK for this device ABI.
  static Future<Map<String, dynamic>> checkAppUpdate() async {
    if (!_isAndroid) return <String, dynamic>{'status': 'unsupported'};
    final result = await _method.invokeMapMethod<String, dynamic>('checkAppUpdate');
    return result ?? <String, dynamic>{'status': 'failed', 'message': 'No update response received.'};
  }

  /// Download the selected per-ABI update into app-private cache and verify SHA-256.
  static Future<Map<String, dynamic>> downloadAppUpdate() async {
    if (!_isAndroid) return <String, dynamic>{'status': 'unsupported'};
    final result = await _method.invokeMapMethod<String, dynamic>('downloadAppUpdate');
    return result ?? <String, dynamic>{'status': 'failed', 'message': 'No download response received.'};
  }

  /// Open Android's package installer for the verified APK.
  static Future<String> installAppUpdate() async {
    if (!_isAndroid) return 'unsupported';
    return await _method.invokeMethod<String>('installAppUpdate') ?? 'failed';
  }

  /// Read every Room-backed personal record for the explicit local backup flow.
  static Future<Map<String, dynamic>> exportLocalDataBackupSnapshot() async {
    if (!_isAndroid) {
      return <String, dynamic>{
        'schemaVersion': 1,
        'bookmarks': <Map<String, dynamic>>[],
        'khatmahPlans': <Map<String, dynamic>>[],
        'habitLogs': <Map<String, dynamic>>[],
        'customDhikrs': <Map<String, dynamic>>[],
        'hifzProgress': <Map<String, dynamic>>[],
        'researchNotes': <Map<String, dynamic>>[],
      };
    }
    final result = await _method.invokeMapMethod<String, dynamic>(
      'exportLocalDataBackupSnapshot',
    );
    if (result == null || result['schemaVersion'] != 1) {
      throw PlatformException(
        code: 'LOCAL_BACKUP_EXPORT_FAILED',
        message: 'Android did not return a valid local-data snapshot.',
      );
    }
    return result;
  }

  /// Merge Room-backed records transactionally. Existing user rows are never cleared.
  static Future<Map<String, dynamic>> restoreLocalDataBackupSnapshot({
    required Map<String, dynamic> snapshot,
    required List<String> quranBookmarks,
  }) async {
    if (!_isAndroid) {
      return <String, dynamic>{
        'addedLocalBookmarks': 0,
        'addedKhatmahPlans': 0,
        'updatedKhatmahPlans': 0,
        'mergedHabitDays': 0,
        'addedCustomDhikrs': 0,
        'updatedCustomDhikrs': 0,
        'addedHifzEntries': 0,
        'updatedHifzEntries': 0,
        'addedResearchNotes': 0,
      };
    }
    final result = await _method.invokeMapMethod<String, dynamic>(
      'restoreLocalDataBackupSnapshot',
      <String, dynamic>{
        'snapshot': snapshot,
        'quranBookmarks': quranBookmarks,
      },
    );
    return result ?? <String, dynamic>{
      'addedLocalBookmarks': 0,
      'addedKhatmahPlans': 0,
      'updatedKhatmahPlans': 0,
      'mergedHabitDays': 0,
      'addedCustomDhikrs': 0,
      'updatedCustomDhikrs': 0,
      'addedHifzEntries': 0,
      'updatedHifzEntries': 0,
      'addedResearchNotes': 0,
    };
  }

  static Future<bool> exportBackupJson(String json) async {
    if (!_isAndroid) {
      throw UnsupportedError('Backup export currently requires Android document storage.');
    }
    return await _method.invokeMethod<bool>('exportBackup', {'json': json}) ?? false;
  }

  static Future<String?> importBackupJson() async {
    if (!_isAndroid) {
      throw UnsupportedError('Backup import currently requires Android document storage.');
    }
    return _method.invokeMethod<String>('importBackup');
  }

  /// فتح صفحة المصدر الرسمي لنص المصحف العثماني المضمّن.
  static Future<bool> openTanzilSource() async {
    if (!_isAndroid) return false;
    final opened = await _method.invokeMethod<bool>('openTanzilSource');
    return opened ?? false;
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

  /// Share a locally rendered PNG through Android's chooser and FileProvider.
  static Future<bool> shareImageBytes({
    required String title,
    required Uint8List pngBytes,
  }) async {
    if (!_isAndroid) {
      throw UnsupportedError('Image sharing requires the native Android host.');
    }
    return await _method.invokeMethod<bool>('shareImageBytes', {
          'title': title,
          'pngBytes': pngBytes,
        }) ??
        false;
  }

  /// بث اتجاه البوصلة الفوري بالدرجات من مستشعرات أندرويد الأصلية
  static Stream<double> observeQiblaAzimuth({
    double? latitude,
    double? longitude,
    double altitude = 0,
  }) {
    if (!_isAndroid) return const Stream.empty();
    return _qiblaEvents
        .receiveBroadcastStream({
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
          'altitude': altitude,
        })
        .map((event) => (event as num).toDouble());
  }

  /// Toggle the lightweight synthesized ambient sound engine.
  static Future<void> toggleAmbientSound() async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('toggleAmbientSound');
  }

  /// Select one of the three built-in, asset-free soundscapes.
  static Future<void> setAmbientSoundscape(String soundscape) async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('setAmbientSoundscape', {'soundscape': soundscape});
  }

  /// Trigger a device-native haptic pattern for a tasbih count or milestone.
  /// Supported kinds: SINGLE_TICK, MILESTONE_33, TARGET_COMPLETED.
  static Future<bool> triggerTasbihHapticPulse(String kind) async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>('triggerTasbihHapticPulse', {
          'kind': kind,
        }) ??
        false;
  }

  /// Play a subtle confirmation pulse during a dhikr interaction when sound is enabled.
  static Future<void> playSoftDhikrPulse() async {
    if (!_isAndroid) return;
    await _method.invokeMethod<void>('playSoftDhikrPulse');
  }

  /// Stream current ambient sound state from Android.
  static Stream<Map<String, dynamic>> observeAmbientSoundState() {
    if (!_isAndroid) return const Stream.empty();
    return _ambientSoundEvents
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
  }

  /// بث حالة مشغل القرآن بالخلفية لحظياً للواجهة
  static Stream<Map<String, dynamic>> observeAudioState() {
    if (!_isAndroid) return const Stream.empty();
    return _audioEvents
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
  }
  static Future<void> refreshHomeWidgets() async {
    if (!_isAndroid) return;
    try {
      await _method.invokeMethod<bool>('refreshHomeWidgets');
    } on PlatformException {
      // A launcher may not support pinned widgets.
    } on MissingPluginException {
      // Safe in previews and non-hosted tests.
    }
  }

  static Future<bool> pinHomeWidget(String kind) async {
    if (!_isAndroid || !const {'quran', 'adhkar'}.contains(kind)) return false;
    try {
      return await _method.invokeMethod<bool>('pinHomeWidget', {'kind': kind}) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<String> getAppIconStyle() async {
    if (!_isAndroid) return 'classic';
    return await _method.invokeMethod<String>('getAppIconStyle') ?? 'classic';
  }

  static Future<bool> setAppIconStyle(String styleId) async {
    if (!_isAndroid || !const {'classic', 'night', 'star'}.contains(styleId)) return false;
    return await _method.invokeMethod<bool>('setAppIconStyle', {'styleId': styleId}) ?? false;
  }

  static Future<Map<String, dynamic>> getFloatingAdhkarStatus() async {
    if (!_isAndroid) return const {'permissionGranted': false, 'usageAccessGranted': false, 'running': false};
    final value = await _method.invokeMapMethod<String, dynamic>('getFloatingAdhkarStatus');
    return value ?? const {'permissionGranted': false, 'usageAccessGranted': false, 'running': false};
  }

  static Future<List<Map<String, dynamic>>> getFloatingAdhkarStyles() async {
    if (!_isAndroid) return const <Map<String, dynamic>>[];
    final rows = await _method.invokeListMethod<dynamic>('getFloatingAdhkarStyles') ?? const [];
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  static Future<Map<String, dynamic>> getFloatingAdhkarSettings() async {
    if (!_isAndroid) {
      return <String, dynamic>{
        'selectedStyleId': 1,
        'opacity': 0.92,
        'fontSizeSp': 15.0,
        'autoDismissSeconds': 6,
        'repeatIntervalSeconds': 30,
        'repeatIntervalMinutes': 15,
        'hapticEnabled': true,
        'animationPreset': 'slide',
        'passThroughEnabled': false,
        'autoSpeak': false,
        'quietHoursEnabled': false,
        'quietHoursStartMinute': 1380,
        'quietHoursEndMinute': 360,
        'pauseGames': false,
        'pauseVideo': false,
        'pauseCamera': false,
      };
    }
    return await _method.invokeMapMethod<String, dynamic>('getFloatingAdhkarSettings') ??
        <String, dynamic>{'selectedStyleId': 1, 'opacity': 0.92, 'fontSizeSp': 15.0, 'autoDismissSeconds': 6, 'repeatIntervalSeconds': 30, 'repeatIntervalMinutes': 15, 'hapticEnabled': true, 'animationPreset': 'slide', 'passThroughEnabled': false, 'autoSpeak': false, 'quietHoursEnabled': false, 'quietHoursStartMinute': 1380, 'quietHoursEndMinute': 360, 'pauseGames': false, 'pauseVideo': false, 'pauseCamera': false};
  }

  static Future<Map<String, dynamic>> updateFloatingAdhkarSettings({
    int? selectedStyleId,
    double? opacity,
    double? fontSizeSp,
    int? autoDismissSeconds,
    int? repeatIntervalSeconds,
    int? repeatIntervalMinutes,
    bool? hapticEnabled,
    String? animationPreset,
    bool? passThroughEnabled,
    bool? autoSpeak,
    bool? quietHoursEnabled,
    int? quietHoursStartMinute,
    int? quietHoursEndMinute,
    bool? pauseGames,
    bool? pauseVideo,
    bool? pauseCamera,
  }) async {
    if (!_isAndroid) throw UnsupportedError('Floating adhkar settings require Android.');
    final result = await _method.invokeMapMethod<String, dynamic>('updateFloatingAdhkarSettings', {
      if (selectedStyleId != null) 'selectedStyleId': selectedStyleId,
      if (opacity != null) 'opacity': opacity,
      if (fontSizeSp != null) 'fontSizeSp': fontSizeSp,
      if (autoDismissSeconds != null) 'autoDismissSeconds': autoDismissSeconds,
      if (repeatIntervalSeconds != null) 'repeatIntervalSeconds': repeatIntervalSeconds,
      if (repeatIntervalMinutes != null) 'repeatIntervalMinutes': repeatIntervalMinutes,
      if (hapticEnabled != null) 'hapticEnabled': hapticEnabled,
      if (animationPreset != null) 'animationPreset': animationPreset,
      if (passThroughEnabled != null) 'passThroughEnabled': passThroughEnabled,
      if (autoSpeak != null) 'autoSpeak': autoSpeak,
      if (quietHoursEnabled != null) 'quietHoursEnabled': quietHoursEnabled,
      if (quietHoursStartMinute != null) 'quietHoursStartMinute': quietHoursStartMinute,
      if (quietHoursEndMinute != null) 'quietHoursEndMinute': quietHoursEndMinute,
      if (pauseGames != null) 'pauseGames': pauseGames,
      if (pauseVideo != null) 'pauseVideo': pauseVideo,
      if (pauseCamera != null) 'pauseCamera': pauseCamera,
    });
    if (result == null) {
      throw PlatformException(code: 'EMPTY_OVERLAY_SETTINGS', message: 'Native overlay settings returned no data.');
    }
    return result;
  }

  static Future<Map<String, dynamic>> getFloatingAdhkarStats() async {
    if (!_isAndroid) {
      return const {'dailyCount': 0, 'lifetimeTotal': 0, 'streakDays': 0, 'dailyGoal': 100};
    }
    return await _method.invokeMapMethod<String, dynamic>('getFloatingAdhkarStats') ??
        const {'dailyCount': 0, 'lifetimeTotal': 0, 'streakDays': 0, 'dailyGoal': 100};
  }

  static Future<Map<String, dynamic>> incrementFloatingAdhkarCount() async {
    if (!_isAndroid) throw UnsupportedError('Floating adhkar counting requires Android.');
    final value = await _method.invokeMapMethod<String, dynamic>('incrementFloatingAdhkarCount');
    if (value == null) {
      throw PlatformException(code: 'EMPTY_FLOATING_ADHKAR_COUNT', message: 'The counter returned no data.');
    }
    await refreshTasbihWidget();
    return value;
  }

  static Future<bool> openFloatingAdhkarUsageSettings() async {
    if (!_isAndroid) throw UnsupportedError('Usage access settings require Android.');
    final opened = await _method.invokeMethod<bool>('openUsageAccessSettings');
    return opened ?? false;
  }

  static Future<Map<String, dynamic>> showFloatingAdhkarNow() async {
    if (!_isAndroid) return const {'status': 'unsupported', 'running': false};
    final value = await _method.invokeMapMethod<String, dynamic>('showFloatingAdhkarNow');
    return value ?? const {'status': 'failed', 'running': false};
  }

  static Future<Map<String, dynamic>> startFloatingAdhkarOverlay() async {
    if (!_isAndroid) return const {'status': 'unsupported', 'running': false};
    final value = await _method.invokeMapMethod<String, dynamic>('startFloatingAdhkarOverlay');
    return value ?? const {'status': 'failed', 'running': false};
  }

  static Future<bool> stopFloatingAdhkarOverlay() async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>('stopFloatingAdhkarOverlay') ?? false;
  }

  /// Read whether Khushu focus mode is supported, authorized, and currently enabled.
  static Future<Map<String, dynamic>> getKhushuDndStatus() async {
    if (!_isAndroid) return <String, dynamic>{'supported': false, 'permissionGranted': false, 'enabled': false};
    return await _method.invokeMapMethod<String, dynamic>('getKhushuDndStatus') ??
        <String, dynamic>{'supported': false, 'permissionGranted': false, 'enabled': false};
  }

  /// Open Android's special-access page; the user must grant access manually.
  static Future<bool> openKhushuDndSettings() async {
    if (!_isAndroid) return false;
    return await _method.invokeMethod<bool>('openKhushuDndSettings') ?? false;
  }

  /// Enable Priority interruption filtering or restore the previous filter.
  static Future<Map<String, dynamic>> setKhushuDndEnabled(bool enabled) async {
    if (!_isAndroid) return <String, dynamic>{'status': 'unsupported', 'enabled': false};
    return await _method.invokeMapMethod<String, dynamic>('setKhushuDndEnabled', {'enabled': enabled}) ??
        <String, dynamic>{'status': 'failed', 'enabled': false};
  }

  static Future<Map<String, dynamic>> getAnasqorPlusOverview() async {
    if (!_isAndroid) {
      throw UnsupportedError('ANASQOR Plus membership currently requires the Android account bridge.');
    }
    final value = await _method.invokeMapMethod<String, dynamic>('getAnasqorPlusOverview');
    if (value == null) {
      throw PlatformException(code: 'EMPTY_PLUS_RESPONSE', message: 'The membership service returned no data.');
    }
    return value;
  }

  // ---- Sakeenah Plus (payments are decided by the server; the app never unlocks Plus by itself) ----

  static Future<Map<String, dynamic>> plusOverview() async {
    if (!_isAndroid) {
      throw UnsupportedError('Sakeenah Plus requires the Android account bridge.');
    }
    final value = await _method.invokeMapMethod<String, dynamic>('plusOverview');
    if (value == null) {
      throw PlatformException(code: 'EMPTY_PLUS_RESPONSE', message: 'The membership service returned no data.');
    }
    return value;
  }

  /// Starts a Google Play purchase. Resolves with `status`: success | pending | cancelled.
  static Future<Map<String, dynamic>> plusPurchasePlay(String planCode) async =>
      await _method.invokeMapMethod<String, dynamic>('plusPurchasePlay', {'planCode': planCode}) ??
      <String, dynamic>{'status': 'failed'};

  static Future<Map<String, dynamic>> plusRestorePlay() async =>
      await _method.invokeMapMethod<String, dynamic>('plusRestorePlay') ?? <String, dynamic>{'status': 'failed'};

  /// Creates a hosted checkout session and opens it in the browser.
  static Future<Map<String, dynamic>> plusStartCheckout(String planCode, {String? currency}) async =>
      await _method.invokeMapMethod<String, dynamic>(
          'plusStartCheckout', {'planCode': planCode, if (currency != null) 'currency': currency}) ??
      <String, dynamic>{'status': 'failed'};

  static Future<Map<String, dynamic>> plusRedeemCode(String code) async =>
      await _method.invokeMapMethod<String, dynamic>('plusRedeemCode', {'code': code}) ??
      <String, dynamic>{'status': 'failed'};

  static Future<Map<String, dynamic>> plusManualRequest({
    required String optionId,
    required String planCode,
    required String reference,
    String note = '',
  }) async =>
      await _method.invokeMapMethod<String, dynamic>('plusManualRequest', {
        'optionId': optionId,
        'planCode': planCode,
        'reference': reference,
        'note': note,
      }) ??
      <String, dynamic>{'status': 'failed'};

  /// `play` when installed from Google Play, otherwise `external`. Defaults to external off-device.
  static Future<String> plusInstallSource() async {
    if (!_isAndroid) return 'external';
    try {
      final value = await _method.invokeMapMethod<String, dynamic>('plusInstallSource');
      return value?['installSource']?.toString() ?? 'external';
    } on MissingPluginException {
      return 'external';
    }
  }

  /// Refresh the Android home-screen tasbih widget after the shared local count changes.
  static Future<void> refreshTasbihWidget() async {
    if (!_isAndroid) return;
    try {
      await _method.invokeMethod<bool>('refreshTasbihWidget');
    } on PlatformException {
      // The in-app counter remains available if a launcher does not support widgets.
    } on MissingPluginException {
      // Keep this bridge safe for non-hosted Flutter previews and tests.
    }
  }
}
