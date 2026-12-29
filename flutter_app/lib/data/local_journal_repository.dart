import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/bridge/android_native_bridge.dart';

class JournalEntry {
  final String id;
  final String title;
  final String body;
  final String moodKey;
  final String hijriDate;
  final int createdAtMillis;

  const JournalEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.moodKey,
    this.hijriDate = '',
    required this.createdAtMillis,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'moodKey': moodKey,
        'hijriDate': hijriDate,
        'createdAtMillis': createdAtMillis,
      };

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final body = json['body'];
    final moodKey = json['moodKey'];
    final hijriDate = json['hijriDate'];
    final createdAtMillis = json['createdAtMillis'];
    if (id is! String ||
        title is! String ||
        body is! String ||
        moodKey is! String ||
        (hijriDate != null && hijriDate is! String) ||
        createdAtMillis is! int) {
      throw const FormatException('Journal entry fields are invalid.');
    }
    return JournalEntry(
      id: id,
      title: title,
      body: body,
      moodKey: moodKey,
      hijriDate: hijriDate is String ? hijriDate : '',
      createdAtMillis: createdAtMillis,
    );
  }

  factory JournalEntry.fromNativeJson(Map<String, dynamic> json) =>
      JournalEntry.fromJson(json);
}

class LocalJournalRepository {
  static const String storageKey = 'islamic_journal_entries_v1';
  static const int maximumEntries = 500;

  final Future<SharedPreferences> Function() _preferences;

  LocalJournalRepository({Future<SharedPreferences> Function()? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance;

  bool get _usesNativeStore => AndroidNativeBridge.usesAndroidNativeStorage;

  Future<List<JournalEntry>> loadEntries() async {
    final prefs = await _preferences();
    final legacyEntries = _readLegacyEntries(prefs);

    if (!_usesNativeStore) return legacyEntries;

    List<JournalEntry> nativeEntries;
    try {
      nativeEntries = _decodeNativeEntries(
        await AndroidNativeBridge.getLocalJournalEntries(),
      );
    } catch (_) {
      return legacyEntries;
    }

    final nativeById = <String, JournalEntry>{
      for (final entry in nativeEntries) entry.id: entry,
    };
    final pendingMigration = legacyEntries
        .where((entry) => !nativeById.containsKey(entry.id))
        .toList(growable: false);

    if (pendingMigration.isNotEmpty &&
        legacyEntries.length <= maximumEntries) {
      for (final entry in pendingMigration) {
        try {
          await AndroidNativeBridge.saveLocalJournalEntry(
            id: entry.id,
            title: entry.title,
            body: entry.body,
            moodKey: entry.moodKey,
            hijriDate: entry.hijriDate,
            createdAtMillis: entry.createdAtMillis,
          );
        } catch (_) {
          // Continue with the remaining readable records; the fallback copy
          // remains untouched until a later read-back confirms the migration.
          break;
        }
      }
    }

    List<JournalEntry> verifiedNativeEntries;
    try {
      verifiedNativeEntries = _decodeNativeEntries(
        await AndroidNativeBridge.getLocalJournalEntries(),
      );
    } catch (_) {
      verifiedNativeEntries = nativeEntries;
    }

    final verifiedById = <String, JournalEntry>{
      for (final entry in verifiedNativeEntries) entry.id: entry,
    };
    final everyLegacyEntryVerified = legacyEntries.every((entry) {
      final stored = verifiedById[entry.id];
      return stored != null && _sameEntry(stored, entry);
    });

    if (everyLegacyEntryVerified && legacyEntries.isNotEmpty) {
      await prefs.remove(storageKey);
    }

    // Prefer native rows when an ID exists in both stores. Any unverified
    // legacy row remains visible and is kept for a later migration attempt.
    final merged = <String, JournalEntry>{
      for (final entry in legacyEntries) entry.id: entry,
      for (final entry in nativeEntries) entry.id: entry,
      for (final entry in verifiedNativeEntries) entry.id: entry,
    };
    return _sortEntries(merged.values.toList(growable: false));
  }

  Future<JournalEntry> addEntry({
    required String title,
    required String body,
    required String moodKey,
    String hijriDate = '',
    DateTime? createdAt,
  }) async {
    final safeTitle = title.trim();
    final safeBody = body.trim();
    final safeHijriDate = hijriDate.trim();
    if (safeHijriDate.length > 48) {
      throw ArgumentError('Journal Hijri date is outside the allowed length.');
    }
    if (safeTitle.isEmpty ||
        safeTitle.length > 120 ||
        safeBody.isEmpty ||
        safeBody.length > 12000) {
      throw ArgumentError('Journal title or body is outside the allowed length.');
    }
    const allowedMoods = {'gratitude', 'reflection', 'dua', 'goal'};
    if (!allowedMoods.contains(moodKey)) {
      throw ArgumentError.value(moodKey, 'moodKey', 'Unsupported journal mood.');
    }

    final entries = await loadEntries();
    final baseTime = (createdAt ?? DateTime.now()).toUtc();
    final createdAtMillis = baseTime.millisecondsSinceEpoch;
    var id = baseTime.microsecondsSinceEpoch.toString();
    var collision = 0;
    while (entries.any((entry) => entry.id == id)) {
      collision++;
      id = '${baseTime.microsecondsSinceEpoch}-$collision';
    }

    final entry = JournalEntry(
      id: id,
      title: safeTitle,
      body: safeBody,
      moodKey: moodKey,
      hijriDate: safeHijriDate,
      createdAtMillis: createdAtMillis,
    );

    if (_usesNativeStore) {
      try {
        final saved = await AndroidNativeBridge.saveLocalJournalEntry(
          id: entry.id,
          title: entry.title,
          body: entry.body,
          moodKey: entry.moodKey,
          hijriDate: entry.hijriDate,
          createdAtMillis: entry.createdAtMillis,
        );
        if (saved != null) {
          final verified = _decodeNativeEntries(
            await AndroidNativeBridge.getLocalJournalEntries(),
          );
          final persisted = verified.where((item) => item.id == entry.id);
          if (persisted.any((item) => _sameEntry(item, entry))) {
            return entry;
          }
        }
      } catch (_) {
        // Use the durable Flutter fallback when native storage is temporarily
        // unavailable. It will be migrated after the native bridge recovers.
      }
    }

    final prefs = await _preferences();
    final fallbackEntries = _readLegacyEntries(prefs).toList();
    fallbackEntries.insert(0, entry);
    await prefs.setString(
      storageKey,
      jsonEncode(
        _sortEntries(fallbackEntries)
            .take(maximumEntries)
            .map((item) => item.toJson())
            .toList(),
      ),
    );
    return entry;
  }

  Future<void> deleteEntry(String id) async {
    if (id.isEmpty) return;
    final prefs = await _preferences();

    if (_usesNativeStore) {
      final deleted = await AndroidNativeBridge.deleteLocalJournalEntry(id);
      if (!deleted) {
        throw StateError('Android did not confirm journal entry deletion.');
      }
    }

    final legacyEntries = _readLegacyEntries(prefs)
        .where((entry) => entry.id != id)
        .toList(growable: false);
    if (legacyEntries.isEmpty) {
      await prefs.remove(storageKey);
    } else {
      await prefs.setString(
        storageKey,
        jsonEncode(legacyEntries.map((item) => item.toJson()).toList()),
      );
    }
  }

  List<JournalEntry> _readLegacyEntries(SharedPreferences prefs) {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const <JournalEntry>[];

    final decoded = jsonDecode(raw);
    if (decoded is! List<dynamic>) {
      throw const FormatException('Journal store is not a list.');
    }

    final entries = <JournalEntry>[];
    final knownIds = <String>{};
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Journal entry is invalid.');
      }
      final entry = JournalEntry.fromJson(item);
      if (!_isValidEntry(entry) || !knownIds.add(entry.id)) continue;
      entries.add(entry);
    }
    return _sortEntries(entries);
  }

