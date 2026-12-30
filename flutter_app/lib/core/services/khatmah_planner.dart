import 'dart:math' as math;

/// Standard Madinah Mushaf page count.
const int kTotalMushafPages = 604;

/// Common Khatmah target durations (days).
const List<int> kKhatmahPresetDays = <int>[7, 15, 30, 60];

/// Counts Quran pages recorded within one Khatmah plan's calendar-date range.
///
/// Habit history is retained for up to 365 days, so a new plan must not inherit
/// reading logged before its start date. Invalid dates, future dates and invalid
/// page values are ignored; the result never exceeds one Mushaf.
int quranPagesReadDuringPlan(
  Iterable<Map<String, dynamic>> logs, {
  required DateTime startDate,
  DateTime? throughDate,
}) {
  final firstDay = DateTime(startDate.year, startDate.month, startDate.day);
  final lastReference = throughDate ?? DateTime.now();
  final lastDay = DateTime(lastReference.year, lastReference.month, lastReference.day);
  if (lastDay.isBefore(firstDay)) return 0;

  var totalPages = 0;
  for (final log in logs) {
    final rawDate = log['dateKey'];
    if (rawDate is! String) continue;
    final parsedDate = DateTime.tryParse(rawDate);
    if (parsedDate == null) continue;

    final logDay = DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
    if (logDay.isBefore(firstDay) || logDay.isAfter(lastDay)) continue;

    final rawPages = log['quranPagesRead'];
    if (rawPages is! num) continue;
    final pages = rawPages.toInt().clamp(0, kTotalMushafPages).toInt();
    totalPages = (totalPages + pages).clamp(0, kTotalMushafPages).toInt();
    if (totalPages == kTotalMushafPages) return totalPages;
  }
  return totalPages;
}

/// Schedule pacing status for an active Khatmah plan.
enum KhatmahPaceStatus {
  completed,
  ahead,
  onTrack,
  behind,
}

/// Immutable snapshot of a user's Quran Khatmah plan and daily wird progress.
class KhatmahPlan {
  const KhatmahPlan({
    required this.targetDays,
    required this.currentPage,
    required this.startDate,
    this.totalPages = kTotalMushafPages,
  });

  final int targetDays;
  final int currentPage;
  final DateTime startDate;
  final int totalPages;

  /// Safe clamped page count within `[0, totalPages]`.
  int get safeCurrentPage => currentPage.clamp(0, totalPages).toInt();

  /// Safe target duration (at least 1 day).
  int get safeTargetDays => math.max(1, targetDays).toInt();

  /// Pages remaining to complete the Khatmah.
  int get remainingPages => math.max(0, totalPages - safeCurrentPage).toInt();

  /// Normalized completion progress in `[0.0, 1.0]`.
  double get progress =>
      totalPages <= 0 ? 1.0 : (safeCurrentPage / totalPages).clamp(0.0, 1.0).toDouble();

  /// Recommended daily page goal (`ceil(totalPages / targetDays)`).
  int get pagesPerDay => (totalPages / safeTargetDays).ceil();

  /// Recommended pages per daily prayer (split across 5 prayers).
  int get pagesPerPrayer => math.max(1, (pagesPerDay / 5).ceil()).toInt();

  /// Calendar days left in the selected plan, including today.
  ///
  /// Once the target date has passed, the value stays at one so the user gets
  /// a clear catch-up target instead of a zero-day division or a broken plan.
  int daysRemaining({DateTime? now}) =>
      math.max(1, safeTargetDays - elapsedDays(now: now)).toInt();

  /// Adaptive daily goal based on remaining pages and remaining plan days.
  ///
  /// This keeps the original plan pace while on schedule and gently recalculates
  /// the required daily amount after missed days or a change in progress.
  int recommendedPagesPerDay({DateTime? now}) {
    if (isCompleted) return 0;
    return (remainingPages / daysRemaining(now: now)).ceil();
  }

  /// Maximum recommended pages after one prayer, for compact summaries.
  int recommendedPagesPerPrayer({DateTime? now}) {
    final dailyGoal = recommendedPagesPerDay(now: now);
    return dailyGoal == 0 ? 0 : (dailyGoal / 5).ceil();
  }

  /// Exact daily-goal allocation for a prayer index from 0 (Fajr) to 4 (Isha).
  ///
  /// The remainder is distributed one page at a time from the first prayer,
  /// ensuring the five prayer targets always add up to the daily goal exactly.
  int recommendedPagesForPrayer(int prayerIndex, {DateTime? now}) {
    if (prayerIndex < 0 || prayerIndex >= 5) {
      throw RangeError.range(prayerIndex, 0, 4, 'prayerIndex');
    }
    final dailyGoal = recommendedPagesPerDay(now: now);
    if (dailyGoal == 0) return 0;
    final basePages = dailyGoal ~/ 5;
    final remainder = dailyGoal % 5;
    return basePages + (prayerIndex < remainder ? 1 : 0);
  }

