import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/data/local_journal_repository.dart';
import 'package:sakeenah/data/sakeenah_backup_repository.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';

const nativeChannel = MethodChannel('com.aistudio.sakeenah/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, null);
  });

  test('exports a Noor-compatible backup with Sakeenah-specific progress', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_surah', 18);
    await prefs.setInt('last_ayah', 10);
    await prefs.setInt('tasbih_count', 42);
    await prefs.setStringList('quran_bookmarks_v1', ['2:255', '18:10']);
    await prefs.setStringList('islamic_library_favorite_asma', ['1', '99']);
    await prefs.setStringList('islamic_library_completed_juz', ['1', '30']);
    await prefs.setInt('islamic_library_khatmah_target_days', 15);
    await prefs.setString('quran_reciter_id', 'ar.husary');
    await prefs.setStringList('daily_wird_completed_2026-12-14', ['morning', 'evening']);
    await prefs.setString(
      'sakeenah_khatmah_plan_v1',
      jsonEncode({
        'targetDays': 15,
        'currentPage': 64,
        'startDate': '2026-12-10T09:30:00.000',
        'totalPages': 604,
      }),
    );

    final journal = LocalJournalRepository();
    await journal.addEntry(
      title: 'نعمة اليوم',
      body: 'الحمد لله على نعمه.',
      moodKey: 'gratitude',
      hijriDate: '15 جمادى الآخرة 1448 هـ',
      createdAt: DateTime.utc(2026, 12, 14, 10),
    );

    final repository = SakeenahBackupRepository();
    final raw = await repository.exportBackupJson(
      exportedAt: DateTime.utc(2026, 12, 15),
    );
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    expect(decoded['app'], 'NoorAlAbad');
    expect(decoded['productId'], 'Sakeenah');
    expect(decoded['sakeenahLocalData']['schemaVersion'], 1);
    expect(decoded['sakeenahLocalData']['hifzProgress'], isEmpty);
    expect(decoded['schemaVersion'], 9);
    expect(decoded['sakeenahAppearance'], {
      'locale': 'ar',
      'themeMode': 'system',
    });
    expect(decoded['sakeenahCuratedDhikrCounts'], isEmpty);
    expect(decoded['sakeenahPrayerSettings'], isNull);
    expect(decoded['sakeenahQuietHours'], {
      'enabled': false,
      'startMinute': 1320,
      'endMinute': 420,
      'allowPrayerReminders': true,
    });
    expect(decoded['lastReadSurahId'], 18);
    expect(decoded['lastReadAyahNumber'], 10);
    expect(decoded['sakeenahKhatmahPlan'], {
      'targetDays': 15,
      'currentPage': 64,
      'startDate': '2026-12-10T09:30:00.000',
      'totalPages': 604,
    });
    expect(decoded['bookmarkedAyahKeys'], contains('2:255'));
    expect(decoded['favoriteAsmaIds'], containsAll([1, 99]));
    expect(decoded['completedKhatmahJuz'], containsAll([1, 30]));
    expect(decoded['quranReciterId'], 'ar.husary');
    expect(decoded['dailyWirdCompleted']['2026-12-14'], contains('morning'));
    expect(decoded['journalEntries'], hasLength(1));
    expect(decoded['journalEntries'][0]['sakeenahMoodKey'], 'gratitude');
    expect(decoded['journalEntries'][0]['hijriDate'], '15 جمادى الآخرة 1448 هـ');
  });


  test('exports Room-backed personal records through the native backup bridge', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      calls.add(call);
      if (call.method == 'getPrayerPreferences') {
        return <String, dynamic>{'hasExplicitLocation': false};
      }
      if (call.method == 'getQuietHoursSettings') {
        return <String, dynamic>{
          'enabled': false,
          'startMinute': 1320,
          'endMinute': 420,
          'allowPrayerReminders': true,
        };
      }
      if (call.method == 'getPersonalProgressSnapshot') {
        return <String, dynamic>{
          'schemaVersion': 1,
          'hasReadingPosition': true,
          'lastReadSurah': 2,
          'lastReadAyah': 255,
          'hasTasbihTotal': true,
          'tasbihTotalCount': 67,
          'hasDailyQuranGoal': true,
          'dailyQuranGoalPages': 6,
        };
      }
      if (call.method == 'exportLocalDataBackupSnapshot') {
        return <String, dynamic>{
          'schemaVersion': 1,
          'bookmarks': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'bookmark-1',
              'itemType': 'DHIKR',
              'title': 'ذكر',
              'subtitle': '',
              'surahNumber': 0,
              'ayahNumber': 0,
              'referenceId': 'morning:1',
              'note': null,
              'createdAtMs': 10,
            },
          ],
          'khatmahPlans': <dynamic>[],
          'habitLogs': <dynamic>[],
          'customDhikrs': <dynamic>[],
          'hifzProgress': <Map<String, dynamic>>[
            <String, dynamic>{
              'ayahId': '2:255',
              'surahNumber': 2,
              'ayahNumber': 255,
              'masteryLevel': 'MASTERED',
              'nextReviewAtMs': 100,
              'reviewCount': 3,
            },
          ],
          'researchNotes': <dynamic>[],
        };
      }
      return null;
    });

    final decoded = jsonDecode(
      await SakeenahBackupRepository().exportBackupJson(),
    ) as Map<String, dynamic>;

    expect(decoded['sakeenahLocalData']['bookmarks'], hasLength(1));
    expect(decoded['sakeenahLocalData']['hifzProgress'], hasLength(1));
    expect(decoded['sakeenahPersonalProgress'], {
      'schemaVersion': 1,
      'hasReadingPosition': true,
      'lastReadSurah': 2,
      'lastReadAyah': 255,
      'hasTasbihTotal': true,
      'tasbihTotalCount': 67,
      'hasDailyQuranGoal': true,
      'dailyQuranGoalPages': 6,
    });
    expect(calls.map((call) => call.method),
        contains('exportLocalDataBackupSnapshot'));
  });

  test('restores Room-backed records through one native merge request', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    MethodCall? restoreCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      if (call.method == 'mergePersonalProgressSnapshot') {
        return Map<String, dynamic>.from(
          (call.arguments as Map)['snapshot'] as Map,
        );
      }
      if (call.method == 'restoreLocalDataBackupSnapshot') {
        restoreCall = call;
        return <String, dynamic>{
          'addedLocalBookmarks': 2,
          'addedKhatmahPlans': 1,
          'updatedKhatmahPlans': 1,
          'mergedHabitDays': 3,
          'addedCustomDhikrs': 1,
          'updatedCustomDhikrs': 2,
          'addedHifzEntries': 4,
          'updatedHifzEntries': 5,
          'addedResearchNotes': 1,
        };
      }
      return null;
    });

    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 4,
        'bookmarkedAyahKeys': ['2:255', '18:10'],
        'sakeenahLocalData': {
          'schemaVersion': 1,
          'bookmarks': [],
          'khatmahPlans': [],
          'habitLogs': [],
          'customDhikrs': [],
          'hifzProgress': [],
          'researchNotes': [],
        },
      }),
    );

    expect(restoreCall?.method, 'restoreLocalDataBackupSnapshot');
    final arguments = Map<String, dynamic>.from(restoreCall!.arguments as Map);
    expect((arguments['quranBookmarks'] as List).toSet(), {'2:255', '18:10'});
    expect(arguments['snapshot']['schemaVersion'], 1);
    expect(summary.addedLocalBookmarks, 2);
    expect(summary.addedKhatmahPlans, 1);
    expect(summary.updatedKhatmahPlans, 1);
    expect(summary.mergedHabitDays, 3);
    expect(summary.addedCustomDhikrs, 1);
    expect(summary.updatedCustomDhikrs, 2);
    expect(summary.addedHifzEntries, 4);
    expect(summary.updatedHifzEntries, 5);
    expect(summary.addedResearchNotes, 1);
  });

  test('rejects an unsupported local snapshot before invoking native restore', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    var restoreCalled = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      if (call.method == 'restoreLocalDataBackupSnapshot') restoreCalled = true;
      return null;
    });

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(
        jsonEncode({
          'app': 'Sakeenah',
          'schemaVersion': 4,
          'sakeenahLocalData': {
            'schemaVersion': 99,
            'bookmarks': [],
            'khatmahPlans': [],
            'habitLogs': [],
            'customDhikrs': [],
            'hifzProgress': [],
            'researchNotes': [],
          },
        }),
      ),
      throwsFormatException,
    );
    expect(restoreCalled, isFalse);
  });

  test('exports explicitly selected prayer location and quiet-hours settings',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getPrayerPreferences':
          return <String, dynamic>{
            'hasExplicitLocation': true,
            'cityName': 'Bucharest',
            'latitude': 44.4268,
            'longitude': 26.1025,
            'methodId': 'MWL',
            'timeZoneId': 'Europe/Bucharest',
            'usesDeviceTimeZone': false,
            'notificationsEnabled': true,
          };
        case 'getQuietHoursSettings':
          return <String, dynamic>{
            'enabled': true,
            'startMinute': 1320,
            'endMinute': 420,
            'allowPrayerReminders': false,
          };
        case 'getPersonalProgressSnapshot':
          return <String, dynamic>{
            'schemaVersion': 1,
            'hasReadingPosition': false,
            'lastReadSurah': 1,
            'lastReadAyah': 1,
            'hasTasbihTotal': false,
            'tasbihTotalCount': 0,
            'hasDailyQuranGoal': false,
            'dailyQuranGoalPages': 4,
          };
        case 'exportLocalDataBackupSnapshot':
          return <String, dynamic>{
            'schemaVersion': 1,
            'bookmarks': <dynamic>[],
            'khatmahPlans': <dynamic>[],
            'habitLogs': <dynamic>[],
            'customDhikrs': <dynamic>[],
            'hifzProgress': <dynamic>[],
            'researchNotes': <dynamic>[],
          };
        default:
          return null;
      }
    });
    final decoded = jsonDecode(
      await SakeenahBackupRepository().exportBackupJson(),
    ) as Map<String, dynamic>;
    expect(decoded['sakeenahPrayerSettings'], {
      'hasExplicitLocation': true,
      'cityName': 'Bucharest',
      'latitude': 44.4268,
      'longitude': 26.1025,
      'methodId': 'MWL',
      'timeZoneId': 'Europe/Bucharest',
      'usesDeviceTimeZone': false,
    });
    expect(decoded['sakeenahQuietHours'], {
      'enabled': true,
      'startMinute': 1320,
      'endMinute': 420,
      'allowPrayerReminders': false,
    });
    expect(calls.map((call) => call.method),
        containsAll(['getPrayerPreferences', 'getQuietHoursSettings']));
  });

  test('restores prayer and quiet-hours settings without enabling reminders',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final calls = <MethodCall>[];
    Map<String, dynamic>? savedPrayerSettings;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      calls.add(call);
      if (call.method == 'savePrayerPreferences') {
        savedPrayerSettings = Map<String, dynamic>.from(call.arguments as Map);
      }
      switch (call.method) {
        case 'getPrayerPreferences':
          return <String, dynamic>{'hasExplicitLocation': false};
        case 'mergePersonalProgressSnapshot':
          return Map<String, dynamic>.from(
            (call.arguments as Map)['snapshot'] as Map,
          );
        case 'savePrayerPreferences':
          return true;
        case 'saveQuietHoursSettings':
          return Map<String, dynamic>.from(call.arguments as Map);
        default:
          return null;
      }
    });
    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'NoorAlAbad',
        'schemaVersion': 3,
        'sakeenahPrayerSettings': {
          'hasExplicitLocation': true,
          'cityName': 'Bucharest',
          'latitude': 44.4268,
          'longitude': 26.1025,
          'methodId': 'MWL',
          'timeZoneId': 'Europe/Bucharest',
          'usesDeviceTimeZone': false,
        },
        'sakeenahQuietHours': {
          'enabled': true,
          'startMinute': 1320,
          'endMinute': 420,
          'allowPrayerReminders': false,
        },
      }),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('prayer_city_name'), 'Bucharest');
    expect(prefs.getDouble('prayer_latitude'), 44.4268);
    expect(prefs.getDouble('prayer_longitude'), 26.1025);
    expect(prefs.getBool('prayer_reminders_enabled'), isFalse);
    expect(savedPrayerSettings?['notificationsEnabled'], isFalse);
    // Saving a restored city cancels existing native alarms; it never schedules new ones.
    expect(calls.where((call) => call.method == 'schedulePrayerReminders'), isEmpty);
    expect(summary.restoredPrayerSettings, isTrue);
    expect(summary.keptExistingPrayerSettings, isFalse);
    expect(summary.restoredQuietHours, isTrue);
  });

  test('does not replace a city already selected on this device', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('prayer_city_name', 'Istanbul');
    await prefs.setDouble('prayer_latitude', 41.0082);
    await prefs.setDouble('prayer_longitude', 28.9784);
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      calls.add(call);
      if (call.method == 'getPrayerPreferences') {
        return <String, dynamic>{'hasExplicitLocation': true};
      }
      if (call.method == 'mergePersonalProgressSnapshot') {
        return Map<String, dynamic>.from(
          (call.arguments as Map)['snapshot'] as Map,
        );
      }
      return null;
    });
    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 3,
        'sakeenahPrayerSettings': {
          'hasExplicitLocation': true,
          'cityName': 'Bucharest',
          'latitude': 44.4268,
          'longitude': 26.1025,
          'methodId': 'MWL',
          'timeZoneId': 'Europe/Bucharest',
          'usesDeviceTimeZone': false,
        },
      }),
    );
    expect(prefs.getString('prayer_city_name'), 'Istanbul');
    expect(prefs.getDouble('prayer_latitude'), 41.0082);
    expect(calls.where((call) => call.method == 'savePrayerPreferences'), isEmpty);
    expect(summary.restoredPrayerSettings, isFalse);
    expect(summary.keptExistingPrayerSettings, isTrue);
  });

  test('restores legacy Noor backup by merging bookmarks, favorites, juz and journal', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quran_bookmarks_v1', ['1:1']);
    await prefs.setStringList('islamic_library_favorite_asma', ['2']);
    await prefs.setStringList('islamic_library_completed_juz', ['1']);
    await prefs.setInt('tasbih_count', 8);
    await prefs.setStringList('daily_wird_completed_2026-12-14', ['morning']);

    final journal = LocalJournalRepository();
    await journal.addEntry(
      title: 'تدوينة موجودة',
      body: 'لا تحذف عند الاستعادة.',
      moodKey: 'reflection',
      createdAt: DateTime.utc(2026, 12, 13, 9),
    );

    final legacy = jsonEncode({
      'app': 'NoorAlAbad',
      'schemaVersion': 1,
      'exportedAtMillis': 1797292800000,
      'lastReadSurahId': 18,
      'lastReadAyahNumber': 10,
      'bookmarkedAyahKeys': ['2:255', '18:10', '115:1', '1:999'],
      'favoriteAsmaIds': [1, 99, 100],
      'completedKhatmahJuz': [1, 30, 31],
      'khatmahTargetDays': 7,
      'dhikrLifetimeCount': 12,
      'quranReciterId': 'ar.minshawi',
      'dailyWirdCompleted': {
        '2026-12-14': ['evening'],
        '2026-12-15': ['morning'],
        'invalid-date': ['morning'],
      },
      'journalEntries': [
        {
          'title': 'خاطرة مستعادة',
          'body': 'نص قديم من نسخة نور الأبد.',
          'moodKey': 'CONTEMPLATION',
          'hijriDate': '15 رجب 1448 هـ',
          'createdAtMillis': 1797206400000,
        },
      ],
    });

    final summary = await SakeenahBackupRepository().restoreBackupJson(legacy);
    final restoredPrefs = await SharedPreferences.getInstance();
    final bookmarks = restoredPrefs.getStringList('quran_bookmarks_v1')!.toSet();
    final favorites = restoredPrefs.getStringList('islamic_library_favorite_asma')!.toSet();
    final completed = restoredPrefs.getStringList('islamic_library_completed_juz')!.toSet();
    final restoredJournal = await journal.loadEntries();

    expect(bookmarks, containsAll(['1:1', '2:255', '18:10']));
    expect(bookmarks, isNot(contains('115:1')));
    expect(bookmarks, isNot(contains('1:999')));
    expect(favorites, containsAll(['1', '2', '99']));
    expect(completed, containsAll(['1', '30']));
    expect(restoredPrefs.getInt('last_surah'), 18);
    expect(restoredPrefs.getInt('last_ayah'), 10);
    expect(restoredPrefs.getInt('islamic_library_khatmah_target_days'), 7);
    expect(restoredPrefs.getInt('tasbih_count'), 12);
    expect(restoredPrefs.getString('quran_reciter_id'), 'ar.minshawi');
    expect(
      restoredPrefs.getStringList('daily_wird_completed_2026-12-14'),
      containsAll(['morning', 'evening']),
    );
    expect(restoredPrefs.getStringList('daily_wird_completed_2026-12-15'), ['morning']);
    expect(restoredJournal, hasLength(2));
    expect(restoredJournal.map((entry) => entry.title), containsAll(['تدوينة موجودة', 'خاطرة مستعادة']));
    expect(
      restoredJournal.firstWhere((entry) => entry.title == 'خاطرة مستعادة').hijriDate,
      '15 رجب 1448 هـ',
    );
    expect(summary.addedBookmarks, 2);
    expect(summary.addedCompletedJuz, 1);
    expect(summary.addedJournalEntries, 1);
    expect(summary.mergedFavoriteNames, 2);
  });

  test('restores the saved active Khatmah plan when no valid local plan exists', () async {
    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 6,
        'sakeenahKhatmahPlan': {
          'targetDays': 30,
          'currentPage': 120,
          'startDate': '2026-11-20T08:15:00.000',
          'totalPages': 604,
        },
      }),
    );
    final prefs = await SharedPreferences.getInstance();
    final restored = jsonDecode(
      prefs.getString('sakeenah_khatmah_plan_v1')!,
    ) as Map<String, dynamic>;

    expect(summary.restoredActiveKhatmahPlan, isTrue);
    expect(restored['targetDays'], 30);
    expect(restored['currentPage'], 120);
    expect(restored['startDate'], '2026-11-20T08:15:00.000');
    expect(restored['totalPages'], 604);
  });

  test('rejects unsupported Khatmah duration before restoring any data', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quran_bookmarks_v1', ['1:1']);
    var nativeCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      nativeCalls++;
      return null;
    });

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 6,
        'sakeenahKhatmahPlan': {
          'targetDays': 45,
          'currentPage': 120,
          'startDate': '2026-11-20T08:15:00.000',
          'totalPages': 604,
        },
      })),
      throwsFormatException,
    );

    expect(nativeCalls, 0);
    expect(prefs.getStringList('quran_bookmarks_v1'), ['1:1']);
    expect(prefs.getString('sakeenah_khatmah_plan_v1'), isNull);
  });

  test('keeps an existing active Khatmah plan instead of replacing its start date', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'sakeenah_khatmah_plan_v1',
      jsonEncode({
        'targetDays': 15,
        'currentPage': 20,
        'startDate': '2026-12-20T10:00:00.000',
        'totalPages': 604,
      }),
    );

    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 6,
        'sakeenahKhatmahPlan': {
          'targetDays': 60,
          'currentPage': 300,
          'startDate': '2026-09-01T08:15:00.000',
          'totalPages': 604,
        },
      }),
    );

    final current = jsonDecode(
      prefs.getString('sakeenah_khatmah_plan_v1')!,
    ) as Map<String, dynamic>;
    expect(summary.restoredActiveKhatmahPlan, isFalse);
    expect(current['targetDays'], 15);
    expect(current['currentPage'], 20);
    expect(current['startDate'], '2026-12-20T10:00:00.000');
  });

  test('rejects malformed Khatmah plan before native restore or local changes', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quran_bookmarks_v1', ['1:1']);
    var nativeCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      nativeCalls++;
      return null;
    });

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 6,
        'sakeenahKhatmahPlan': {
          'targetDays': 30,
          'currentPage': 700,
          'startDate': '2026-11-20T08:15:00.000',
          'totalPages': 604,
        },
      })),
      throwsFormatException,
    );

    expect(nativeCalls, 0);
    expect(prefs.getStringList('quran_bookmarks_v1'), ['1:1']);
    expect(prefs.getString('sakeenah_khatmah_plan_v1'), isNull);
  });

  test('exports SharedPreferences progress when the native store has no saved values', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_surah', 18);
    await prefs.setInt('last_ayah', 10);
    await prefs.setInt('tasbih_count', 24);

    final decoded = jsonDecode(
      await SakeenahBackupRepository().exportBackupJson(),
    ) as Map<String, dynamic>;

    expect(decoded['sakeenahPersonalProgress'], {
      'schemaVersion': 1,
      'hasReadingPosition': true,
      'lastReadSurah': 18,
      'lastReadAyah': 10,
      'hasTasbihTotal': true,
      'tasbihTotalCount': 24,
      'hasDailyQuranGoal': false,
      'dailyQuranGoalPages': 4,
    });
  });

  test('restores personal progress without replacing a newer local reading position', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_surah', 33);
    await prefs.setInt('last_ayah', 5);
    await prefs.setInt('tasbih_count', 50);

    Map<String, dynamic>? passedProgress;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      if (call.method == 'mergePersonalProgressSnapshot') {
        passedProgress = Map<String, dynamic>.from(
          (call.arguments as Map)['snapshot'] as Map,
        );
        return <String, dynamic>{
          ...passedProgress!,
          'lastReadSurah': 33,
          'lastReadAyah': 5,
          'tasbihTotalCount': 70,
          'hasReadingPosition': true,
          'hasTasbihTotal': true,
        };
      }
      return null;
    });

    await SakeenahBackupRepository().restoreBackupJson(jsonEncode({
      'app': 'Sakeenah',
      'schemaVersion': 5,
      'lastReadSurahId': 18,
      'lastReadAyahNumber': 10,
      'dhikrLifetimeCount': 70,
      'sakeenahPersonalProgress': {
        'schemaVersion': 1,
        'hasReadingPosition': true,
        'lastReadSurah': 18,
        'lastReadAyah': 10,
        'hasTasbihTotal': true,
        'tasbihTotalCount': 70,
        'hasDailyQuranGoal': true,
        'dailyQuranGoalPages': 6,
      },
    }));

    expect(passedProgress?['hasReadingPosition'], isFalse);
    expect(passedProgress?['tasbihTotalCount'], 70);
    expect(prefs.getInt('last_surah'), 33);
    expect(prefs.getInt('last_ayah'), 5);
    expect(prefs.getInt('tasbih_count'), 70);
  });

  test('rejects malformed personal progress before native restore is invoked', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    var mergeCalled = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      if (call.method == 'mergePersonalProgressSnapshot') mergeCalled = true;
      return null;
    });

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 5,
        'sakeenahPersonalProgress': {
          'schemaVersion': 1,
          'hasReadingPosition': true,
          'lastReadSurah': 2,
          'lastReadAyah': 999,
          'hasTasbihTotal': true,
          'tasbihTotalCount': 100,
          'hasDailyQuranGoal': true,
          'dailyQuranGoalPages': 6,
        },
      })),
      throwsFormatException,
    );
    expect(mergeCalled, isFalse);
  });

  test('rejects an unrelated app backup without changing local preferences', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quran_bookmarks_v1', ['1:1']);

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(
        jsonEncode({'app': 'UnrelatedApp', 'schemaVersion': 1}),
      ),
      throwsFormatException,
    );

    expect(prefs.getStringList('quran_bookmarks_v1'), ['1:1']);
  });

  test('rejects malformed oversized journal data before applying a backup', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quran_bookmarks_v1', ['1:1']);
    final payload = jsonEncode({
      'app': 'NoorAlAbad',
      'schemaVersion': 1,
      'bookmarkedAyahKeys': ['2:255'],
      'journalEntries': [
        {
          'title': 'عنوان',
          'body': List.filled(12001, 'x').join(),
          'moodKey': 'CONTEMPLATION',
          'createdAtMillis': 1797206400000,
        },
      ],
    });

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(payload),
      throwsFormatException,
    );
    expect(prefs.getStringList('quran_bookmarks_v1'), ['1:1']);
  });

  Future<void> useEmptyNativeBackupStores() async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      if (call.method == 'restoreLocalDataBackupSnapshot') {
        return <String, int>{};
      }
      if (call.method == 'mergePersonalProgressSnapshot') {
        return Map<String, dynamic>.from(
          (call.arguments as Map)['snapshot'] as Map,
        );
      }
      return null;
    });
  }

  test('exports the selected language and appearance mode', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale', 'en');
    await prefs.setString('app_theme_mode', 'obsidian_night');

    final decoded = jsonDecode(
      await SakeenahBackupRepository().exportBackupJson(),
    ) as Map<String, dynamic>;

    expect(decoded['schemaVersion'], 9);
    expect(decoded['sakeenahAppearance'], {
      'locale': 'en',
      'themeMode': 'obsidian_night',
    });
  });

  test('restores appearance preferences only when they are not already set', () async {
    await useEmptyNativeBackupStores();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale', 'tr');

    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 7,
        'sakeenahAppearance': {
          'locale': 'en',
          'themeMode': 'obsidian_night',
        },
      }),
    );

    expect(prefs.getString('app_locale'), 'tr');
    expect(prefs.getString('app_theme_mode'), 'obsidian_night');
    expect(summary.restoredLocale, isNull);
    expect(summary.restoredThemeMode, 'obsidian_night');
  });

  test('restores both appearance preferences when the device has no selection', () async {
    await useEmptyNativeBackupStores();
    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 7,
        'sakeenahAppearance': {
          'locale': 'en',
          'themeMode': 'clay_light',
        },
      }),
    );
    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getString('app_locale'), 'en');
    expect(prefs.getString('app_theme_mode'), 'clay_light');
    expect(summary.restoredLocale, 'en');
    expect(summary.restoredThemeMode, 'clay_light');
  });

  test('rejects invalid appearance settings before changing device data', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    var nativeCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      nativeCalls++;
      return null;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale', 'tr');

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(
        jsonEncode({
          'app': 'Sakeenah',
          'schemaVersion': 7,
          'sakeenahAppearance': {
            'locale': 'fr',
            'themeMode': 'system',
          },
        }),
      ),
      throwsFormatException,
    );

    expect(nativeCalls, 0);
    expect(prefs.getString('app_locale'), 'tr');
    expect(prefs.getString('app_theme_mode'), isNull);
  });


  test('exports per-adhkar counters without exporting unrelated preferences', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sakeenah_v4_dhikr_count_subhanallah', 33);
    await prefs.setInt('sakeenah_v4_dhikr_count_morning', 12);
    await prefs.setInt('unrelated_counter', 99);

    final decoded = jsonDecode(
      await SakeenahBackupRepository().exportBackupJson(),
    ) as Map<String, dynamic>;

    expect(decoded['schemaVersion'], 9);
    expect(decoded['sakeenahCuratedDhikrCounts'], {
      'subhanallah': 33,
      'morning': 12,
    });
  });

  test('restores per-adhkar counts by taking the larger local or backup value', () async {
    await useEmptyNativeBackupStores();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sakeenah_v4_dhikr_count_subhanallah', 50);
    await prefs.setInt('sakeenah_v4_dhikr_count_evening', 3);

    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 8,
        'sakeenahAppearance': {
          'locale': 'ar',
          'themeMode': 'system',
        },
        'sakeenahCuratedDhikrCounts': {
          'subhanallah': 21,
          'morning': 12,
          'evening': 2,
        },
      }),
    );

    expect(prefs.getInt('sakeenah_v4_dhikr_count_subhanallah'), 50);
    expect(prefs.getInt('sakeenah_v4_dhikr_count_morning'), 12);
    expect(prefs.getInt('sakeenah_v4_dhikr_count_evening'), 3);
    expect(summary.restoredCuratedDhikrCounters, 1);
  });

  test('rejects invalid per-adhkar counters before changing local data', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    var nativeCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      nativeCalls++;
      return null;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sakeenah_v4_dhikr_count_subhanallah', 9);

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(
        jsonEncode({
          'app': 'Sakeenah',
          'schemaVersion': 8,
          'sakeenahAppearance': {
            'locale': 'ar',
            'themeMode': 'system',
          },
          'sakeenahCuratedDhikrCounts': {
            'subhanallah': 1000001,
          },
        }),
      ),
      throwsFormatException,
    );

    expect(nativeCalls, 0);
    expect(prefs.getInt('sakeenah_v4_dhikr_count_subhanallah'), 9);
  });

  test('caps oversized stored adhkar counters instead of omitting them from backup', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sakeenah_v4_dhikr_count_subhanallah', 1000001);

    final decoded = jsonDecode(
      await SakeenahBackupRepository().exportBackupJson(),
    ) as Map<String, dynamic>;

    expect(
      decoded['sakeenahCuratedDhikrCounts']['subhanallah'],
      1000000,
    );
  });

  test('normalizes the legacy charcoal night theme in exported backups', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_theme_mode', 'charcoal_night');

    final decoded = jsonDecode(
      await SakeenahBackupRepository().exportBackupJson(),
    ) as Map<String, dynamic>;

    expect(decoded['sakeenahAppearance'], {
      'locale': 'ar',
      'themeMode': 'obsidian_night',
    });
  });

}

  test('exports only known Hajj and Umrah checklist steps', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'sakeenah_v4_ritual_umrah_v1',
      ['tawaf', 'unknown_step', 'ihram', 'ihram'],
    );
    await prefs.setStringList(
      'sakeenah_v4_ritual_hajj_v1',
      ['farewell', 'arafah', 'not_a_rite'],
    );

    final decoded = jsonDecode(
      await SakeenahBackupRepository().exportBackupJson(),
    ) as Map<String, dynamic>;

    expect(decoded['schemaVersion'], 9);
    expect(decoded['sakeenahPilgrimageProgress'], {
      'umrah': ['ihram', 'tawaf'],
      'hajj': ['arafah', 'farewell'],
    });
  });

  test('restores Hajj and Umrah checklist progress by union without losing local steps', () async {
    await useEmptyNativeBackupStores();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'sakeenah_v4_ritual_umrah_v1',
      ['ihram', 'tawaf'],
    );
    await prefs.setStringList(
      'sakeenah_v4_ritual_hajj_v1',
      ['mina'],
    );

    final summary = await SakeenahBackupRepository().restoreBackupJson(
      jsonEncode({
        'app': 'Sakeenah',
        'schemaVersion': 9,
        'sakeenahAppearance': {
          'locale': 'ar',
          'themeMode': 'system',
        },
        'sakeenahCuratedDhikrCounts': <String, int>{},
        'sakeenahPilgrimageProgress': {
          'umrah': ['tahallul', 'tawaf'],
          'hajj': ['arafah'],
        },
      }),
    );

    expect(
      prefs.getStringList('sakeenah_v4_ritual_umrah_v1'),
      ['ihram', 'tahallul', 'tawaf'],
    );
    expect(
      prefs.getStringList('sakeenah_v4_ritual_hajj_v1'),
      ['arafah', 'mina'],
    );
    expect(summary.mergedPilgrimageSteps, 2);
  });

  test('rejects unknown pilgrimage step IDs before native calls or local changes', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    var nativeCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
      nativeCalls++;
      return null;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'sakeenah_v4_ritual_umrah_v1',
      ['ihram'],
    );

    await expectLater(
      SakeenahBackupRepository().restoreBackupJson(
        jsonEncode({
          'app': 'Sakeenah',
          'schemaVersion': 9,
          'sakeenahAppearance': {
            'locale': 'ar',
            'themeMode': 'system',
          },
          'sakeenahCuratedDhikrCounts': <String, int>{},
          'sakeenahPilgrimageProgress': {
            'umrah': ['unknown_step'],
            'hajj': <String>[],
          },
        }),
      ),
      throwsFormatException,
    );

    expect(nativeCalls, 0);
    expect(prefs.getStringList('sakeenah_v4_ritual_umrah_v1'), ['ihram']);
  });
\n}\n