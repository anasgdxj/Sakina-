import 'dart:convert';

import 'package:flutter/services.dart';

import 'offline_corpus.dart';

/// Loads the bundled Tanzil Uthmani Quran without changing the source verse text.
///
/// The source records are "surah|ayah|text". Only the record delimiters are
/// parsed; the Arabic substring is returned verbatim.
class QuranAssetRepository {
  static const int expectedSurahCount = 114;
  static const int expectedAyahCount = 6236;
  static const String _openingBasmala =
      'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';

  static String _removeOpeningBasmala(String value) {
    if (!value.startsWith(_openingBasmala)) return value;
    return value.substring(_openingBasmala.length).trimLeft();
  }

  static const Map<int, int> _surahPageStarts = {
    1: 1,
    2: 2,
    3: 50,
    4: 77,
    5: 106,
    6: 128,
    7: 151,
    8: 177,
    9: 187,
    10: 208,
    11: 221,
    12: 235,
    13: 249,
    14: 255,
    15: 262,
    16: 267,
    17: 282,
    18: 293,
    19: 305,
    20: 312,
    21: 322,
    22: 332,
    23: 342,
    24: 350,
    25: 359,
    26: 367,
    27: 377,
    28: 385,
    29: 396,
    30: 404,
    31: 411,
    32: 415,
    33: 418,
    34: 428,
    35: 434,
    36: 440,
    37: 446,
    38: 453,
    39: 458,
    40: 467,
    41: 477,
    42: 483,
    43: 489,
    44: 496,
    45: 499,
    46: 502,
    47: 507,
    48: 511,
    49: 515,
    50: 518,
    51: 520,
    52: 523,
    53: 526,
    54: 528,
    55: 531,
    56: 534,
    57: 537,
    58: 542,
    59: 545,
    60: 549,
    61: 551,
    62: 553,
    63: 554,
    64: 556,
    65: 558,
    66: 560,
    67: 562,
    68: 564,
    69: 566,
    70: 568,
    71: 570,
    72: 572,
    73: 574,
    74: 575,
    75: 577,
    76: 578,
    77: 580,
    78: 582,
    79: 583,
    80: 585,
    81: 586,
    82: 587,
    83: 587,
    84: 589,
    85: 590,
    86: 591,
    87: 591,
    88: 592,
    89: 593,
    90: 594,
    91: 595,
    92: 595,
    93: 596,
    94: 596,
    95: 597,
    96: 597,
    97: 598,
    98: 598,
    99: 599,
    100: 599,
    101: 600,
    102: 600,
    103: 601,
    104: 601,
    105: 601,
    106: 602,
    107: 602,
    108: 602,
    109: 603,
    110: 603,
    111: 603,
    112: 604,
    113: 604,
    114: 604,
  };

