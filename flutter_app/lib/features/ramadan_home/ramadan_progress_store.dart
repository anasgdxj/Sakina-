import 'package:shared_preferences/shared_preferences.dart';

class RamadanProgressStore {
  static const String preferencePrefix = 'sakeenah_ramadan_tasks_';

  static const List<String> taskIds = [
    'quran_wird',
    'taraweeh',
    'sadaqah',
    'evening_adhkar',
  ];

  static String dateKey(DateTime date) {
    final local = DateTime(date.year, date.month, date.day);
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  static String preferenceKey(DateTime date) =>
      '$preferencePrefix${dateKey(date)}';

  Future<Map<String, Set<String>>> loadAll() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final result = <String, Set<String>>{};
      for (final key in preferences.getKeys()) {
        if (!key.startsWith(preferencePrefix)) continue;
        final date = key.substring(preferencePrefix.length);
        final values = preferences.getStringList(key) ?? const <String>[];
        result[date] = values.where(taskIds.contains).toSet();
      }
      return result;
    } catch (_) {
      return <String, Set<String>>{};
    }
  }

  Future<Set<String>> loadForDate(DateTime date) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final values = preferences.getStringList(preferenceKey(date)) ??
          const <String>[];
      return values.where(taskIds.contains).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> saveForDate(DateTime date, Set<String> completedTaskIds) async {
    final safeValues = completedTaskIds
        .where(taskIds.contains)
        .toSet()
        .toList()
      ..sort();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(preferenceKey(date), safeValues);
  }
}

class RamadanStreakSummary {
  final int completedDays;
  final Set<String> graceDayKeys;

  const RamadanStreakSummary({
    required this.completedDays,
    required this.graceDayKeys,
  });

  int get streakDays => completedDays + graceDayKeys.length;

  bool graceUsedThisWeek(DateTime today) {
    final weekKey = RamadanProgressStore.dateKey(_weekStart(today));
    return graceDayKeys.any((key) {
      final date = DateTime.tryParse(key);
      return date != null &&
          RamadanProgressStore.dateKey(_weekStart(date)) == weekKey;
    });
  }

  static RamadanStreakSummary calculate({
    required DateTime today,
    required Set<String> completedDateKeys,
    int maximumLookbackDays = 370,
  }) {
    var cursor = DateTime(today.year, today.month, today.day);
    final todayKey = RamadanProgressStore.dateKey(cursor);

    // Today is still in progress until midnight. Do not spend its weekly
    // grace day merely because the user has not checked a task yet.
    if (!completedDateKeys.contains(todayKey)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final usedWeeks = <String>{};
    final graceDays = <String>{};
    var completedDays = 0;

    for (var index = 0; index < maximumLookbackDays; index++) {
      final key = RamadanProgressStore.dateKey(cursor);
      if (completedDateKeys.contains(key)) {
        completedDays++;
      } else {
        final weekKey = RamadanProgressStore.dateKey(_weekStart(cursor));
        if (!usedWeeks.add(weekKey)) break;
        graceDays.add(key);
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return RamadanStreakSummary(
      completedDays: completedDays,
      graceDayKeys: Set<String>.unmodifiable(graceDays),
    );
  }

  static DateTime _weekStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }
}
