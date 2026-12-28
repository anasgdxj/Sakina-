import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/bridge/android_native_bridge.dart';

import 'local_journal_repository.dart';

class BackupRestoreSummary {
  final int addedBookmarks;
  final int addedCompletedJuz;
  final int addedJournalEntries;
  final int mergedFavoriteNames;
  final bool restoredPrayerSettings;
  final bool keptExistingPrayerSettings;
  final bool restoredQuietHours;
  final bool restoredActiveKhatmahPlan;
  final String? restoredLocale;
  final String? restoredThemeMode;
  final int restoredCuratedDhikrCounters;
  final int addedLocalBookmarks;
  final int addedKhatmahPlans;
  final int updatedKhatmahPlans;
  final int mergedHabitDays;
  final int addedCustomDhikrs;
  final int updatedCustomDhikrs;
  final int addedHifzEntries;
  final int updatedHifzEntries;
  final int addedResearchNotes;

  const BackupRestoreSummary({
    required this.addedBookmarks,
    required this.addedCompletedJuz,
    required this.addedJournalEntries,
    required this.mergedFavoriteNames,
    required this.restoredPrayerSettings,
    required this.keptExistingPrayerSettings,
    required this.restoredQuietHours,
    required this.restoredActiveKhatmahPlan,
    this.restoredLocale,
    this.restoredThemeMode,
    required this.restoredCuratedDhikrCounters,
    required this.addedLocalBookmarks,
    required this.addedKhatmahPlans,
    required this.updatedKhatmahPlans,
    required this.mergedHabitDays,
    required this.addedCustomDhikrs,
    required this.updatedCustomDhikrs,
    required this.addedHifzEntries,
    required this.updatedHifzEntries,
    required this.addedResearchNotes,
  });
}

/// Local, user-controlled backup. The JSON keeps Noor Al-Abad's legacy field
/// names so backups from the original app can also be restored.
class SakeenahBackupRepository {
  static const int schemaVersion = 8;
  static const int maxBackupBytes = 5 * 1024 * 1024;
  static const String activeKhatmahPlanStorageKey = 'sakeenah_khatmah_plan_v1';
  static const String _curatedDhikrCounterPrefix = 'sakeenah_v4_dhikr_count_';
  static const int _maximumCuratedDhikrCount = 1000000;
  static const String legacyAppId = 'NoorAlAbad';
  // Verified from the bundled Tanzil metadata (114 surahs).
  static const List<int> _surahAyahCounts = [7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6];

  static const Set<String> _validReciters = {
    'ar.alafasy',
    'ar.abdulbasitmurattal',
    'ar.husary',
    'ar.minshawi',
  };
  static const Set<int> _validKhatmahDays = {7, 15, 30, 60};
  static const Set<String> _validLocales = {'ar', 'en', 'tr'};
  static const Set<String> _validThemeModes = {
    'system',
    'clay_light',
    'obsidian_night',
  };
  static const Set<String> _validPrayerMethods = {
    'UMM_AL_QURA',
    'MWL',
    'ISNA',
    'EGYPT',
    'DIYANET',
    'KARACHI',
  };
  static const Set<String> _validJournalMoods = {
    'gratitude',
    'reflection',
    'dua',
    'goal',
  };

  final Future<SharedPreferences> Function() _preferences;
  final LocalJournalRepository _journal;

  SakeenahBackupRepository({
    Future<SharedPreferences> Function()? preferences,
    LocalJournalRepository? journal,
  })  : _preferences = preferences ?? SharedPreferences.getInstance,
        _journal = journal ?? LocalJournalRepository(preferences: preferences);

