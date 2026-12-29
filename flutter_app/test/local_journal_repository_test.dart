import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/data/local_journal_repository.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, null);
  });

  test('journal entries persist, sort newest first and can be deleted', () async {
    final repository = LocalJournalRepository();
    final oldEntry = await repository.addEntry(
      title: 'ورد اليوم',
      body: 'قرأت صفحة من المصحف.',
      moodKey: 'reflection',
      createdAt: DateTime.utc(2026, 12, 13, 10),
    );
    final newEntry = await repository.addEntry(
      title: 'نعمة اليوم',
      body: 'أحمد الله على نعمه.',
      moodKey: 'gratitude',
      createdAt: DateTime.utc(2026, 12, 14, 10),
    );

    final loaded = await repository.loadEntries();
    expect(loaded.map((entry) => entry.id), [newEntry.id, oldEntry.id]);
    expect(loaded.first.title, 'نعمة اليوم');

    await repository.deleteEntry(newEntry.id);
    final remaining = await repository.loadEntries();
    expect(remaining, hasLength(1));
    expect(remaining.single.id, oldEntry.id);
  });

  test('journal rejects blank or excessive entries and unknown moods', () async {
    final repository = LocalJournalRepository();

    await expectLater(
      repository.addEntry(title: ' ', body: 'محتوى', moodKey: 'dua'),
      throwsArgumentError,
    );
    await expectLater(
      repository.addEntry(title: 'عنوان', body: 'محتوى', moodKey: 'unknown'),
      throwsArgumentError,
    );
    await expectLater(
      repository.addEntry(title: 'عنوان', body: List.filled(12001, 'x').join(), moodKey: 'dua'),
      throwsArgumentError,
    );
  });

  test('migrates legacy journal entries to Room only after read-back verification',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final legacyEntry = {
      'id': 'legacy-100',
      'title': 'تدوينة قديمة',
      'body': 'هذه تدوينة محفوظة قبل تحديث التطبيق.',
      'moodKey': 'reflection',
      'hijriDate': '15 رجب 1448 هـ',
      'createdAtMillis': 1797206400000,
    };
    SharedPreferences.setMockInitialValues({
      LocalJournalRepository.storageKey: jsonEncode([legacyEntry]),
    });

    final nativeRows = <Map<String, dynamic>>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      switch (call.method) {
        case 'getLocalJournalEntries':
          return nativeRows.map((row) => Map<String, dynamic>.from(row)).toList();
        case 'saveLocalJournalEntry':
          final row = Map<String, dynamic>.from(call.arguments as Map);
          nativeRows.removeWhere((item) => item['id'] == row['id']);
          nativeRows.add(row);
          return row;
        default:
          return null;
      }
    });

    final entries = await LocalJournalRepository().loadEntries();
    expect(entries, hasLength(1));
    expect(entries.single.id, 'legacy-100');
    expect(nativeRows, hasLength(1));
    expect(nativeRows.single['title'], 'تدوينة قديمة');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LocalJournalRepository.storageKey), isNull);
  });

  test('keeps legacy journal data when native migration cannot be confirmed',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({
      LocalJournalRepository.storageKey: jsonEncode([
        {
          'id': 'legacy-unavailable',
          'title': 'تدوينة محفوظة',
          'body': 'تبقى ظاهرة إذا تعذر الوصول إلى قاعدة البيانات.',
          'moodKey': 'reflection',
          'hijriDate': '',
          'createdAtMillis': 1797206400000,
        }
      ]),
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      throw PlatformException(code: 'DATABASE_UNAVAILABLE');
    });

    final entries = await LocalJournalRepository().loadEntries();
    expect(entries.single.id, 'legacy-unavailable');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LocalJournalRepository.storageKey), isNotNull);
  });

  test('writes and deletes new Android journal entries through Room',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final nativeRows = <Map<String, dynamic>>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      switch (call.method) {
        case 'getLocalJournalEntries':
          return nativeRows.map((row) => Map<String, dynamic>.from(row)).toList();
        case 'saveLocalJournalEntry':
          final row = Map<String, dynamic>.from(call.arguments as Map);
          nativeRows.add(row);
          return row;
        case 'deleteLocalJournalEntry':
          final id = (call.arguments as Map)['id'] as String;
          nativeRows.removeWhere((row) => row['id'] == id);
          return !nativeRows.any((row) => row['id'] == id);
        default:
          return null;
      }
    });

    final repository = LocalJournalRepository();
    final entry = await repository.addEntry(
      title: 'نية اليوم',
      body: 'سأحتفظ بهذه الخاطرة محلياً.',
      moodKey: 'goal',
      createdAt: DateTime.utc(2026, 12, 28, 12),
    );
    expect(nativeRows.single['id'], entry.id);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LocalJournalRepository.storageKey), isNull);

    await repository.deleteEntry(entry.id);
    expect(nativeRows, isEmpty);
    expect(await repository.loadEntries(), isEmpty);
  });

  test('does not remove a journal entry when Android cannot confirm deletion',
      () async {
    AndroidNativeBridge.androidOverrideForTesting = true;
    final saved = {
      'id': 'native-1',
      'title': 'عنوان',
      'body': 'محتوى',
      'moodKey': 'reflection',
      'hijriDate': '',
      'createdAtMillis': 1797206400000,
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      if (call.method == 'deleteLocalJournalEntry') return false;
      if (call.method == 'getLocalJournalEntries') return [saved];
      return null;
    });

    await expectLater(
      LocalJournalRepository().deleteEntry('native-1'),
      throwsStateError,
    );
  });

}
