import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class QuranTafsirEntry {
  final int surahNumber;
  final int ayahNumber;
  final String text;
  final String footnotes;
  final String sourceVersion;
  final int cachedAtMillis;

  const QuranTafsirEntry({
    required this.surahNumber,
    required this.ayahNumber,
    required this.text,
    required this.footnotes,
    required this.sourceVersion,
    required this.cachedAtMillis,
  });

  Map<String, Object?> toMap() => {
        'surah_number': surahNumber,
        'ayah_number': ayahNumber,
        'tafsir_text': text,
        'footnotes': footnotes,
        'source_version': sourceVersion,
        'cached_at_millis': cachedAtMillis,
      };

  factory QuranTafsirEntry.fromMap(Map<String, Object?> map) {
    return QuranTafsirEntry(
      surahNumber: map['surah_number']! as int,
      ayahNumber: map['ayah_number']! as int,
      text: map['tafsir_text']! as String,
      footnotes: map['footnotes'] as String? ?? '',
      sourceVersion: map['source_version']! as String,
      cachedAtMillis: map['cached_at_millis']! as int,
    );
  }
}

abstract interface class QuranTafsirCache {
  Future<List<QuranTafsirEntry>> getSurahTafsir(int surahNumber);
  Future<void> replaceSurahTafsir(
    int surahNumber,
    List<QuranTafsirEntry> entries,
  );
}

class SqfliteQuranTafsirCache implements QuranTafsirCache {
  static Database? _database;