  Future<String> exportBackupJson({DateTime? exportedAt}) async {
    final prefs = await _preferences();
    final journalEntries = await _journal.loadEntries();
    final allKeys = prefs.getKeys();
    final storedKhatmahPlan = prefs.getString(activeKhatmahPlanStorageKey);
    final activeKhatmahPlan = storedKhatmahPlan == null || storedKhatmahPlan.isEmpty
        ? null
        : _parseKhatmahPlan(jsonDecode(storedKhatmahPlan));
    final nativeProgress = await AndroidNativeBridge.getPersonalProgressSnapshot();
    final nativeHasReadingPosition = nativeProgress['hasReadingPosition'] == true;
    final preferencesHaveReadingPosition =
        prefs.containsKey('last_surah') && prefs.containsKey('last_ayah');
    final hasReadingPosition =
        nativeHasReadingPosition || preferencesHaveReadingPosition;
    final lastSurah = (nativeHasReadingPosition
            ? _readInt(nativeProgress['lastReadSurah'], fallback: 1)
            : _readInt(prefs.get('last_surah'), fallback: 1))
        .clamp(1, 114)
        .toInt();
    final lastAyah = _validatedLastAyah(
      surahNumber: lastSurah,
      ayahNumber: nativeHasReadingPosition
          ? _readInt(nativeProgress['lastReadAyah'], fallback: 1)
          : _readInt(prefs.get('last_ayah'), fallback: 1),
    );
    final nativeTasbih = _readInt(
      nativeProgress['tasbihTotalCount'],
      fallback: 0,
    ).clamp(0, 1000000000).toInt();
    final preferencesTasbih = _readInt(
      prefs.get('tasbih_count'),
      fallback: 0,
    ).clamp(0, 1000000000).toInt();
    final hasTasbihTotal =
        nativeProgress['hasTasbihTotal'] == true ||
        prefs.containsKey('tasbih_count');
    final tasbihTotal = nativeTasbih > preferencesTasbih
        ? nativeTasbih
        : preferencesTasbih;
    final hasDailyQuranGoal = nativeProgress['hasDailyQuranGoal'] == true;
    final dailyQuranGoalPages = _readInt(
      nativeProgress['dailyQuranGoalPages'],
      fallback: 4,
    ).clamp(1, 604).toInt();
    final personalProgressSnapshot = <String, Object?>{
      'schemaVersion': 1,
      'hasReadingPosition': hasReadingPosition,
      'lastReadSurah': lastSurah,
      'lastReadAyah': lastAyah,
      'hasTasbihTotal': hasTasbihTotal,
      'tasbihTotalCount': tasbihTotal,
      'hasDailyQuranGoal': hasDailyQuranGoal,
      'dailyQuranGoalPages': dailyQuranGoalPages,
    };

    final curatedDhikrCounts = <String, int>{};
    final curatedDhikrKeys = allKeys
        .where((key) => key.startsWith(_curatedDhikrCounterPrefix))
        .toList()
      ..sort();
    for (final key in curatedDhikrKeys) {
      final id = key.substring(_curatedDhikrCounterPrefix.length);
      final value = prefs.get(key);
      if (!_isSafeDhikrId(id) || value is! int ||
          value < 0 || value > _maximumCuratedDhikrCount) {
        continue;
      }
      curatedDhikrCounts[id] = value;
    }

    final bookmarks = _validBookmarkKeys(
      prefs.getStringList('quran_bookmarks_v1') ?? const <String>[],
    );
    final favoriteAsma = _validIntSet(
      prefs.get('islamic_library_favorite_asma'),
      1,
      99,
    );
    final completedJuz = _validIntSet(
      prefs.get('islamic_library_completed_juz'),
      1,
      30,
    );
    final targetDays = _readInt(
      prefs.get('islamic_library_khatmah_target_days'),
      fallback: 30,
    );
    final reciter = prefs.getString('quran_reciter_id') ?? 'ar.alafasy';
    final nativePrayerSettings =
        await AndroidNativeBridge.getPrayerPreferences();
    final selectedCityInFlutter =
        prefs.containsKey('prayer_latitude') &&
        prefs.containsKey('prayer_longitude');
    final prayerSource = nativePrayerSettings['hasExplicitLocation'] == true
        ? nativePrayerSettings
        : <String, Object?>{
            'hasExplicitLocation': selectedCityInFlutter,
            'cityName': prefs.getString('prayer_city_name') ?? 'Makkah',
            'latitude': prefs.get('prayer_latitude'),
            'longitude': prefs.get('prayer_longitude'),
            'methodId': prefs.getString('prayer_method') ?? 'UMM_AL_QURA',
            'timeZoneId': prefs.getString('prayer_timezone_id') ?? 'UTC',
            'usesDeviceTimeZone':
                prefs.getBool('prayer_uses_device_timezone') ?? false,
          };
    final prayerSettings = _parsePrayerSettings(prayerSource);
    final quietHoursSettings = _parseQuietHoursSettings(
      await AndroidNativeBridge.getQuietHoursSettings(),
    );
    final appearanceSettings = _parseAppearanceSettings({
      'locale': prefs.getString('app_locale') ?? 'ar',
      'themeMode': prefs.getString('app_theme_mode') ?? 'system',
    });
    final localDataSnapshot =
        await AndroidNativeBridge.exportLocalDataBackupSnapshot();

    final dailyWird = <String, List<String>>{};
    final dailyKeys = allKeys
        .where((key) => key.startsWith('daily_wird_completed_'))
        .toList()
      ..sort();
    for (final key in dailyKeys) {
      final date = key.substring('daily_wird_completed_'.length);
      if (!_isValidDateKey(date)) continue;
      final values = prefs.getStringList(key) ?? const <String>[];
      final cleaned = values.where(_isSafeWirdId).toSet().toList()..sort();
      if (cleaned.isNotEmpty) dailyWird[date] = cleaned;
    }

    final legacyJournal = journalEntries.map((entry) {
      return <String, Object?>{
        'id': entry.id,
        'title': entry.title,
        'body': entry.body,
        'moodKey': _legacyMood(entry.moodKey),
        'sakeenahMoodKey': entry.moodKey,
        'hijriDate': entry.hijriDate,
        'createdAtMillis': entry.createdAtMillis,
      };
    }).toList(growable: false);

    final payload = <String, Object?>{
      'app': legacyAppId,
      'productId': 'Sakeenah',
      'schemaVersion': schemaVersion,
      'exportedAtMillis': (exportedAt ?? DateTime.now()).toUtc().millisecondsSinceEpoch,
      'lastReadSurahId': lastSurah,
      'lastReadAyahNumber': lastAyah,
      'quranFontSizeSp': 26.0,
      'quranContinuousMushafMode': false,
      'quranSepiaMode': false,
      'bookmarkedAyahKeys': bookmarks.toList()..sort(),
      'favoriteSurahIds': <int>[],
      'favoriteAsmaIds': favoriteAsma.toList()..sort(),
      'selectedDhikrId': 'subhanallah',
      'dhikrLifetimeCount': tasbihTotal,
      'khatmahTargetDays': _validKhatmahDays.contains(targetDays) ? targetDays : 30,
      'completedKhatmahJuz': completedJuz.toList()..sort(),
      'journalEntries': legacyJournal,
      'quranReciterId': _validReciters.contains(reciter) ? reciter : 'ar.alafasy',
      'dailyWirdCompleted': dailyWird,
      'sakeenahPrayerSettings': prayerSettings,
      'sakeenahQuietHours': quietHoursSettings,
      'sakeenahAppearance': appearanceSettings,
      'sakeenahCuratedDhikrCounts': curatedDhikrCounts,
      'sakeenahPersonalProgress': personalProgressSnapshot,
      'sakeenahKhatmahPlan': activeKhatmahPlan,
      'sakeenahLocalData': localDataSnapshot,
    };

    final json = const JsonEncoder.withIndent('  ').convert(payload);
    if (utf8.encode(json).length > maxBackupBytes) {
      throw const FormatException('حجم النسخة الاحتياطية أكبر من الحد المسموح.');
    }
    return json;
  }

  Future<BackupRestoreSummary> restoreBackupJson(String rawJson) async {
    final bytes = utf8.encode(rawJson);
    if (bytes.isEmpty || bytes.length > maxBackupBytes) {
      throw const FormatException('ملف النسخة الاحتياطية فارغ أو حجمه غير مسموح.');
    }

    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('بنية ملف النسخة الاحتياطية غير صحيحة.');
    }

