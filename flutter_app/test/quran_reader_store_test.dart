import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/data/quran_reader_store.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, null);
  });

  test('a Mushaf page is counted only once per day', () async {
    final date = DateTime(2026, 12, 29, 12);
    expect(
      await QuranReaderStore.recordMushafPageRead(pageNumber: 2, now: date),
      isTrue,
    );
    expect(
      await QuranReaderStore.recordMushafPageRead(
        pageNumber: 2,
        now: date.add(const Duration(hours: 2)),
      ),
      isFalse,
    );
    expect(
      await QuranReaderStore.recordMushafPageRead(
        pageNumber: 3,
        now: date.add(const Duration(hours: 2)),
      ),
      isTrue,
    );
  });

  test('Android page progress is mirrored to the daily Room habit log', () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final updateArguments = <Map<String, dynamic>>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      if (call.method == 'updateHabitLog') {
        final arguments = Map<String, dynamic>.from(call.arguments as Map);
        updateArguments.add(arguments);
        return <Map<String, dynamic>>[
          <String, dynamic>{
            'dateKey': '2026-12-29',
            'quranPagesRead': updateArguments.length,
          },
        ];
      }
      return null;
    });

    final date = DateTime(2026, 12, 29, 12);
    expect(
      await QuranReaderStore.recordMushafPageRead(pageNumber: 10, now: date),
      isTrue,
    );
    expect(
      await QuranReaderStore.recordMushafPageRead(
        pageNumber: 10,
        now: date.add(const Duration(hours: 1)),
      ),
      isFalse,
    );
    expect(
      await QuranReaderStore.recordMushafPageRead(
        pageNumber: 11,
        now: date.add(const Duration(hours: 1)),
      ),
      isTrue,
    );

    expect(updateArguments, hasLength(2));
    expect(
      updateArguments,
      everyElement(
        containsPair('field', 'quranPagesReadDelta'),
      ),
    );
    expect(updateArguments.map((row) => row['pagesDelta']), [1, 1]);
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getStringList('quran_read_pages_v1_2026-12-29'),
      ['10', '11'],
    );
  });

  test('reader preferences are persisted within supported ranges', () async {
    await QuranReaderStore.saveReaderPreferences(
      fontSize: 44,
      quietMode: true,
      warmBackground: false,
      readingComfort: 0.2,
    );
    final saved = await QuranReaderStore.loadReaderPreferences();
    expect(saved['fontSize'], 36.0);
    expect(saved['quietMode'], isTrue);
    expect(saved['warmBackground'], isFalse);
    expect(saved['readingComfort'], 0.55);
  });

  test('bookmarks are added, loaded and removed without duplicates', () async {
    final added = await QuranReaderStore.toggleBookmark(
      surahNumber: 2,
      ayahNumber: 255,
    );
    expect(added, contains('2:255'));
    expect(await QuranReaderStore.loadBookmarks(), contains('2:255'));

    final removed = await QuranReaderStore.toggleBookmark(
      surahNumber: 2,
      ayahNumber: 255,
    );
    expect(removed, isNot(contains('2:255')));
    expect(await QuranReaderStore.loadBookmarks(), isEmpty);
  });

  test('invalid bookmark records are ignored when loading preferences', () async {
    SharedPreferences.setMockInitialValues({
      'quran_bookmarks_v1': ['2:255', '0:1', '115:1', 'bad', '2:0'],
    });

    expect(
      await QuranReaderStore.loadBookmarks(),
      equals({'2:255'}),
    );
  });

  test('last read location is persisted and restored', () async {
    await QuranReaderStore.saveLastRead(surahNumber: 18, ayahNumber: 10);

    expect(
      await QuranReaderStore.loadLastRead(),
      equals({'surah': 18, 'ayah': 10}),
    );
  });

  test('migrates legacy Flutter bookmarks into Android Room without losing them',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({
      'quran_bookmarks_v1': ['2:255', '18:10'],
    });

    final nativeBookmarks = <String>{'1:1'};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      switch (call.method) {
        case 'getQuranBookmarks':
          return nativeBookmarks.toList();
        case 'setQuranBookmark':
          final arguments = Map<String, dynamic>.from(call.arguments as Map);
          final key = '${arguments['surahNumber']}:${arguments['ayahNumber']}';
          if (arguments['saved'] == true) {
            nativeBookmarks.add(key);
          } else {
            nativeBookmarks.remove(key);
          }
          return arguments['saved'] as bool;
        default:
          return null;
      }
    });

    expect(
      await QuranReaderStore.loadBookmarks(),
      equals({'1:1', '2:255', '18:10'}),
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getStringList('quran_bookmarks_v1'), isNull);
    expect(nativeBookmarks, equals({'1:1', '2:255', '18:10'}));
  });

  test('migrates a legacy reading position only after Android Room confirms it',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({
      'last_surah': 18,
      'last_ayah': 10,
    });

    var hasReadingPosition = false;
    var nativeSurah = 1;
    var nativeAyah = 1;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      switch (call.method) {
        case 'getPersonalProgressSnapshot':
          return <String, dynamic>{
            'schemaVersion': 1,
            'hasReadingPosition': hasReadingPosition,
            'lastReadSurah': nativeSurah,
            'lastReadAyah': nativeAyah,
            'hasTasbihTotal': false,
            'tasbihTotalCount': 0,
            'hasDailyQuranGoal': false,
            'dailyQuranGoalPages': 4,
          };
        case 'saveQuranReadingPosition':
          final arguments = Map<String, dynamic>.from(call.arguments as Map);
          nativeSurah = arguments['surahNumber'] as int;
          nativeAyah = arguments['ayahNumber'] as int;
          hasReadingPosition = true;
          return true;
        default:
          return null;
      }
    });

    expect(
      await QuranReaderStore.loadLastRead(),
      equals({'surah': 18, 'ayah': 10}),
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getInt('last_surah'), isNull);
    expect(preferences.getInt('last_ayah'), isNull);
    expect(hasReadingPosition, isTrue);
    expect(nativeSurah, 18);
    expect(nativeAyah, 10);
  });

  test('does not treat Room default coordinates as a saved reading position',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      if (call.method == 'getPersonalProgressSnapshot') {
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
      }
      return null;
    });

    expect(await QuranReaderStore.loadLastRead(), isNull);
  });


  test('Android Room becomes the only bookmark store after a confirmed toggle',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final nativeBookmarks = <String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      switch (call.method) {
        case 'getQuranBookmarks':
          return nativeBookmarks.toList();
        case 'setQuranBookmark':
          final arguments = Map<String, dynamic>.from(call.arguments as Map);
          final key = '${arguments['surahNumber']}:${arguments['ayahNumber']}';
          if (arguments['saved'] == true) {
            nativeBookmarks.add(key);
          } else {
            nativeBookmarks.remove(key);
          }
          return arguments['saved'] as bool;
        default:
          return null;
      }
    });

    expect(
      await QuranReaderStore.toggleBookmark(surahNumber: 2, ayahNumber: 255),
      contains('2:255'),
    );
    expect(nativeBookmarks, contains('2:255'));
    var preferences = await SharedPreferences.getInstance();
    expect(preferences.getStringList('quran_bookmarks_v1'), isNull);

    expect(
      await QuranReaderStore.toggleBookmark(surahNumber: 2, ayahNumber: 255),
      isNot(contains('2:255')),
    );
    expect(nativeBookmarks, isEmpty);
    preferences = await SharedPreferences.getInstance();
    expect(preferences.getStringList('quran_bookmarks_v1'), isNull);
  });

  test('keeps a local bookmark fallback when the Android database bridge fails',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({
      'quran_bookmarks_v1': ['2:255'],
    });

    final updated = await QuranReaderStore.toggleBookmark(
      surahNumber: 18,
      ayahNumber: 10,
    );
    expect(updated, containsAll(['2:255', '18:10']));

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getStringList('quran_bookmarks_v1'),
      containsAll(['2:255', '18:10']),
    );
  });


  test('writes new reading positions to Android DataStore before using fallback',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    var hasReadingPosition = false;
    var nativeSurah = 1;
    var nativeAyah = 1;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      switch (call.method) {
        case 'saveQuranReadingPosition':
          final arguments = Map<String, dynamic>.from(call.arguments as Map);
          nativeSurah = arguments['surahNumber'] as int;
          nativeAyah = arguments['ayahNumber'] as int;
          hasReadingPosition = true;
          return true;
        case 'getPersonalProgressSnapshot':
          return <String, dynamic>{
            'schemaVersion': 1,
            'hasReadingPosition': hasReadingPosition,
            'lastReadSurah': nativeSurah,
            'lastReadAyah': nativeAyah,
            'hasTasbihTotal': false,
            'tasbihTotalCount': 0,
            'hasDailyQuranGoal': false,
            'dailyQuranGoalPages': 4,
          };
        default:
          return null;
      }
    });

    await QuranReaderStore.saveLastRead(surahNumber: 36, ayahNumber: 12);
    final preferences = await SharedPreferences.getInstance();
    expect(hasReadingPosition, isTrue);
    expect(nativeSurah, 36);
    expect(nativeAyah, 12);
    expect(preferences.getInt('last_surah'), isNull);
    expect(preferences.getInt('last_ayah'), isNull);
  });

  test('falls back to local preferences when Android DataStore cannot save',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      if (call.method == 'saveQuranReadingPosition') return false;
      if (call.method == 'getPersonalProgressSnapshot') {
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
      }
      return null;
    });

    await QuranReaderStore.saveLastRead(surahNumber: 36, ayahNumber: 12);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getInt('last_surah'), 36);
    expect(preferences.getInt('last_ayah'), 12);
  });

}
