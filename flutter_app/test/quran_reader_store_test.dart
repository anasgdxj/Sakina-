import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/data/quran_reader_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
}