    final appId = decoded['app'];
    if (appId != legacyAppId && appId != 'Sakeenah') {
      throw const FormatException('هذا الملف ليس نسخة احتياطية معروفة من نور الأبد أو سكينة.');
    }

    final version = _readInt(decoded['schemaVersion'], fallback: 1);
    if (version < 1 || version > schemaVersion) {
      throw const FormatException('إصدار ملف النسخة الاحتياطية غير مدعوم.');
    }

    // Validate and normalize the complete payload before changing local data.
    final incomingBookmarks = _validBookmarkKeys(
      _stringList(decoded['bookmarkedAyahKeys']),
    );
    final incomingFavorites = _validIntSet(decoded['favoriteAsmaIds'], 1, 99);
    final incomingJuz = _validIntSet(decoded['completedKhatmahJuz'], 1, 30);

    final targetDays = _readInt(decoded['khatmahTargetDays'], fallback: 30);
    final incomingTasbih = _readInt(
      decoded['dhikrLifetimeCount'] ?? decoded['tasbihCount'],
      fallback: 0,
    ).clamp(0, 1000000000).toInt();

    final lastSurah = _readInt(
      decoded['lastReadSurahId'] ?? decoded['lastSurah'],
      fallback: 1,
    );
    final lastAyah = _readInt(
      decoded['lastReadAyahNumber'] ?? decoded['lastAyah'],
      fallback: 1,
    );
    final hasLastRead = decoded.containsKey('lastReadSurahId') ||
        decoded.containsKey('lastSurah');
    final validLastRead = hasLastRead &&
        lastSurah >= 1 &&
        lastSurah <= 114 &&
        lastAyah >= 1 &&
        lastAyah == _validatedLastAyah(
          surahNumber: lastSurah.clamp(1, 114).toInt(),
          ayahNumber: lastAyah,
        );
    final incomingKhatmahPlan = _parseKhatmahPlan(decoded['sakeenahKhatmahPlan']);
    final incomingPersonalProgress = _parsePersonalProgress(
      decoded['sakeenahPersonalProgress'],
      hasLegacyReadingPosition: validLastRead,
      legacySurah: validLastRead ? lastSurah : 1,
      legacyAyah: validLastRead ? lastAyah : 1,
      hasLegacyTasbih: decoded.containsKey('dhikrLifetimeCount') ||
          decoded.containsKey('tasbihCount'),
      legacyTasbih: incomingTasbih,
    );

    final rawReciter = decoded['quranReciterId'];
    final incomingReciter =
        rawReciter is String && _validReciters.contains(rawReciter) ? rawReciter : null;

    final incomingDailyWird = _parseDailyWird(decoded['dailyWirdCompleted']);
    final incomingJournal = _parseJournalEntries(decoded['journalEntries']);
    final incomingPrayerSettings =
        _parsePrayerSettings(decoded['sakeenahPrayerSettings']);
    final incomingQuietHours =
        _parseQuietHoursSettings(decoded['sakeenahQuietHours']);
    if (version >= 7 && decoded['sakeenahAppearance'] == null) {
      throw const FormatException('إعدادات اللغة والمظهر غير موجودة في النسخة الاحتياطية.');
    }
    final incomingAppearance =
        _parseAppearanceSettings(decoded['sakeenahAppearance']);
    if (version >= 8 && decoded['sakeenahCuratedDhikrCounts'] == null) {
      throw const FormatException('عدادات الأذكار غير موجودة في النسخة الاحتياطية.');
    }
    final incomingCuratedDhikrCounts =
        _parseCuratedDhikrCounts(decoded['sakeenahCuratedDhikrCounts']);

    final incomingLocalData =
        _parseLocalDataSnapshot(decoded['sakeenahLocalData']);

    final prefs = await _preferences();
    final currentKhatmahPlanRaw = prefs.getString(activeKhatmahPlanStorageKey);
    var hasCurrentActiveKhatmahPlan = false;
    if (currentKhatmahPlanRaw != null && currentKhatmahPlanRaw.isNotEmpty) {
      try {
        hasCurrentActiveKhatmahPlan =
            _parseKhatmahPlan(jsonDecode(currentKhatmahPlanRaw)) != null;
      } catch (_) {
        hasCurrentActiveKhatmahPlan = false;
      }
    }
    final currentTasbihForMerge = _readInt(
      prefs.get('tasbih_count'),
      fallback: 0,
    ).clamp(0, 1000000000).toInt();
    final preferencesHaveReadingPosition =
        prefs.containsKey('last_surah') && prefs.containsKey('last_ayah');
    final progressToMerge =
        Map<String, dynamic>.from(incomingPersonalProgress);
    if (preferencesHaveReadingPosition) {
      progressToMerge['hasReadingPosition'] = false;
    }
    final progressTasbih = _readInt(
      progressToMerge['tasbihTotalCount'],
      fallback: 0,
    ).clamp(0, 1000000000).toInt();
    progressToMerge['tasbihTotalCount'] = progressTasbih > currentTasbihForMerge
        ? progressTasbih
        : currentTasbihForMerge;
    progressToMerge['hasTasbihTotal'] =
        progressToMerge['hasTasbihTotal'] == true ||
        prefs.containsKey('tasbih_count');

    final localDataMerge =
        await AndroidNativeBridge.restoreLocalDataBackupSnapshot(
      snapshot: incomingLocalData,
      quranBookmarks: incomingBookmarks.toList()..sort(),
    );
    final mergedPersonalProgress =
        await AndroidNativeBridge.mergePersonalProgressSnapshot(
      snapshot: progressToMerge,
    );

    final currentBookmarks = _validBookmarkKeys(
      prefs.getStringList('quran_bookmarks_v1') ?? const <String>[],
    );
    final currentFavorites = _validIntSet(
      prefs.get('islamic_library_favorite_asma'),
      1,
      99,
    );
    final currentJuz = _validIntSet(
      prefs.get('islamic_library_completed_juz'),
      1,
      30,
    );
    final currentJournal = await _journal.loadEntries();