  /// Madani mushaf page starts (604 pages) from the Tanzil metadata, as
  /// `(surah, ayah)` of the first verse on each page.
  static Future<List<({int surah, int ayah})>> loadPageStarts({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString('assets/quran/quran-pages.txt');
    final pages = <({int surah, int ayah})>[];
    for (final line in text.split('\n')) {
      final parts = line.trim().split(':');
      if (parts.length != 2) continue;
      final surah = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      if (surah == null || ayah == null) continue;
      pages.add((surah: surah, ayah: ayah));
    }
    if (pages.length != 604) {
      throw FormatException('Expected 604 mushaf pages, found ${pages.length}.');
    }
    return pages;
  }

  static Future<List<OfflineSurah>> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    // Load bytes and decode directly. AssetBundle.loadString may dispatch
    // large (>50 KB) files to a background isolate; keeping this deterministic
    // also lets widget tests await the bundled source under FakeAsync.
    final sourceBytes = await assets.load('assets/quran/quran-uthmani.txt');
    final sourceText = utf8.decode(
      sourceBytes.buffer.asUint8List(
        sourceBytes.offsetInBytes,
        sourceBytes.lengthInBytes,
      ),
    );
    final metadataText = await assets.loadString('assets/quran/quran-metadata.xml');
    final metadata = _parseSurahMetadata(metadataText);

    if (metadata.length != expectedSurahCount) {
      throw FormatException(
        'Expected $expectedSurahCount surah metadata records, found ${metadata.length}.',
      );
    }

    final ayahsBySurah = List<List<OfflineAyah>>.generate(
      expectedSurahCount + 1,
      (_) => <OfflineAyah>[],
    );
    var expectedGlobalNumber = 1;

    for (final line in const LineSplitter().convert(sourceText)) {
      if (line.isEmpty || line.startsWith('#')) continue;

      final firstSeparator = line.indexOf('|');
      final secondSeparator = firstSeparator < 0
          ? -1
          : line.indexOf('|', firstSeparator + 1);
      if (firstSeparator <= 0 || secondSeparator <= firstSeparator + 1) {
        throw const FormatException('Invalid bundled Quran record delimiter.');
      }

      final surahNumber = int.tryParse(line.substring(0, firstSeparator));
      final ayahNumber = int.tryParse(
        line.substring(firstSeparator + 1, secondSeparator),
      );
      if (surahNumber == null ||
          ayahNumber == null ||
          surahNumber < 1 ||
          surahNumber > expectedSurahCount) {
        throw const FormatException('Invalid bundled Quran surah or ayah number.');
      }

      final surahMetadata = metadata[surahNumber];
      if (surahMetadata == null) {
        throw FormatException('Missing metadata for surah $surahNumber.');
      }

      final surahAyahs = ayahsBySurah[surahNumber];
      final expectedAyahNumber = surahAyahs.length + 1;
      if (ayahNumber != expectedAyahNumber) {
        throw FormatException(
          'Unexpected ayah order in surah $surahNumber: '
          'expected $expectedAyahNumber, found $ayahNumber.',
        );
      }

      // Do not trim, normalize, or otherwise rewrite this source substring.
      final sourceUthmaniText = line.substring(secondSeparator + 1);
      // The bundled Tanzil line stores the opening basmala together with the
      // first ayah for most surahs. The Mushaf renderer already draws it as a
      // separate heading, so keep it out of ayah 1 to avoid duplicate text.
      final uthmaniText = ayahNumber == 1 && surahNumber != 1 && surahNumber != 9
          ? _removeOpeningBasmala(sourceUthmaniText)
          : sourceUthmaniText;
      if (uthmaniText.trim().isEmpty) {
        throw FormatException('Empty Quran text at $surahNumber:$ayahNumber.');
      }

      final globalNumber = surahMetadata.startAyahIndex + ayahNumber;
      if (globalNumber != expectedGlobalNumber) {
        throw FormatException(
          'Unexpected global ayah index at $surahNumber:$ayahNumber.',
        );
      }

      surahAyahs.add(
        OfflineAyah(
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
          globalNumber: globalNumber,
          uthmaniText: uthmaniText,
          tafsirAr: '',
          translationEn: '',
        ),
      );
      expectedGlobalNumber += 1;
    }

    final result = <OfflineSurah>[];
    var totalAyahs = 0;
    for (var number = 1; number <= expectedSurahCount; number++) {
      final meta = metadata[number];
      if (meta == null) {
        throw FormatException('Missing metadata for surah $number.');
      }
      final ayahs = ayahsBySurah[number];
      if (ayahs.length != meta.ayahCount) {
        throw FormatException(
          'Surah $number has ${ayahs.length} ayahs; '
          'metadata declares ${meta.ayahCount}.',
        );
      }
      totalAyahs += ayahs.length;
      result.add(
        OfflineSurah(
          number: number,
          nameAr: meta.nameArabic,
          nameEn: meta.nameEnglish,
          revelationType: meta.revelationTypeArabic,
          ayahCount: meta.ayahCount,
          pageStart: _surahPageStarts[number] ?? 0,
          ayahs: List<OfflineAyah>.unmodifiable(ayahs),
        ),
      );
    }

    if (totalAyahs != expectedAyahCount ||
        expectedGlobalNumber != expectedAyahCount + 1) {
      throw FormatException(
        'Expected $expectedAyahCount Quran ayahs, found $totalAyahs.',
      );
    }

    return List<OfflineSurah>.unmodifiable(result);
  }

  static Map<int, _SurahMetadata> _parseSurahMetadata(String xml) {
    final result = <int, _SurahMetadata>{};
    final surahTags = RegExp(r'<sura\b([^>]*)/>').allMatches(xml);
    final attributePattern = RegExp(r'([A-Za-z][A-Za-z0-9_]*)="([^"]*)"');

    for (final tag in surahTags) {
      final attributes = <String, String>{
        for (final match in attributePattern.allMatches(tag.group(1)!))
          match.group(1)!: _decodeXmlAttribute(match.group(2)!),
      };

      final number = int.tryParse(attributes['index'] ?? '');
      final ayahCount = int.tryParse(attributes['ayas'] ?? '');
      final startAyahIndex = int.tryParse(attributes['start'] ?? '');
      final nameArabic = attributes['name'];
      final nameEnglish = attributes['tname'];
      final revelationType = attributes['type'];

      if (number == null ||
          ayahCount == null ||
          startAyahIndex == null ||
          nameArabic == null ||
          nameEnglish == null ||
          revelationType == null ||
          number < 1 ||
          number > expectedSurahCount ||
          ayahCount < 1 ||
          startAyahIndex < 0) {
        throw const FormatException('Invalid Quran surah metadata record.');
      }
      if (revelationType != 'Meccan' && revelationType != 'Medinan') {
        throw FormatException('Unknown revelation type for surah $number.');
      }
      if (result.containsKey(number)) {
        throw FormatException('Duplicate Quran metadata for surah $number.');
      }

      result[number] = _SurahMetadata(
        nameArabic: nameArabic,
        nameEnglish: nameEnglish,
        revelationTypeArabic:
            revelationType == 'Meccan' ? 'مكية' : 'مدنية',
        ayahCount: ayahCount,
        startAyahIndex: startAyahIndex,
      );
    }
    return result;
  }

  static String _decodeXmlAttribute(String value) {
    return value
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&');
  }
}

class _SurahMetadata {
  final String nameArabic;
  final String nameEnglish;
  final String revelationTypeArabic;
  final int ayahCount;
  final int startAyahIndex;

  const _SurahMetadata({
    required this.nameArabic,
    required this.nameEnglish,
    required this.revelationTypeArabic,
    required this.ayahCount,
    required this.startAyahIndex,
  });
}
