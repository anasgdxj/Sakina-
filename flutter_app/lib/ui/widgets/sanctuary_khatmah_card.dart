import 'package:flutter/material.dart';
import '../../core/services/khatmah_planner.dart';
import '../../core/theme/sanctuary_v3_tokens.dart';

/// Sanctuary Light v3 card displaying an active Quran Khatmah plan, daily page
/// goal, pacing badge, and one-tap button to log today's wird.
class SanctuaryKhatmahCard extends StatelessWidget {
  const SanctuaryKhatmahCard({
    super.key,
    required this.plan,
    required this.isArabic,
    required this.onLogDailyWird,
    this.now,
    this.palette,
  });

  final KhatmahPlan plan;
  final bool isArabic;
  final VoidCallback onLogDailyWird;
  final DateTime? now;
  final SanctuaryV3Palette? palette;

  @override
  Widget build(BuildContext context) {
    final resolvedPalette =
        palette ?? SanctuaryV3Palette.ofBrightness(Theme.of(context).brightness);
    final isFirstDayBeforeReading =
        plan.safeCurrentPage == 0 && plan.elapsedDays(now: now) == 0;
    final status = plan.paceStatus(now: now);
    final percent = (plan.progress * 100).round();

    final Color badgeFill;
    final Color badgeText;
    switch (status) {
      case KhatmahPaceStatus.completed:
      case KhatmahPaceStatus.ahead:
        badgeFill = resolvedPalette.emeraldTint;
        badgeText = resolvedPalette.isDark ? resolvedPalette.ink : resolvedPalette.emerald;
        break;
      case KhatmahPaceStatus.onTrack:
        badgeFill = resolvedPalette.goldTint;
        badgeText = resolvedPalette.ink;
        break;
      case KhatmahPaceStatus.behind:
        badgeFill = resolvedPalette.clay.withValues(alpha: resolvedPalette.isDark ? 0.24 : 0.14);
        badgeText = resolvedPalette.isDark ? resolvedPalette.ink : resolvedPalette.clay;
        break;
    }

    return Container(
      padding: SanctuaryV3Space.cardPadding,
      decoration: BoxDecoration(
        color: resolvedPalette.surface,
        borderRadius: SanctuaryV3Radii.cardBorder,
        border: Border.all(color: resolvedPalette.hairline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.menu_book_rounded,
                size: 20,
                color: resolvedPalette.isDark ? resolvedPalette.gold : resolvedPalette.emerald,
              ),
              const SizedBox(width: SanctuaryV3Space.sm),
              Expanded(
                child: Text(
                  isArabic ? 'خطة الختمة والورد اليومي' : 'Daily Wird & Khatmah Plan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: resolvedPalette.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeFill,
                  borderRadius: SanctuaryV3Radii.pillBorder,
                ),
                child: Text(
                  isFirstDayBeforeReading
                      ? (isArabic ? 'ابدأ ورد اليوم' : "Start today's wird")
                      : plan.statusLabel(isArabic: isArabic, now: now),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: badgeText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SanctuaryV3Space.md),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  isArabic
                      ? '${plan.safeCurrentPage} / ${plan.totalPages} صفحة'
                      : '${plan.safeCurrentPage} / ${plan.totalPages} pages',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: resolvedPalette.ink,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: resolvedPalette.isDark ? resolvedPalette.gold : resolvedPalette.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: SanctuaryV3Space.sm),
          ClipRRect(
            borderRadius: SanctuaryV3Radii.pillBorder,
            child: LinearProgressIndicator(
              value: plan.progress,
              minHeight: 8,
              backgroundColor: resolvedPalette.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(resolvedPalette.emerald),
            ),
          ),
          const SizedBox(height: SanctuaryV3Space.md),
          Text(
            isArabic
                ? 'الورد المقترح: ${plan.pagesPerDay} صفحة/يوم · ${plan.pagesPerPrayer} صفحات بعد كل صلاة'
                : 'Daily pace: ${plan.pagesPerDay} pages/day · ${plan.pagesPerPrayer} per prayer',
            style: TextStyle(
              fontSize: 12.5,
              color: resolvedPalette.mutedInk,
              height: 1.4,
            ),
          ),
          const SizedBox(height: SanctuaryV3Space.md),
          FilledButton.icon(
            onPressed: plan.isCompleted ? null : onLogDailyWird,
            icon: Icon(
              plan.isCompleted ? Icons.check_circle_rounded : Icons.add_task_rounded,
              size: 19,
            ),
            label: Text(
              plan.isCompleted
                  ? (isArabic ? 'اكتملت الختمة بحمد الله' : 'Khatmah completed')
                  : (isArabic
                      ? 'تسجيل ورد اليوم (+${plan.pagesPerDay} صفحة)'
                      : 'Log today\'s wird (+${plan.pagesPerDay} pages)'),
            ),
          ),
        ],
      ),
    );
  }
}