    var restoredPrayerSettings = false;
    var keptExistingPrayerSettings = false;
    if (incomingPrayerSettings != null) {
      final currentPrayerSettings =
          await AndroidNativeBridge.getPrayerPreferences();
      final hasCurrentFlutterCity =
          prefs.containsKey('prayer_latitude') &&
          prefs.containsKey('prayer_longitude');
      final hasCurrentNativeCity =
          currentPrayerSettings['hasExplicitLocation'] == true;
      if (!hasCurrentFlutterCity && !hasCurrentNativeCity) {
        final saved = await AndroidNativeBridge.savePrayerPreferences(
          cityName: incomingPrayerSettings['cityName']! as String,
          latitude: incomingPrayerSettings['latitude']! as double,
          longitude: incomingPrayerSettings['longitude']! as double,
          methodId: incomingPrayerSettings['methodId']! as String,
          timeZoneId: incomingPrayerSettings['timeZoneId']! as String,
          usesDeviceTimeZone:
              incomingPrayerSettings['usesDeviceTimeZone']! as bool,
        );
        if (!saved) {
          throw const FormatException(
            'تعذّر استعادة إعدادات المدينة إلى مساحة أندرويد.',
          );
        }
        await prefs.setString('prayer_city_name',
            incomingPrayerSettings['cityName']! as String);
        await prefs.setDouble('prayer_latitude',
            incomingPrayerSettings['latitude']! as double);
        await prefs.setDouble('prayer_longitude',
            incomingPrayerSettings['longitude']! as double);
        await prefs.setString('prayer_method',
            incomingPrayerSettings['methodId']! as String);
        await prefs.setString('prayer_timezone_id',
            incomingPrayerSettings['timeZoneId']! as String);
        await prefs.setBool('prayer_uses_device_timezone',
            incomingPrayerSettings['usesDeviceTimeZone']! as bool);
        restoredPrayerSettings = true;
      } else {
        keptExistingPrayerSettings = true;
      }
    }

    var restoredQuietHours = false;
    if (incomingQuietHours != null) {
      await AndroidNativeBridge.saveQuietHoursSettings(
        enabled: incomingQuietHours['enabled']! as bool,
        startMinute: incomingQuietHours['startMinute']! as int,
        endMinute: incomingQuietHours['endMinute']! as int,
        allowPrayerReminders:
            incomingQuietHours['allowPrayerReminders']! as bool,
      );
      restoredQuietHours = true;
    }

    String? restoredLocale;
    String? restoredThemeMode;
    var restoredCuratedDhikrCounters = 0;
    if (incomingAppearance != null) {
      if (!prefs.containsKey('app_locale')) {
        restoredLocale = incomingAppearance['locale']! as String;
        await prefs.setString('app_locale', restoredLocale);
      }
      if (!prefs.containsKey('app_theme_mode')) {
        restoredThemeMode = incomingAppearance['themeMode']! as String;
        await prefs.setString('app_theme_mode', restoredThemeMode);
      }
    }

    for (final entry in incomingCuratedDhikrCounts.entries) {
      final key = '$_curatedDhikrCounterPrefix${entry.key}';
      final current = _readInt(prefs.get(key), fallback: 0)
          .clamp(0, _maximumCuratedDhikrCount)
          .toInt();
      if (entry.value > current) {
        await prefs.setInt(key, entry.value);
        restoredCuratedDhikrCounters++;
      }
    }

    final mergedBookmarks = {...currentBookmarks, ...incomingBookmarks};
    final mergedFavorites = {...currentFavorites, ...incomingFavorites};
    final mergedJuz = {...currentJuz, ...incomingJuz};

