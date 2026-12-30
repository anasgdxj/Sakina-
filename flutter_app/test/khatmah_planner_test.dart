import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/services/khatmah_planner.dart';
import 'package:sakeenah/core/theme/sanctuary_v3_tokens.dart';
import 'package:sakeenah/ui/widgets/sanctuary_khatmah_card.dart';

void main() {
  group('KhatmahPlan', () {
    test('calculates daily and per-prayer pace accurately for 30-day goal', () {
      final plan = KhatmahPlan(
        targetDays: 30,
        currentPage: 0,
        startDate: DateTime(2026, 12, 1),
      );

      expect(plan.pagesPerDay, 21);
      expect(plan.pagesPerPrayer, 5);
      expect(plan.remainingPages, 604);
      expect(plan.progress, 0.0);
      expect(plan.isCompleted, isFalse);
    });

    test('shows welcoming status on day 1 when no pages are read yet', () {
      final day1 = DateTime(2026, 12, 23);
      final plan = KhatmahPlan(
        targetDays: 30,
        currentPage: 0,
        startDate: day1,
      );

      expect(plan.paceStatus(now: day1), KhatmahPaceStatus.onTrack);
      expect(plan.statusLabel(isArabic: true, now: day1), 'ابدأ ورد اليوم');
      expect(plan.statusLabel(isArabic: false, now: day1), "Start today's wird");
    });

    test('counts only reading recorded from the current Khatmah start date', () {
      final logs = <Map<String, dynamic>>[
        {'dateKey': '2026-01-15', 'quranPagesRead': 40},
        {'dateKey': '2026-01-31', 'quranPagesRead': 604},
        {'dateKey': '2026-02-01', 'quranPagesRead': 2},
        {'dateKey': '2026-02-03', 'quranPagesRead': 5},
        {'dateKey': '2026-02-04', 'quranPagesRead': 100},
      ];

      expect(
        quranPagesReadDuringPlan(
          logs,
          startDate: DateTime(2026, 2, 1, 18),
          throughDate: DateTime(2026, 2, 3, 9),
        ),
        7,
      );
    });

    test('ignores malformed dates and clamps plan progress to one Mushaf', () {
      final logs = <Map<String, dynamic>>[
        {'dateKey': 'not-a-date', 'quranPagesRead': 50},
        {'dateKey': '2026-02-01', 'quranPagesRead': -3},
        {'dateKey': '2026-02-02', 'quranPagesRead': 400},
        {'dateKey': '2026-02-03', 'quranPagesRead': 400},
      ];

      expect(
        quranPagesReadDuringPlan(
          logs,
          startDate: DateTime(2026, 2, 1),
          throughDate: DateTime(2026, 2, 3),
        ),
        604,
      );
    });

    test('computes ahead, onTrack, behind, and completed statuses', () {
      final start = DateTime(2026, 12, 1);
      final day3 = DateTime(2026, 12, 3); // elapsed=2, expected = 3 * 21 = 63

      final behind = KhatmahPlan(targetDays: 30, currentPage: 40, startDate: start);
      expect(behind.paceStatus(now: day3), KhatmahPaceStatus.behind);
      expect(behind.statusLabel(isArabic: true, now: day3), 'متأخر بـ 23 صفحة');

      final onTrack = KhatmahPlan(targetDays: 30, currentPage: 63, startDate: start);
      expect(onTrack.paceStatus(now: day3), KhatmahPaceStatus.onTrack);
      expect(onTrack.statusLabel(isArabic: true, now: day3), 'على المسار اليومي');

      final ahead = KhatmahPlan(targetDays: 30, currentPage: 90, startDate: start);
      expect(ahead.paceStatus(now: day3), KhatmahPaceStatus.ahead);
      expect(ahead.statusLabel(isArabic: false, now: day3), '27 pages ahead');

      final done = KhatmahPlan(targetDays: 30, currentPage: 604, startDate: start);
      expect(done.paceStatus(now: day3), KhatmahPaceStatus.completed);
      expect(done.projectedFinishDate(now: day3), DateTime(2026, 12, 3));
    });

    test('recalculates the daily goal from remaining days and pages', () {
      final start = DateTime(2026, 12, 1);
      final plan = KhatmahPlan(
        targetDays: 30,
        currentPage: 100,
        startDate: start,
      );

      expect(
        plan.recommendedPagesPerDay(now: DateTime(2026, 12, 1)),
        17,
      );
      expect(
        plan.recommendedPagesPerDay(now: DateTime(2026, 12, 11)),
        26,
      );
      expect(
        plan.recommendedPagesPerPrayer(now: DateTime(2026, 12, 11)),
        6,
      );
      final prayerTargets = plan.recommendedPrayerPageTargets(
        now: DateTime(2026, 12, 11),
      );
      expect(prayerTargets, <int>[6, 5, 5, 5, 5]);
      expect(prayerTargets.reduce((sum, pages) => sum + pages), 26);
      final firstDayTargets = plan.recommendedPrayerPageTargets(
        now: DateTime(2026, 12, 1),
      );
      expect(firstDayTargets, <int>[4, 4, 3, 3, 3]);
      expect(firstDayTargets.reduce((sum, pages) => sum + pages), 17);
      expect(
        plan.recommendedPagesForPrayer(0, now: DateTime(2026, 12, 11)),
        6,
      );
      expect(
        plan.recommendedPagesForPrayer(4, now: DateTime(2026, 12, 11)),
        5,
      );
      expect(
        () => plan.recommendedPagesForPrayer(5, now: DateTime(2026, 12, 11)),
        throwsRangeError,
      );
      expect(
        plan.daysRemaining(now: DateTime(2027, 1, 5)),
        1,
      );

      final completed = plan.advanceByPages(504);
      expect(
        completed.recommendedPagesPerDay(now: DateTime(2026, 12, 11)),
        0,
      );
    });

    test('advances safely and round-trips through JSON', () {
      final initial = KhatmahPlan(
        targetDays: 30,
        currentPage: 590,
        startDate: DateTime(2026, 12, 1),
      );
      final completed = initial.advanceByPages(21);
      expect(completed.safeCurrentPage, 604);
      expect(completed.isCompleted, isTrue);

      final restored = KhatmahPlan.fromJson(initial.toJson());
      expect(restored, isNotNull);
      expect(restored!.targetDays, 30);
      expect(restored.safeCurrentPage, 590);
      expect(restored.totalPages, 604);
      expect(KhatmahPlan.fromJson(<String, Object?>{'bad': true}), isNull);
    });
  });

  group('SanctuaryKhatmahCard', () {
    testWidgets('renders Arabic RTL progress and fires daily wird callback', (tester) async {
      var logged = false;
      final plan = KhatmahPlan(
        targetDays: 30,
        currentPage: 120,
        startDate: DateTime(2026, 12, 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SanctuaryV3Palette.light.toThemeData(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SanctuaryKhatmahCard(
                  plan: plan,
                  isArabic: true,
                  now: DateTime(2026, 12, 6),
                  onLogDailyWird: () => logged = true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('خطة الختمة والورد اليومي'), findsOneWidget);
      expect(find.text('120 / 604 صفحة'), findsOneWidget);
      expect(find.text('تسجيل ورد اليوم (+21 صفحة)'), findsOneWidget);

      await tester.tap(find.text('تسجيل ورد اليوم (+21 صفحة)'));
      await tester.pumpAndSettle();
      expect(logged, isTrue);
    });

    testWidgets('disables action button when Khatmah is completed in dark mode', (tester) async {
      final plan = KhatmahPlan(
        targetDays: 30,
        currentPage: 604,
        startDate: DateTime(2026, 12, 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SanctuaryV3Palette.dark.toThemeData(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SanctuaryKhatmahCard(
                  plan: plan,
                  isArabic: true,
                  now: DateTime(2026, 12, 20),
                  onLogDailyWird: () {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('مبارك! أتممت الختمة'), findsOneWidget);
      expect(find.text('اكتملت الختمة بحمد الله'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
