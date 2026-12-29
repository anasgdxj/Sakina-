import 'package:shared_preferences/shared_preferences.dart';

import '../core/bridge/android_native_bridge.dart';

/// Local Quran reading state.
///
/// Android native storage is primary on Android: bookmarks use Room and the
/// reading position uses DataStore. SharedPreferences remains a compatibility
/// fallback for iOS, previews, and devices where the native bridge is unavailable.
class QuranReaderStore {
  static const String _bookmarksKey = 'quran_bookmarks_v1';
  static const String _lastSurahKey = 'last_surah';
  static const String _lastAyahKey = 'last_ayah';

  static Future<Set<String>> loadBookmarks() async {
    final preferences = await SharedPreferences.getInstance();
    final cached = (preferences.getStringList(_bookmarksKey) ?? const <String>[])
        .where(_isValidBookmarkKey)
        .toSet();

    if (!AndroidNativeBridge.usesAndroidNativeStorage) return cached;

    final combined = <String>{...cached};
    try {
      final native = await AndroidNativeBridge.getQuranBookmarks();
      combined.addAll(native);

      // One-time, lossless migration of bookmarks saved by older Flutter builds.
      for (final key in cached.difference(native)) {
        final parts = key.split(':');
        final surah = int.parse(parts[0]);
        final ayah = int.parse(parts[1]);
        await AndroidNativeBridge.setQuranBookmark(
          surahNumber: surah,
          ayahNumber: ayah,
          saved: true,
        );
      }

      final verified = await AndroidNativeBridge.getQuranBookmarks();
      combined.addAll(verified);
      if (verified.containsAll(cached)) {
        await preferences.remove(_bookmarksKey);
        return verified;
      }
    } catch (_) {
      // Keep both sources visible and preserve the fallback if Room is unavailable.
    }

    return combined;
  }

  static Future<Set<String>> toggleBookmark({
    required int surahNumber,
    required int ayahNumber,
  }) async {
    if (surahNumber < 1 || surahNumber > 114 || ayahNumber < 1) {
      throw ArgumentError('Invalid Quran bookmark location.');
    }

    final preferences = await SharedPreferences.getInstance();
    final bookmarks = await loadBookmarks();
    final key = '$surahNumber:$ayahNumber';
    final shouldSave = !bookmarks.contains(key);
    final updated = <String>{...bookmarks};
    if (shouldSave) {
      updated.add(key);
    } else {
      updated.remove(key);
    }

    if (AndroidNativeBridge.usesAndroidNativeStorage) {
      try {
        await AndroidNativeBridge.setQuranBookmark(
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
          saved: shouldSave,
        );
        final verified = await AndroidNativeBridge.getQuranBookmarks();
        if (verified.contains(key) == shouldSave &&
            verified.containsAll(updated)) {
          await preferences.remove(_bookmarksKey);
          return verified;
        }
      } catch (_) {
        // Fall through to the local compatibility cache.
      }
    }

    final ordered = updated.toList()..sort();
    await preferences.setStringList(_bookmarksKey, ordered);
    return updated;
  }

  static Future<void> saveLastRead({
    required int surahNumber,
    required int ayahNumber,
  }) async {
    if (surahNumber < 1 || surahNumber > 114 || ayahNumber < 1) {
      throw ArgumentError('Invalid Quran reading location.');
    }

    final preferences = await SharedPreferences.getInstance();
    if (AndroidNativeBridge.usesAndroidNativeStorage) {
      try {
        final saved = await AndroidNativeBridge.saveQuranReadingPosition(
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
        );
        if (saved) {
          final snapshot = await AndroidNativeBridge.getPersonalProgressSnapshot();
          if (snapshot['hasReadingPosition'] == true &&
              snapshot['lastReadSurah'] == surahNumber &&
              snapshot['lastReadAyah'] == ayahNumber) {
            await preferences.remove(_lastSurahKey);
            await preferences.remove(_lastAyahKey);
            return;
          }
        }
      } catch (_) {
        // Preserve the reading position locally if Room is unavailable.
      }
    }

    await preferences.setInt(_lastSurahKey, surahNumber);
    await preferences.setInt(_lastAyahKey, ayahNumber);
  }

  static Future<Map<String, int>?> loadLastRead() async {
    if (AndroidNativeBridge.usesAndroidNativeStorage) {
      try {
        final progress = await AndroidNativeBridge.getPersonalProgressSnapshot();
        final nativeSurah = (progress['lastReadSurah'] as num?)?.toInt();
        final nativeAyah = (progress['lastReadAyah'] as num?)?.toInt();
        if (progress['hasReadingPosition'] == true &&
            nativeSurah != null &&
            nativeAyah != null &&
            nativeSurah >= 1 &&
            nativeSurah <= 114 &&
            nativeAyah >= 1) {
          return <String, int>{'surah': nativeSurah, 'ayah': nativeAyah};
        }
      } catch (_) {
        // Use the legacy Flutter cache when the native database is unavailable.
      }
    }

    final preferences = await SharedPreferences.getInstance();
    final surah = preferences.getInt(_lastSurahKey);
    final ayah = preferences.getInt(_lastAyahKey);
    if (surah == null || ayah == null || surah < 1 || surah > 114 || ayah < 1) {
      return null;
    }

    // Migrate a legacy Flutter reading position only after Room confirms the write.
    if (AndroidNativeBridge.usesAndroidNativeStorage) {
      try {
        final saved = await AndroidNativeBridge.saveQuranReadingPosition(
          surahNumber: surah,
          ayahNumber: ayah,
        );
        if (saved) {
          final verified = await AndroidNativeBridge.getPersonalProgressSnapshot();
          if (verified['hasReadingPosition'] == true &&
              verified['lastReadSurah'] == surah &&
              verified['lastReadAyah'] == ayah) {
            await preferences.remove(_lastSurahKey);
            await preferences.remove(_lastAyahKey);
          }
        }
      } catch (_) {
        // Keep the fallback values for the next launch.
      }
    }

    return <String, int>{'surah': surah, 'ayah': ayah};
  }

  static bool _isValidBookmarkKey(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return false;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    return surah != null &&
        ayah != null &&
        surah >= 1 &&
        surah <= 114 &&
        ayah >= 1;
  }
}
