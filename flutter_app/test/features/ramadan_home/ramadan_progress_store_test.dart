import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeenah/features/ramadan_home/ramadan_progress_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('daily task completion is saved per date and filters unknown ids', () async {
    final store = RamadanProgressStore();
    final date = DateTime(2027, 2, 8);

    await store.saveForDate(date, {
      'quran_wird',
      'evening_adhkar',
      'not_a_real_task',
    });

    expect(
      await store.loadForDate(date),
      {'quran_wird', 'evening_adhkar'},
    );
    expect(
      (await store.loadAll())[RamadanProgressStore.dateKey(date)],
      {'quran_wird', 'evening_adhkar'},
    );
  });

  test('one missed day uses the weekly grace day without breaking the streak', () {
    final today = DateTime(2027, 2, 12);
    final completed = {
      DateTime(2027, 2, 8),
      DateTime(2027, 2, 9),
      DateTime(2027, 2, 10),
      today,
    }.map(RamadanProgressStore.dateKey).toSet();

    final summary = RamadanStreakSummary.calculate(
      today: today,
      completedDateKeys: completed,
    );

    expect(summary.completedDays, 4);
    expect(
      summary.graceDayKeys,
      contains(RamadanProgressStore.dateKey(DateTime(2027, 2, 11))),
    );
    expect(summary.graceUsedThisWeek(today), isTrue);
  });

  test('a second missed day in the same week ends the current streak', () {
    final today = DateTime(2027, 2, 12);
    final completed = {
      today,
      DateTime(2027, 2, 10),
    }.map(RamadanProgressStore.dateKey).toSet();

    final summary = RamadanStreakSummary.calculate(
      today: today,
      completedDateKeys: completed,
    );

    expect(summary.completedDays, 2);
    expect(
      summary.graceDayKeys,
      {RamadanProgressStore.dateKey(DateTime(2027, 2, 11))},
    );
  });

  test('an unfinished current day does not consume the weekly grace day', () {
    final today = DateTime(2027, 2, 12);
    final completed = {
      DateTime(2027, 2, 11),
      DateTime(2027, 2, 10),
      DateTime(2027, 2, 8),
    }.map(RamadanProgressStore.dateKey).toSet();

    final summary = RamadanStreakSummary.calculate(
      today: today,
      completedDateKeys: completed,
    );

    expect(
      summary.graceDayKeys,
      isNot(contains(RamadanProgressStore.dateKey(today))),
    );
    expect(summary.completedDays, 3);
  });
}