  Future<Database> _openDatabase() async {
    final existing = _database;
    if (existing != null) return existing;

    final databasePath = path.join(
      await getDatabasesPath(),
      'sakeenah_quran_tafsir.db',
    );
    final opened = await openDatabase(
      databasePath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE quran_tafsir_cache (
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            tafsir_text TEXT NOT NULL,
            footnotes TEXT NOT NULL,
            source_version TEXT NOT NULL,
            cached_at_millis INTEGER NOT NULL,
            PRIMARY KEY (surah_number, ayah_number)
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_quran_tafsir_surah ON quran_tafsir_cache(surah_number)',
        );
      },
    );
    _database = opened;
    return opened;
  }

  @override
  Future<List<QuranTafsirEntry>> getSurahTafsir(int surahNumber) async {
    final db = await _openDatabase();
    final rows = await db.query(
      'quran_tafsir_cache',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      orderBy: 'ayah_number ASC',
    );
    return rows.map(QuranTafsirEntry.fromMap).toList(growable: false);
  }

  @override
  Future<void> replaceSurahTafsir(
    int surahNumber,
    List<QuranTafsirEntry> entries,
  ) async {
    final db = await _openDatabase();
    await db.transaction((transaction) async {
      await transaction.delete(
        'quran_tafsir_cache',
        where: 'surah_number = ?',
        whereArgs: [surahNumber],
      );
      final batch = transaction.batch();
      for (final entry in entries) {
        batch.insert(
          'quran_tafsir_cache',
          entry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }
}

class QuranTafsirRepository {
  static const String sourceName =
      'التفسير الميسر — مجمع الملك فهد لطباعة المصحف الشريف';
  static const String sourceSite = 'QuranEnc.com';
  static const String sourceUrl =
      'https://quranenc.com/ar/browse/arabic_moyassar';
  static const String sourceVersion = 'V1.0.1';
  static const String translationKey = 'arabic_moyassar';

  static const Duration cacheMaxAge = Duration(days: 7);
  static const int maxResponseBytes = 4 * 1024 * 1024;

  static final QuranTafsirRepository instance = QuranTafsirRepository();

  final QuranTafsirCache _cache;
  final HttpClient Function() _clientFactory;
  final DateTime Function() _clock;

  QuranTafsirRepository({
    QuranTafsirCache? cache,
    HttpClient Function()? clientFactory,
    DateTime Function()? clock,
  })  : _cache = cache ?? SqfliteQuranTafsirCache(),
        _clientFactory = clientFactory ?? HttpClient.new,
        _clock = clock ?? DateTime.now;

  Future<List<QuranTafsirEntry>> loadSurahTafsir({
    required int surahNumber,
    required int expectedAyahCount,
  }) async {
    if (surahNumber < 1 || surahNumber > 114 || expectedAyahCount < 1) {
      throw ArgumentError('Invalid surah number or ayah count.');
    }

    final cached = await _cache.getSurahTafsir(surahNumber);
    if (_isFresh(cached, expectedAyahCount, _clock())) return cached;

    try {
      final downloaded = await _downloadSurah(
        surahNumber: surahNumber,
        expectedAyahCount: expectedAyahCount,
      );
      await _cache.replaceSurahTafsir(surahNumber, downloaded);
      return downloaded;
    } catch (_) {
      // Previously downloaded complete tafsir remains available offline.
      if (_isCompleteForVersion(cached, expectedAyahCount)) return cached;
      rethrow;
    }
  }

  Future<QuranTafsirEntry?> loadAyahTafsir({
    required int surahNumber,
    required int ayahNumber,
    required int expectedAyahCount,
  }) async {
    if (ayahNumber < 1 || ayahNumber > expectedAyahCount) {
      throw ArgumentError('Invalid ayah number.');
    }
    final entries = await loadSurahTafsir(
      surahNumber: surahNumber,
      expectedAyahCount: expectedAyahCount,
    );
    for (final entry in entries) {
      if (entry.ayahNumber == ayahNumber) return entry;
    }
    return null;
  }

  bool _isFresh(
    List<QuranTafsirEntry> entries,
    int expectedAyahCount,
    DateTime now,
  ) {
    if (!_isCompleteForVersion(entries, expectedAyahCount)) return false;
    final newest = entries
        .map((entry) => entry.cachedAtMillis)
        .reduce((a, b) => a > b ? a : b);
    final age = now.millisecondsSinceEpoch - newest;
    return age >= 0 && age < cacheMaxAge.inMilliseconds;
  }

  bool _isCompleteForVersion(
    List<QuranTafsirEntry> entries,
    int expectedAyahCount,
  ) {
    if (entries.length != expectedAyahCount || expectedAyahCount < 1) {
      return false;
    }
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      if (entry.surahNumber < 1 ||
          entry.ayahNumber != index + 1 ||
          entry.sourceVersion != sourceVersion ||
          entry.text.trim().isEmpty) {
        return false;
      }
    }
    return entries.every((entry) => entry.surahNumber == entries.first.surahNumber);
  }

  Future<List<QuranTafsirEntry>> _downloadSurah({
    required int surahNumber,
    required int expectedAyahCount,
  }) async {
    final client = _clientFactory();
    client.connectionTimeout = const Duration(seconds: 15);

    try {
      final uri = Uri.https(
        'quranenc.com',
        '/api/v1/translation/sura/$translationKey/$surahNumber',
      );
      final request = await client.getUrl(uri);
      request.followRedirects = true;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.userAgentHeader, 'Sakeenah-Android');

      final response = await request.close().timeout(
            const Duration(seconds: 30),
          );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'QuranEnc returned HTTP ${response.statusCode}.',
          uri: uri,
        );
      }
      if (response.redirects.any((redirect) => redirect.location.scheme != 'https')) {
        throw const HttpException('QuranEnc attempted a non-HTTPS redirect.');
      }

      final bytes = <int>[];
      await for (final chunk in response) {
        if (bytes.length + chunk.length > maxResponseBytes) {
          throw const FormatException('QuranEnc response exceeded the size limit.');
        }
        bytes.addAll(chunk);
      }
      final body = utf8.decode(bytes);
      return parseResponse(
        json: body,
        requestedSurahNumber: surahNumber,
        expectedAyahCount: expectedAyahCount,
        cachedAtMillis: _clock().millisecondsSinceEpoch,
      );
    } finally {
      client.close(force: true);
    }
  }

  static List<QuranTafsirEntry> parseResponse({
    required String json,
    required int requestedSurahNumber,
    required int expectedAyahCount,
    required int cachedAtMillis,
  }) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic> || decoded['result'] is! List) {
      throw const FormatException('QuranEnc response has no result list.');
    }
    final rows = decoded['result'] as List<dynamic>;
    if (rows.length != expectedAyahCount) {
      throw FormatException(
        'Expected $expectedAyahCount tafsir records, received ${rows.length}.',
      );
    }

    return List<QuranTafsirEntry>.generate(rows.length, (index) {
      final row = rows[index];
      if (row is! Map<String, dynamic>) {
        throw FormatException('Invalid tafsir record at row ${index + 1}.');
      }

      final parsedSurah = int.tryParse('${row['sura'] ?? ''}');
      final parsedAyah = int.tryParse('${row['aya'] ?? ''}');
      if (parsedSurah == null || parsedAyah == null) {
        throw FormatException(
          'Invalid surah or ayah number at row ${index + 1}.',
        );
      }
      if (parsedSurah != requestedSurahNumber || parsedAyah != index + 1) {
        throw FormatException(
          'Unexpected tafsir sequence at row ${index + 1}.',
        );
      }

      final text = row['translation'];
      final footnotes = row['footnotes'] ?? '';
      if (text is! String || text.trim().isEmpty || footnotes is! String) {
        throw FormatException(
          'Missing tafsir text or invalid footnotes at row ${index + 1}.',
        );
      }

      return QuranTafsirEntry(
        surahNumber: parsedSurah,
        ayahNumber: parsedAyah,
        text: text,
        footnotes: footnotes,
        sourceVersion: sourceVersion,
        cachedAtMillis: cachedAtMillis,
      );
    }, growable: false);
  }
}
