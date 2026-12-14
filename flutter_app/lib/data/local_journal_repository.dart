import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class JournalEntry {
  final String id;
  final String title;
  final String body;
  final String moodKey;
  final int createdAtMillis;

  const JournalEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.moodKey,
    required this.createdAtMillis,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'moodKey': moodKey,
        'createdAtMillis': createdAtMillis,
      };

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    return JournalEntry(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      moodKey: json['moodKey'] as String,
      createdAtMillis: json['createdAtMillis'] as int,
    );
  }
}

class LocalJournalRepository {
  static const String _storageKey = 'islamic_journal_entries_v1';
  final Future<SharedPreferences> Function() _preferences;

  LocalJournalRepository({Future<SharedPreferences> Function()? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance;

  Future<List<JournalEntry>> loadEntries() async {
    final prefs = await _preferences();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return const <JournalEntry>[];

    final decoded = jsonDecode(raw);
    if (decoded is! List<dynamic>) {
      throw const FormatException('Journal store is not a list.');
    }

    final entries = <JournalEntry>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Journal entry is invalid.');
      }
      final entry = JournalEntry.fromJson(item);
      if (entry.id.isEmpty ||
          entry.title.trim().isEmpty ||
          entry.body.trim().isEmpty ||
          entry.body.length > 12000) {
        continue;
      }
      entries.add(entry);
    }
    entries.sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));
    return entries;
  }

  Future<JournalEntry> addEntry({
    required String title,
    required String body,
    required String moodKey,
    DateTime? createdAt,
  }) async {
    final safeTitle = title.trim();
    final safeBody = body.trim();
    if (safeTitle.isEmpty || safeTitle.length > 120 || safeBody.isEmpty || safeBody.length > 12000) {
      throw ArgumentError('Journal title or body is outside the allowed length.');
    }
    const allowedMoods = {'gratitude', 'reflection', 'dua', 'goal'};
    if (!allowedMoods.contains(moodKey)) {
      throw ArgumentError.value(moodKey, 'moodKey', 'Unsupported journal mood.');
    }

    final now = (createdAt ?? DateTime.now()).toUtc();
    final id = now.microsecondsSinceEpoch.toString();
    final entry = JournalEntry(
      id: id,
      title: safeTitle,
      body: safeBody,
      moodKey: moodKey,
      createdAtMillis: now.millisecondsSinceEpoch,
    );
    final entries = (await loadEntries()).toList();
    entries.insert(0, entry);
    final prefs = await _preferences();
    await prefs.setString(
      _storageKey,
      jsonEncode(entries.take(500).map((item) => item.toJson()).toList()),
    );
    return entry;
  }

  Future<void> deleteEntry(String id) async {
    if (id.isEmpty) return;
    final entries = (await loadEntries()).toList();
    entries.removeWhere((entry) => entry.id == id);
    final prefs = await _preferences();
    await prefs.setString(
      _storageKey,
      jsonEncode(entries.map((item) => item.toJson()).toList()),
    );
  }
}
