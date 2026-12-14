import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/data/quran_tafsir_repository.dart';

void main() {
  test('parses complete ordered tafsir records without changing source text', () {
    const sourceText = 'تفسير المصدر كما ورد دون إعادة صياغة.';
    final payload = jsonEncode({
      'result': [
        {
          'sura': '1',
          'aya': '1',
          'translation': sourceText,
          'footnotes': 'هامش المصدر',
        },
        {
          'sura': '1',
          'aya': '2',
          'translation': 'تفسير الآية الثانية.',
          'footnotes': '',
        },
      ],
    });

    final entries = QuranTafsirRepository.parseResponse(
      json: payload,
      requestedSurahNumber: 1,
      expectedAyahCount: 2,
      cachedAtMillis: 123456,
    );

    expect(entries, hasLength(2));
    expect(entries.first.text, sourceText);
    expect(entries.first.footnotes, 'هامش المصدر');
    expect(entries.first.sourceVersion, QuranTafsirRepository.sourceVersion);
    expect(entries.last.ayahNumber, 2);
  });

  test('rejects incomplete tafsir responses', () {
    final payload = jsonEncode({
      'result': [
        {'sura': '1', 'aya': '1', 'translation': 'تفسير واحد', 'footnotes': ''},
      ],
    });

    expect(
      () => QuranTafsirRepository.parseResponse(
        json: payload,
        requestedSurahNumber: 1,
        expectedAyahCount: 2,
        cachedAtMillis: 123456,
      ),
      throwsFormatException,
    );
  });

  test('rejects mismatched surah or ayah sequence', () {
    final payload = jsonEncode({
      'result': [
        {'sura': '2', 'aya': '1', 'translation': 'تفسير', 'footnotes': ''},
      ],
    });

    expect(
      () => QuranTafsirRepository.parseResponse(
        json: payload,
        requestedSurahNumber: 1,
        expectedAyahCount: 1,
        cachedAtMillis: 123456,
      ),
      throwsFormatException,
    );
  });
}
