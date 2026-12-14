import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/data/local_journal_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
}
