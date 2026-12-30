import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/data/islamic_library_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Islamic library assets contain all 99 Asma Allah entries and Khatmah data', () async {
    final catalog = await IslamicLibraryCatalog.load();

    expect(catalog.names, hasLength(99));
    expect(catalog.names.first.nameArabic, 'الرَّحْمَٰنُ');
    expect(catalog.names.last.id, 99);
    expect(catalog.khatmahPlans.map((plan) => plan.days), [7, 15, 30, 60]);
    expect(catalog.juz, hasLength(30));
    expect(catalog.juz.first.number, 1);
    expect(catalog.juz.last.number, 30);
    expect(
      catalog.juz.fold<int>(0, (sum, item) => sum + item.pageCount),
      catalog.totalMushafPages,
    );
    expect(catalog.totalMushafPages, 604);
    expect(catalog.adhkar, hasLength(44));
    expect(catalog.adhkar.first.sourceArabic, isNotEmpty);
    expect(catalog.knowledge, hasLength(8));
    expect(catalog.dailyWird, hasLength(6));
    expect(catalog.knowledge.every((entry) => entry.sourceArabic.isNotEmpty), isTrue);
    final seerahSummary =
        catalog.knowledge.singleWhere((entry) => entry.id == 'h_seerah_mercy');
    expect(seerahSummary.classification, 'EDITORIAL_SUMMARY');
    expect(seerahSummary.narratorArabic, isEmpty);
    expect(seerahSummary.sourceArabic, contains('ليست نص حديث واحد'));
    expect(
      catalog.knowledge.where((entry) => entry.classification == 'EDITORIAL_SUMMARY'),
      hasLength(1),
    );
  });
}
