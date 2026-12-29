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

  /// Catch-up target for today. Missed days redistribute remaining pages
  /// over the remaining plan days instead of leaving a permanently stale quota.
  int dailyWirdPages({DateTime? now}) {
    if (isCompleted) return 0;
    final daysLeft = math.max(1, safeTargetDays - elapsedDays(now: now)).toInt();
    return (remainingPages / daysLeft).ceil();
  }

  /// Recommended pages per daily prayer using the current catch-up target.
  int pagesPerPrayerAt({DateTime? now}) =>
      math.max(1, (dailyWirdPages(now: now) / 5).ceil()).toInt();

  /// Recommended pages per daily prayer for the original plan pace.
  int get pagesPerPrayer => math.max(1, (pagesPerDay / 5).ceil()).toInt();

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