    final journalByIdentity = <String, JournalEntry>{};
    for (final entry in currentJournal) {
      journalByIdentity[_journalIdentity(entry)] = entry;
    }
    final beforeJournalCount = journalByIdentity.length;
    for (final entry in incomingJournal) {
      journalByIdentity.putIfAbsent(_journalIdentity(entry), () => entry);
    }
    final mergedJournal = journalByIdentity.values.toList()
      ..sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));

    final currentDailyWirdKeys = prefs.getKeys()
        .where((key) => key.startsWith('daily_wird_completed_'))
        .toList(growable: false);
    final dailyWirdMerge = <String, Set<String>>{};
    for (final key in currentDailyWirdKeys) {
      final date = key.substring('daily_wird_completed_'.length);
      if (!_isValidDateKey(date)) continue;
      dailyWirdMerge[date] = (prefs.getStringList(key) ?? const <String>[]).toSet();
    }
    incomingDailyWird.forEach((date, values) {
      dailyWirdMerge.putIfAbsent(date, () => <String>{}).addAll(values);
    });

    await prefs.setStringList(
      'quran_bookmarks_v1',
      (mergedBookmarks.toList()..sort()),
    );
    await prefs.setStringList(
      'islamic_library_favorite_asma',
      (mergedFavorites.toList()..sort()).map((value) => value.toString()).toList(),
    );
    await prefs.setStringList(
      'islamic_library_completed_juz',
      (mergedJuz.toList()..sort()).map((value) => value.toString()).toList(),
    );

    if (_validKhatmahDays.contains(targetDays)) {
      await prefs.setInt('islamic_library_khatmah_target_days', targetDays);
    }
    final mergedNativeTasbih = _readInt(
      mergedPersonalProgress['tasbihTotalCount'],
      fallback: incomingTasbih,
    ).clamp(0, 1000000000).toInt();
    final restoredTasbih = [
      currentTasbihForMerge,
      incomingTasbih,
      progressTasbih,
      mergedNativeTasbih,
    ].reduce((left, right) => left > right ? left : right);
    await prefs.setInt('tasbih_count', restoredTasbih);

    if (!preferencesHaveReadingPosition) {
      final mergedSurah = _readInt(
        mergedPersonalProgress['lastReadSurah'],
        fallback: incomingPersonalProgress['lastReadSurah'] as int,
      );
      final mergedAyah = _readInt(
        mergedPersonalProgress['lastReadAyah'],
        fallback: incomingPersonalProgress['lastReadAyah'] as int,
      );
      final mergedHasReadingPosition =
          mergedPersonalProgress['hasReadingPosition'] == true;
      final mergedReadingIsValid = mergedHasReadingPosition &&
          mergedSurah >= 1 &&
          mergedSurah <= 114 &&
          mergedAyah >= 1 &&
          mergedAyah == _validatedLastAyah(
            surahNumber: mergedSurah,
            ayahNumber: mergedAyah,
          );
      if (mergedReadingIsValid) {
        await prefs.setInt('last_surah', mergedSurah);
        await prefs.setInt('last_ayah', mergedAyah);
      } else if (validLastRead) {
        await prefs.setInt('last_surah', lastSurah);
        await prefs.setInt('last_ayah', lastAyah);
      }
    }
    if (incomingReciter != null) {
      await prefs.setString('quran_reciter_id', incomingReciter);
    }

    for (final entry in dailyWirdMerge.entries) {
      final key = 'daily_wird_completed_${entry.key}';
      await prefs.setStringList(key, entry.value.toList()..sort());
    }

    await prefs.setString(
      LocalJournalRepository.storageKey,
      jsonEncode(
        mergedJournal.take(500).map((entry) => entry.toJson()).toList(),
      ),
    );

    var restoredActiveKhatmahPlan = false;
    if (incomingKhatmahPlan != null && !hasCurrentActiveKhatmahPlan) {
      await prefs.setString(
        activeKhatmahPlanStorageKey,
        jsonEncode(incomingKhatmahPlan),
      );
      restoredActiveKhatmahPlan = true;
    }

    return BackupRestoreSummary(
      addedBookmarks: mergedBookmarks.length - currentBookmarks.length,
      addedCompletedJuz: mergedJuz.length - currentJuz.length,
      addedJournalEntries: journalByIdentity.length - beforeJournalCount,
      mergedFavoriteNames: mergedFavorites.length - currentFavorites.length,
      restoredPrayerSettings: restoredPrayerSettings,
      keptExistingPrayerSettings: keptExistingPrayerSettings,
      restoredQuietHours: restoredQuietHours,
      restoredActiveKhatmahPlan: restoredActiveKhatmahPlan,
      restoredLocale: restoredLocale,
      restoredThemeMode: restoredThemeMode,
      restoredCuratedDhikrCounters: restoredCuratedDhikrCounters,
      addedLocalBookmarks: _readCount(localDataMerge['addedLocalBookmarks']),
      addedKhatmahPlans: _readCount(localDataMerge['addedKhatmahPlans']),
      updatedKhatmahPlans: _readCount(localDataMerge['updatedKhatmahPlans']),
      mergedHabitDays: _readCount(localDataMerge['mergedHabitDays']),
      addedCustomDhikrs: _readCount(localDataMerge['addedCustomDhikrs']),
      updatedCustomDhikrs: _readCount(localDataMerge['updatedCustomDhikrs']),
      addedHifzEntries: _readCount(localDataMerge['addedHifzEntries']),
      updatedHifzEntries: _readCount(localDataMerge['updatedHifzEntries']),
      addedResearchNotes: _readCount(localDataMerge['addedResearchNotes']),
    );
  }


  static Map<String, Object?>? _parseKhatmahPlan(Object? raw) {
    if (raw == null) return null;
    if (raw is! Map) {
      throw const FormatException('خطة الختمة في النسخة الاحتياطية غير صالحة.');
    }

    Map<String, dynamic> plan;
    try {
      plan = Map<String, dynamic>.from(raw);
    } catch (_) {
      throw const FormatException('بنية خطة الختمة في النسخة الاحتياطية غير صالحة.');
    }

    final targetDays = _readInt(plan['targetDays'], fallback: -1);
    final currentPage = _readInt(plan['currentPage'], fallback: -1);
    final totalPages = _readInt(plan['totalPages'], fallback: 604);
    final rawStartDate = plan['startDate'];
    final startDate = rawStartDate is String && rawStartDate.length <= 64
        ? DateTime.tryParse(rawStartDate)
        : null;

    if (!_validKhatmahDays.contains(targetDays) ||
        totalPages < 1 ||
        totalPages > 604 ||
        currentPage < 0 ||
        currentPage > totalPages ||
        startDate == null ||
        startDate.year < 1900 ||
        startDate.year > 2200) {
      throw const FormatException('قيم خطة الختمة خارج النطاق أو ناقصة.');
    }

    return <String, Object?>{
      'targetDays': targetDays,
      'currentPage': currentPage,
      'startDate': startDate.toIso8601String(),
      'totalPages': totalPages,
    };
  }

  static Map<String, dynamic> _parsePersonalProgress(
    Object? raw, {
    required bool hasLegacyReadingPosition,
    required int legacySurah,
    required int legacyAyah,
    required bool hasLegacyTasbih,
    required int legacyTasbih,
  }) {
    if (raw == null) {
      return <String, dynamic>{
        'schemaVersion': 1,
        'hasReadingPosition': hasLegacyReadingPosition,
        'lastReadSurah': legacySurah,
        'lastReadAyah': legacyAyah,
        'hasTasbihTotal': hasLegacyTasbih,
        'tasbihTotalCount': legacyTasbih,
        'hasDailyQuranGoal': false,
        'dailyQuranGoalPages': 4,
      };
    }
    if (raw is! Map) {
      throw const FormatException('قسم التقدّم الشخصي في النسخة الاحتياطية غير صالح.');
    }
    final progress = Map<String, dynamic>.from(raw);
    if (_readInt(progress['schemaVersion'], fallback: 0) != 1) {
      throw const FormatException('إصدار بيانات التقدّم الشخصي غير مدعوم.');
    }
    final hasReadingPosition = progress['hasReadingPosition'];
    final hasTasbihTotal = progress['hasTasbihTotal'];
    final hasDailyQuranGoal = progress['hasDailyQuranGoal'];
    if (hasReadingPosition is! bool ||
        hasTasbihTotal is! bool ||
        hasDailyQuranGoal is! bool) {
      throw const FormatException('علامات حفظ التقدّم الشخصي غير صالحة.');
    }
    final surah = _readInt(progress['lastReadSurah'], fallback: -1);
    final ayah = _readInt(progress['lastReadAyah'], fallback: -1);
    final tasbih = _readInt(progress['tasbihTotalCount'], fallback: -1);
    final goal = _readInt(progress['dailyQuranGoalPages'], fallback: -1);
    if (surah < 1 ||
        surah > 114 ||
        ayah < 1 ||
        ayah != _validatedLastAyah(surahNumber: surah, ayahNumber: ayah) ||
        tasbih < 0 ||
        tasbih > 1000000000 ||
        goal < 1 ||
        goal > 604) {
      throw const FormatException('قيم التقدّم الشخصي خارج النطاق المسموح.');
    }
    return <String, dynamic>{
      'schemaVersion': 1,
      'hasReadingPosition': hasReadingPosition,
      'lastReadSurah': surah,
      'lastReadAyah': ayah,
      'hasTasbihTotal': hasTasbihTotal,
      'tasbihTotalCount': tasbih,
      'hasDailyQuranGoal': hasDailyQuranGoal,
      'dailyQuranGoalPages': goal,
    };
  }

  static Map<String, dynamic> _parseLocalDataSnapshot(Object? raw) {
    const empty = <String, dynamic>{
      'schemaVersion': 1,
      'bookmarks': <dynamic>[],
      'khatmahPlans': <dynamic>[],
      'habitLogs': <dynamic>[],
      'customDhikrs': <dynamic>[],
      'hifzProgress': <dynamic>[],
      'researchNotes': <dynamic>[],
    };
    if (raw == null) return empty;
    if (raw is! Map) {
      throw const FormatException('قسم البيانات المحلية في النسخة الاحتياطية غير صالح.');
    }
    final snapshot = Map<String, dynamic>.from(raw);
    if (_readInt(snapshot['schemaVersion'], fallback: 0) != 1) {
      throw const FormatException('إصدار بيانات سكينة المحلية غير مدعوم.');
    }
    const limits = <String, int>{
      'bookmarks': 3000,
      'khatmahPlans': 300,
      'habitLogs': 5000,
      'customDhikrs': 1000,
      'hifzProgress': 7000,
      'researchNotes': 500,
    };
    for (final entry in limits.entries) {
      final rows = snapshot[entry.key];
      if (rows is! List || rows.length > entry.value) {
        throw FormatException('قسم ${entry.key} في النسخة الاحتياطية غير صالح أو أكبر من الحد المسموح.');
      }
      if (rows.any((row) => row is! Map)) {
        throw FormatException('توجد سجلات غير صالحة في قسم ${entry.key}.');
      }
    }
    return snapshot;
  }

  static int _readCount(Object? value) {
    final parsed = value is num ? value.toInt() : int.tryParse('$value');
    return parsed == null || parsed < 0 ? 0 : parsed;
  }

  static Map<String, Object?>? _parsePrayerSettings(Object? raw) {
    if (raw == null) return null;
    if (raw is! Map) {
      throw const FormatException('إعدادات الصلاة داخل النسخة الاحتياطية غير صالحة.');
    }
    if (raw['hasExplicitLocation'] != true) return null;
    final cityName = raw['cityName'];
    final latitude = raw['latitude'];
    final longitude = raw['longitude'];
    final methodId = raw['methodId'];
    final timeZoneId = raw['timeZoneId'];
    final usesDeviceTimeZone = raw['usesDeviceTimeZone'];
    final lat = latitude is num ? latitude.toDouble() : double.nan;
    final lng = longitude is num ? longitude.toDouble() : double.nan;
    if (cityName is! String || cityName.trim().isEmpty ||
        cityName.trim().length > 80 || !lat.isFinite ||
        lat < -90 || lat > 90 || !lng.isFinite ||
        lng < -180 || lng > 180 || methodId is! String ||
        !_validPrayerMethods.contains(methodId) ||
        timeZoneId is! String || !_isSafeTimeZoneId(timeZoneId) ||
        usesDeviceTimeZone is! bool) {
      throw const FormatException('بيانات المدينة في النسخة الاحتياطية غير مكتملة أو غير صالحة.');
    }
    return <String, Object?>{
      'hasExplicitLocation': true,
      'cityName': cityName.trim(),
      'latitude': lat,
      'longitude': lng,
      'methodId': methodId,
      'timeZoneId': timeZoneId,
      'usesDeviceTimeZone': usesDeviceTimeZone,
    };
  }

  static Map<String, int> _parseCuratedDhikrCounts(Object? raw) {
    if (raw == null) return const <String, int>{};
    if (raw is! Map || raw.length > 300) {
      throw const FormatException('قائمة عدادات الأذكار داخل النسخة الاحتياطية غير صالحة.');
    }
    final result = <String, int>{};
    for (final entry in raw.entries) {
      final id = entry.key;
      final value = entry.value;
      if (id is! String || !_isSafeDhikrId(id) || value is! num ||
          !value.isFinite || value.toInt().toDouble() != value.toDouble() ||
          value < 0 || value > _maximumCuratedDhikrCount) {
        throw const FormatException('يوجد عدّاد ذكر خارج الحدود المسموح بها.');
      }
      result[id] = value.toInt();
    }
    return result;
  }

  static bool _isSafeDhikrId(String value) =>
      value.isNotEmpty && value.length <= 80 &&
      RegExp(r'^[a-zA-Z0-9_-]+    if (raw == null) return null;
    if (raw is! Map) {
      throw const FormatException('إعدادات اللغة والمظهر داخل النسخة الاحتياطية غير صالحة.');
    }
    final locale = raw['locale'];
    final themeMode = raw['themeMode'];
    if (locale is! String || !_validLocales.contains(locale) ||
        themeMode is! String || !_validThemeModes.contains(themeMode)) {
      throw const FormatException('قيمة اللغة أو المظهر في النسخة الاحتياطية غير مدعومة.');
    }
    return <String, Object?>{
      'locale': locale,
      'themeMode': themeMode,
    };
  }

  static Map<String, Object?>? _parseQuietHoursSettings(Object? raw) {
    if (raw == null) return null;
    if (raw is! Map) {
      throw const FormatException('إعدادات ساعات الهدوء داخل النسخة الاحتياطية غير صالحة.');
    }
    final enabled = raw['enabled'];
    final startMinute = _readInt(raw['startMinute'], fallback: -1);
    final endMinute = _readInt(raw['endMinute'], fallback: -1);
    final allowPrayerReminders = raw['allowPrayerReminders'];
    if (enabled is! bool || startMinute < 0 || startMinute > 1439 ||
        endMinute < 0 || endMinute > 1439 ||
        allowPrayerReminders is! bool) {
      throw const FormatException('قيم ساعات الهدوء في النسخة الاحتياطية غير صالحة.');
    }
    return <String, Object?>{
      'enabled': enabled,
      'startMinute': startMinute,
      'endMinute': endMinute,
      'allowPrayerReminders': allowPrayerReminders,
    };
  }

  static bool _isSafeTimeZoneId(String value) =>
      value.isNotEmpty &&
      value.length <= 80 &&
      RegExp(r'^[A-Za-z0-9_+./-]+').stringMatch(value) == value;

  static List<JournalEntry> _parseJournalEntries(Object? raw) {
    if (raw == null) return const <JournalEntry>[];
    if (raw is! List<dynamic> || raw.length > 500) {
      throw const FormatException('قائمة اليوميات داخل النسخة الاحتياطية غير صالحة.');
    }

    return List<JournalEntry>.generate(raw.length, (index) {
      final value = raw[index];
      if (value is! Map<String, dynamic>) {
        throw const FormatException('توجد تدوينة غير صالحة في النسخة الاحتياطية.');
      }
      final title = (value['title'] as String? ?? '').trim();
      final body = (value['body'] as String? ?? '').trim();
      final createdAt = _readInt(
        value['createdAtMillis'],
        fallback: DateTime.now().millisecondsSinceEpoch,
      );
      final moodKey = _normalizeMood(
        value['sakeenahMoodKey'] ?? value['moodKey'],
      );
      final rawHijriDate = value['hijriDate'];
      final normalizedHijriDate = rawHijriDate is String ? rawHijriDate.trim() : '';
      final hijriDate = normalizedHijriDate.length > 48
          ? normalizedHijriDate.substring(0, 48)
          : normalizedHijriDate;
      if (title.isEmpty || title.length > 120 || body.isEmpty || body.length > 12000) {
        throw const FormatException('توجد تدوينة تتجاوز حدود النص المسموح.');
      }
      final rawId = value['id'];
      final id = rawId is String && rawId.trim().isNotEmpty
          ? rawId.trim()
          : 'restored_${createdAt}_$index';
      return JournalEntry(
        id: id,
        title: title,
        body: body,
        moodKey: moodKey,
        hijriDate: hijriDate,
        createdAtMillis: createdAt,
      );
    }, growable: false);
  }

  static Map<String, Set<String>> _parseDailyWird(Object? raw) {
    if (raw == null) return const <String, Set<String>>{};
    if (raw is! Map<String, dynamic> || raw.length > 730) {
      throw const FormatException('بيانات الورد اليومي في النسخة الاحتياطية غير صالحة.');
    }
    final result = <String, Set<String>>{};
    raw.forEach((date, values) {
      if (!_isValidDateKey(date)) return;
      if (values is! List<dynamic>) {
        throw const FormatException('بيانات أحد أيام الورد اليومي غير صالحة.');
      }
      final ids = values.whereType<String>().where(_isSafeWirdId).toSet();
      if (ids.isNotEmpty) result[date] = ids;
    });
    return result;
  }

  static String _normalizeMood(Object? raw) {
    if (raw is! String) return 'reflection';
    final value = raw.toLowerCase();
    if (_validJournalMoods.contains(value)) return value;
    return switch (value) {
      'contemplation' => 'reflection',
      'intention' => 'goal',
      _ => 'reflection',
    };
  }

  static String _legacyMood(String mood) => switch (mood) {
        'gratitude' => 'GRATITUDE',
        'dua' => 'DUA',
        'goal' => 'INTENTION',
        _ => 'CONTEMPLATION',
      };

  static Set<String> _validBookmarkKeys(List<String> values) {
    return values.where((value) {
      final parts = value.split(':');
      if (parts.length != 2) return false;
      final surah = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      if (surah == null || ayah == null || surah < 1 || surah > 114) return false;
      final ayahCount = _surahAyahCounts[surah - 1];
      return ayah >= 1 && ayah <= ayahCount;
    }).toSet();
  }

  static Set<int> _validIntSet(Object? raw, int min, int max) {
    if (raw is! List<dynamic>) return <int>{};
    return raw
        .map((value) => _readInt(value, fallback: -1))
        .where((value) => value >= min && value <= max)
        .toSet();
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List<dynamic>) return const <String>[];
    return raw.whereType<String>().toList(growable: false);
  }

  static int _readInt(Object? value, {required int fallback}) {
    if (value is int) return value;
    if (value is num && value.isFinite) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static int _validatedLastAyah({
    required int surahNumber,
    required int ayahNumber,
  }) {
    final ayahCount = _surahAyahCounts[surahNumber - 1];
    return ayahNumber.clamp(1, ayahCount).toInt();
  }

  static bool _isValidDateKey(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    final parts = value.split('-').map(int.parse).toList(growable: false);
    final date = DateTime(parts[0], parts[1], parts[2]);
    return date.year == parts[0] && date.month == parts[1] && date.day == parts[2];
  }

  static bool _isSafeWirdId(String value) =>
      value.isNotEmpty && value.length <= 80 && RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(value);

  static String _journalIdentity(JournalEntry entry) =>
      '${entry.title}\\u0000${entry.body}\\u0000${entry.createdAtMillis}';
}
).hasMatch(value);

  static Map<String, Object?>? _parseAppearanceSettings(Object? raw) {
    if (raw == null) return null;
    if (raw is! Map) {
      throw const FormatException('إعدادات اللغة والمظهر داخل النسخة الاحتياطية غير صالحة.');
    }
    final locale = raw['locale'];
    final themeMode = raw['themeMode'];
    if (locale is! String || !_validLocales.contains(locale) ||
        themeMode is! String || !_validThemeModes.contains(themeMode)) {
      throw const FormatException('قيمة اللغة أو المظهر في النسخة الاحتياطية غير مدعومة.');
    }
    return <String, Object?>{
      'locale': locale,
      'themeMode': themeMode,
    };
  }

  static Map<String, Object?>? _parseQuietHoursSettings(Object? raw) {
    if (raw == null) return null;
    if (raw is! Map) {
      throw const FormatException('إعدادات ساعات الهدوء داخل النسخة الاحتياطية غير صالحة.');
    }
    final enabled = raw['enabled'];
    final startMinute = _readInt(raw['startMinute'], fallback: -1);
    final endMinute = _readInt(raw['endMinute'], fallback: -1);
    final allowPrayerReminders = raw['allowPrayerReminders'];
    if (enabled is! bool || startMinute < 0 || startMinute > 1439 ||
        endMinute < 0 || endMinute > 1439 ||
        allowPrayerReminders is! bool) {
      throw const FormatException('قيم ساعات الهدوء في النسخة الاحتياطية غير صالحة.');
    }
    return <String, Object?>{
      'enabled': enabled,
      'startMinute': startMinute,
      'endMinute': endMinute,
      'allowPrayerReminders': allowPrayerReminders,
    };
  }

  static bool _isSafeTimeZoneId(String value) =>
      value.isNotEmpty &&
      value.length <= 80 &&
      RegExp(r'^[A-Za-z0-9_+./-]+').stringMatch(value) == value;

  static List<JournalEntry> _parseJournalEntries(Object? raw) {
    if (raw == null) return const <JournalEntry>[];
    if (raw is! List<dynamic> || raw.length > 500) {
      throw const FormatException('قائمة اليوميات داخل النسخة الاحتياطية غير صالحة.');
    }

    return List<JournalEntry>.generate(raw.length, (index) {
      final value = raw[index];
      if (value is! Map<String, dynamic>) {
        throw const FormatException('توجد تدوينة غير صالحة في النسخة الاحتياطية.');
      }
      final title = (value['title'] as String? ?? '').trim();
      final body = (value['body'] as String? ?? '').trim();
      final createdAt = _readInt(
        value['createdAtMillis'],
        fallback: DateTime.now().millisecondsSinceEpoch,
      );
      final moodKey = _normalizeMood(
        value['sakeenahMoodKey'] ?? value['moodKey'],
      );
      final rawHijriDate = value['hijriDate'];
      final normalizedHijriDate = rawHijriDate is String ? rawHijriDate.trim() : '';
      final hijriDate = normalizedHijriDate.length > 48
          ? normalizedHijriDate.substring(0, 48)
          : normalizedHijriDate;
      if (title.isEmpty || title.length > 120 || body.isEmpty || body.length > 12000) {
        throw const FormatException('توجد تدوينة تتجاوز حدود النص المسموح.');
      }
      final rawId = value['id'];
      final id = rawId is String && rawId.trim().isNotEmpty
          ? rawId.trim()
          : 'restored_${createdAt}_$index';
      return JournalEntry(
        id: id,
        title: title,
        body: body,
        moodKey: moodKey,
        hijriDate: hijriDate,
        createdAtMillis: createdAt,
      );
    }, growable: false);
  }

  static Map<String, Set<String>> _parseDailyWird(Object? raw) {
    if (raw == null) return const <String, Set<String>>{};
    if (raw is! Map<String, dynamic> || raw.length > 730) {
      throw const FormatException('بيانات الورد اليومي في النسخة الاحتياطية غير صالحة.');
    }
    final result = <String, Set<String>>{};
    raw.forEach((date, values) {
      if (!_isValidDateKey(date)) return;
      if (values is! List<dynamic>) {
        throw const FormatException('بيانات أحد أيام الورد اليومي غير صالحة.');
      }
      final ids = values.whereType<String>().where(_isSafeWirdId).toSet();
      if (ids.isNotEmpty) result[date] = ids;
    });
    return result;
  }

  static String _normalizeMood(Object? raw) {
    if (raw is! String) return 'reflection';
    final value = raw.toLowerCase();
    if (_validJournalMoods.contains(value)) return value;
    return switch (value) {
      'contemplation' => 'reflection',
      'intention' => 'goal',
      _ => 'reflection',
    };
  }

  static String _legacyMood(String mood) => switch (mood) {
        'gratitude' => 'GRATITUDE',
        'dua' => 'DUA',
        'goal' => 'INTENTION',
        _ => 'CONTEMPLATION',
      };

  static Set<String> _validBookmarkKeys(List<String> values) {
    return values.where((value) {
      final parts = value.split(':');
      if (parts.length != 2) return false;
      final surah = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      if (surah == null || ayah == null || surah < 1 || surah > 114) return false;
      final ayahCount = _surahAyahCounts[surah - 1];
      return ayah >= 1 && ayah <= ayahCount;
    }).toSet();
  }

  static Set<int> _validIntSet(Object? raw, int min, int max) {
    if (raw is! List<dynamic>) return <int>{};
    return raw
        .map((value) => _readInt(value, fallback: -1))
        .where((value) => value >= min && value <= max)
        .toSet();
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List<dynamic>) return const <String>[];
    return raw.whereType<String>().toList(growable: false);
  }

  static int _readInt(Object? value, {required int fallback}) {
    if (value is int) return value;
    if (value is num && value.isFinite) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static int _validatedLastAyah({
    required int surahNumber,
    required int ayahNumber,
  }) {
    final ayahCount = _surahAyahCounts[surahNumber - 1];
    return ayahNumber.clamp(1, ayahCount).toInt();
  }

  static bool _isValidDateKey(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    final parts = value.split('-').map(int.parse).toList(growable: false);
    final date = DateTime(parts[0], parts[1], parts[2]);
    return date.year == parts[0] && date.month == parts[1] && date.day == parts[2];
  }

  static bool _isSafeWirdId(String value) =>
      value.isNotEmpty && value.length <= 80 && RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(value);

  static String _journalIdentity(JournalEntry entry) =>
      '${entry.title}\\u0000${entry.body}\\u0000${entry.createdAtMillis}';
}
