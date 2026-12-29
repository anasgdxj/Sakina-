import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/data/quran_asset_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled Quran contains all 114 surahs and 6,236 ordered ayahs', () async {
    final surahs = await QuranAssetRepository.load();

    expect(surahs, hasLength(114));
    expect(surahs.first.number, 1);
    expect(surahs.first.nameAr, 'الفاتحة');
    expect(surahs.first.pageStart, 1);
    expect(surahs.first.ayahs, hasLength(7));
    expect(
      surahs.first.ayahs.first.uthmaniText,
      'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
    );

    expect(surahs[1].ayahs, hasLength(286));
    expect(surahs[1].ayahs.first.uthmaniText, 'الٓمٓ');
    expect(
      surahs[1].ayahs.first.uthmaniText,
      isNot(startsWith('بِسْمِ')),
    );
    expect(surahs[17].number, 18);
    expect(surahs[17].ayahs, hasLength(110));
    expect(surahs[113].nameAr, 'الناس');
    expect(surahs[113].ayahs, hasLength(6));

    final totalAyahs = surahs.fold<int>(
      0,
      (total, surah) => total + surah.ayahs.length,
    );
    expect(totalAyahs, 6236);
    expect(surahs.first.ayahs.first.globalNumber, 1);
    expect(surahs.last.ayahs.last.globalNumber, 6236);
  });
}
