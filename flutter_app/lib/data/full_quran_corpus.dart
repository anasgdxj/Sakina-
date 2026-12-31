import 'dart:convert';

import 'package:flutter/services.dart';

import 'offline_corpus.dart';

/// Complete offline KFGQPC Hafs V30 text, grouped by the 114 canonical surah counts.
class FullQuranCorpus {
  static const String assetPath = 'assets/quran/kfgqpc_hafs_v30.json';

  static Future<List<OfflineSurah>> load({AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    final root = jsonDecode(raw) as Map<String, dynamic>;
    final surahRows = (root['surahs'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final ayahTexts = (root['ayat'] as List<dynamic>).cast<String>();
    if (root['edition'] != 'KFGQPC Hafs V30' ||
        surahRows.length != 114 ||
        ayahTexts.length != 6236) {
      throw const FormatException('The bundled KFGQPC corpus is incomplete.');
    }

    var offset = 0;
    var globalNumber = 1;
    final result = <OfflineSurah>[];
    for (final row in surahRows) {
      final number = (row['number'] as num).toInt();
      final ayahCount = (row['ayahCount'] as num).toInt();
      if (number != result.length + 1 ||
          ayahCount <= 0 ||
          offset + ayahCount > ayahTexts.length) {
        throw const FormatException('Invalid KFGQPC surah index.');
      }
      final ayahs = List<OfflineAyah>.generate(ayahCount, (index) {
        final text = ayahTexts[offset + index];
        return OfflineAyah(
          surahNumber: number,
          ayahNumber: index + 1,
          globalNumber: globalNumber++,
          uthmaniText: text,
          tafsirAr: '',
          translationEn: '',
        );
      }, growable: false);
      offset += ayahCount;
      result.add(
        OfflineSurah(
          number: number,
          nameAr: row['nameAr'] as String,
          nameEn: row['nameEn'] as String,
          revelationType: row['revelationType'] == 'Medinan' ? 'مدنية' : 'مكية',
          ayahCount: ayahCount,
          pageStart: (row['pageStart'] as num).toInt(),
          ayahs: ayahs,
        ),
      );
    }
    if (offset != ayahTexts.length || globalNumber != 6237) {
      throw const FormatException('KFGQPC verse totals do not match 6236.');
    }
    return List.unmodifiable(result);
  }
}
