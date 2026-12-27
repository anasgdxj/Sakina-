import 'package:shared_preferences/shared_preferences.dart';

import '../core/bridge/android_native_bridge.dart';

/// Small, versioned local store for Quran reading progress and bookmarks.
class QuranReaderStore {
  static const String _bookmarksKey = 'quran_bookmarks_v1';
  static const String _lastSurahKey = 'last_surah';
  static const String _lastAyahKey = 'last_ayah';

  static Future<Set<String>> loadBookmarks() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = (preferences.getStringList(_bookmarksKey) ?? const <String>[])
        .where(_isValidBookmarkKey)
        .toSet();
    try {
      saved.addAll(await AndroidNativeBridge.getQuranBookmarks());
    } catch (_) {
      // The local Flutter cache remains available if the native database is unavailable.
    }
    return saved;
  }

  static Future<Set<String>> toggleBookmark({
    required int surahNumber,
    required int ayahNumber,
  }) async {
    if (surahNumber < 1 || surahNumber > 114 || ayahNumber < 1) {
      throw ArgumentError('Invalid Quran bookmark location.');
    }

    final preferences = await SharedPreferences.getInstance();
    final bookmarks = (preferences.getStringList(_bookmarksKey) ?? const <String>[])
        .where(_isValidBookmarkKey)
        .toSet();
    final key = '$surahNumber:$ayahNumber';
    final shouldSave = bookmarks.add(key);
    if (!shouldSave) bookmarks.remove(key);

    final ordered = bookmarks.toList()..sort();
    await preferences.setStringList(_bookmarksKey, ordered);
    try {
      await AndroidNativeBridge.setQuranBookmark(
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
        saved: shouldSave,
      );
    } catch (_) {
      // The local Flutter cache remains available if the native database is unavailable.
    }
    return bookmarks;
  }

  static Future<void> saveLastRead({
    required int surahNumber,
    required int ayahNumber,
  }) async {
    if (surahNumber < 1 || surahNumber > 114 || ayahNumber < 1) {
      throw ArgumentError('Invalid Quran reading location.');
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_lastSurahKey, surahNumber);
    await preferences.setInt(_lastAyahKey, ayahNumber);
    try {
      await AndroidNativeBridge.saveQuranReadingPosition(
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
      );
    } catch (_) {
      // SharedPreferences remains a local fallback when the native host is unavailable.
    }
  }

  static Future<Map<String, int>?> loadLastRead() async {
    try {
      final progress = await AndroidNativeBridge.getPersonalProgressSnapshot();
      final nativeSurah = (progress['lastReadSurah'] as num?)?.toInt();
      final nativeAyah = (progress['lastReadAyah'] as num?)?.toInt();
      if (nativeSurah != null &&
          nativeAyah != null &&
          nativeSurah >= 1 &&
          nativeSurah <= 114 &&
          nativeAyah >= 1) {
        return <String, int>{'surah': nativeSurah, 'ayah': nativeAyah};
      }
    } catch (_) {
      // Use the previous Flutter value if the native preference store is unavailable.
    }

    final preferences = await SharedPreferences.getInstance();
    final surah = preferences.getInt(_lastSurahKey);
    final ayah = preferences.getInt(_lastAyahKey);
    if (surah == null || ayah == null || surah < 1 || surah > 114 || ayah < 1) {
      return null;
    }
    return <String, int>{'surah': surah, 'ayah': ayah};
  }

  static bool _isValidBookmarkKey(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return false;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    return surah != null && ayah != null && surah >= 1 && surah <= 114 && ayah >= 1;
  }
}