  /// All five exact prayer targets, in Fajr-to-Isha order.
  List<int> recommendedPrayerPageTargets({DateTime? now}) =>
      List<int>.generate(5, (index) => recommendedPagesForPrayer(index, now: now),
          growable: false);

  /// Whether the Khatmah is finished.
  bool get isCompleted => remainingPages == 0;

  /// Days elapsed since [startDate] (clamped to `>= 0`).
  int elapsedDays({DateTime? now}) {
    final reference = now ?? DateTime.now();
    final startMidnight = DateTime(startDate.year, startDate.month, startDate.day);
    final refMidnight = DateTime(reference.year, reference.month, reference.day);
    return math.max(0, refMidnight.difference(startMidnight).inDays).toInt();
  }

  /// Expected page by [now] assuming steady daily reading.
  int expectedPage({DateTime? now}) {
    final daysDone = elapsedDays(now: now) + 1;
    return math.min(totalPages, daysDone * pagesPerDay).toInt();
  }

  /// Signed delta in pages compared to today's expected page.
  /// Positive means ahead, negative means behind.
  int pageDelta({DateTime? now}) => safeCurrentPage - expectedPage(now: now);

  /// High-level pacing status relative to [now].
  KhatmahPaceStatus paceStatus({DateTime? now}) {
    if (isCompleted) return KhatmahPaceStatus.completed;
    if (safeCurrentPage == 0 && elapsedDays(now: now) == 0) {
      return KhatmahPaceStatus.onTrack;
    }
    final delta = pageDelta(now: now);
    if (delta >= pagesPerDay) return KhatmahPaceStatus.ahead;
    if (delta >= 0) return KhatmahPaceStatus.onTrack;
    return KhatmahPaceStatus.behind;
  }

  /// Projected completion date based on remaining pages and daily pace.
  DateTime projectedFinishDate({DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    if (isCompleted) return today;
    final daysLeft = (remainingPages / pagesPerDay).ceil();
    return today.add(Duration(days: daysLeft));
  }

  /// Returns a new [KhatmahPlan] advanced by [pages] (clamped to `totalPages`).
  KhatmahPlan advanceByPages(int pages) {
    final nextPage = (safeCurrentPage + math.max(0, pages))
        .clamp(0, totalPages)
        .toInt();
    return KhatmahPlan(
      targetDays: safeTargetDays,
      currentPage: nextPage,
      startDate: startDate,
      totalPages: totalPages,
    );
  }

  /// Returns a new [KhatmahPlan] with updated [days] while preserving progress.
  KhatmahPlan withTargetDays(int days) {
    return KhatmahPlan(
      targetDays: math.max(1, days).toInt(),
      currentPage: safeCurrentPage,
      startDate: startDate,
      totalPages: totalPages,
    );
  }

  /// Human-readable status summary in Arabic or English.
  String statusLabel({required bool isArabic, DateTime? now}) {
    if (!isCompleted && safeCurrentPage == 0 && elapsedDays(now: now) == 0) {
      return isArabic ? 'ابدأ ورد اليوم' : "Start today's wird";
    }
    final status = paceStatus(now: now);
    final deltaAbs = pageDelta(now: now).abs();
    if (isArabic) {
      switch (status) {
        case KhatmahPaceStatus.completed:
          return 'مبارك! أتممت الختمة';
        case KhatmahPaceStatus.ahead:
          return 'متقدّم بـ $deltaAbs صفحة';
        case KhatmahPaceStatus.onTrack:
          return 'على المسار اليومي';
        case KhatmahPaceStatus.behind:
          return 'متأخر بـ $deltaAbs صفحة';
      }
    }
    switch (status) {
      case KhatmahPaceStatus.completed:
        return 'Khatmah completed!';
      case KhatmahPaceStatus.ahead:
        return '$deltaAbs pages ahead';
      case KhatmahPaceStatus.onTrack:
        return 'On track today';
      case KhatmahPaceStatus.behind:
        return '$deltaAbs pages behind';
    }
  }

  Map<String, Object> toJson() => <String, Object>{
        'targetDays': safeTargetDays,
        'currentPage': safeCurrentPage,
        'startDate': startDate.toIso8601String(),
        'totalPages': totalPages,
      };

  static KhatmahPlan? fromJson(Map<String, Object?>? json) {
    if (json == null) return null;
    final targetDays = json['targetDays'];
    final currentPage = json['currentPage'];
    final startRaw = json['startDate'];
    final totalPages = json['totalPages'];

    if (targetDays is! int || currentPage is! int || startRaw is! String) {
      return null;
    }
    final parsedStart = DateTime.tryParse(startRaw);
    if (parsedStart == null) return null;

    return KhatmahPlan(
      targetDays: math.max(1, targetDays).toInt(),
      currentPage: currentPage,
      startDate: parsedStart,
      totalPages: totalPages is int && totalPages > 0 ? totalPages : kTotalMushafPages,
    );
  }
}