  List<JournalEntry> _decodeNativeEntries(
    List<Map<String, dynamic>> rawEntries,
  ) {
    final entries = <JournalEntry>[];
    final knownIds = <String>{};
    for (final raw in rawEntries) {
      try {
        final entry = JournalEntry.fromNativeJson(raw);
        if (_isValidEntry(entry) && knownIds.add(entry.id)) {
          entries.add(entry);
        }
      } on FormatException {
        // Ignore malformed native rows without hiding other saved entries.
      }
    }
    return _sortEntries(entries);
  }

  bool _isValidEntry(JournalEntry entry) {
    const allowedMoods = {'gratitude', 'reflection', 'dua', 'goal'};
    return entry.id.isNotEmpty &&
        entry.id.length <= 80 &&
        entry.title.trim().isNotEmpty &&
        entry.title.length <= 120 &&
        entry.body.trim().isNotEmpty &&
        entry.body.length <= 12000 &&
        allowedMoods.contains(entry.moodKey) &&
        entry.hijriDate.length <= 48 &&
        entry.createdAtMillis > 0;
  }

  bool _sameEntry(JournalEntry a, JournalEntry b) =>
      a.id == b.id &&
      a.title == b.title &&
      a.body == b.body &&
      a.moodKey == b.moodKey &&
      a.hijriDate == b.hijriDate &&
      a.createdAtMillis == b.createdAtMillis;

  List<JournalEntry> _sortEntries(List<JournalEntry> entries) {
    entries.sort((a, b) {
      final byDate = b.createdAtMillis.compareTo(a.createdAtMillis);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
    return entries;
  }
}
