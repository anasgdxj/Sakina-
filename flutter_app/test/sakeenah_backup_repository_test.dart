import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/data/local_journal_repository.dart';
import 'package:sakeenah/data/sakeenah_backup_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
    await prefs.setString('sakeenah_khatmah_plan_v1', jsonEncode({
      'targetDays': 30,
      'currentPage': 82,
      'startDate': '2026-12-01T00:00:00.000',
      'totalPages': 604,
    }));
    await prefs.setInt('sakeenah_v4_dhikr_count_subhanallah', 77);
    await prefs.setString('quran_reciter_id', 'ar.husary');
    await prefs.setStringList('daily_wird_completed_2026-12-14', ['morning', 'evening']);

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
    expect(decoded['schemaVersion'], 3);
    expect(decoded['lastReadSurahId'], 18);
    expect(decoded['lastReadAyahNumber'], 10);
    expect(decoded['bookmarkedAyahKeys'], contains('2:255'));
    expect(decoded['favoriteAsmaIds'], containsAll([1, 99]));
    expect(decoded['completedKhatmahJuz'], containsAll([1, 30]));
    expect(decoded['quranReciterId'], 'ar.husary');
    expect(decoded['sakeenahKhatmahPlan']['currentPage'], 82);
    expect(decoded['sakeenahV4DhikrCounters']['subhanallah'], 77);
    expect(decoded['dailyWirdCompleted']['2026-12-14'], contains('morning'));
    expect(decoded['journalEntries'], hasLength(1));
    expect(decoded['journalEntries'][0]['sakeenahMoodKey'], 'gratitude');
    expect(decoded['journalEntries'][0]['hijriDate'], '15 جمادى الآخرة 1448 هـ');
  });

  test('restores legacy Noor backup by merging bookmarks, favorites, juz and journal', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quran_bookmarks_v1', ['1:1']);
    await prefs.setStringList('islamic_library_favorite_asma', ['2']);
    await prefs.setStringList('islamic_library_completed_juz', ['1']);
    await prefs.setInt('tasbih_count', 8);
    await prefs.setInt('sakeenah_v4_dhikr_count_subhanallah', 5);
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
      'sakeenahKhatmahPlan': {
        'targetDays': 15,
        'currentPage': 120,
        'startDate': '2026-12-01T00:00:00.000',
        'totalPages': 604,
      },
      'sakeenahV4DhikrCounters': {
        'subhanallah': 12,
        'alhamdulillah': 3,
      },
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
    expect(restoredPrefs.getInt('sakeenah_v4_dhikr_count_subhanallah'), 12);
    expect(restoredPrefs.getInt('sakeenah_v4_dhikr_count_alhamdulillah'), 3);
    final restoredPlan = jsonDecode(restoredPrefs.getString('sakeenah_khatmah_plan_v1')!);
    expect(restoredPlan['currentPage'], 120);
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
    expect(summary.mergedDhikrCounters, 2);
    expect(summary.restoredKhatmahPlan, isTrue);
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
}
