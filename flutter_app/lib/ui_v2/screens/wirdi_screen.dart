import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/sakinah_v2_controller.dart';
import '../theme/sakinah_tokens.dart';

class WirdiScreen extends StatefulWidget {
  final SakinahV2Controller controller;

  const WirdiScreen({
    super.key,
    required this.controller,
  });

  @override
  State<WirdiScreen> createState() => _WirdiScreenState();
}

class _WirdiScreenState extends State<WirdiScreen> {
  int _heatmapDays = 28;

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = widget.controller.isArabic;
    final c = widget.controller;
    final cycleCount = c.tasbihCount % 33;
    final cycleTarget = 33;
    final tasbihProgress = (cycleCount == 0 && c.tasbihCount > 0)
        ? 1.0
        : (cycleCount / cycleTarget).clamp(0.0, 1.0);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'وِردي' : 'Wirdi',
                    style: SakinahType.ui(
                      size: 30,
                      weight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  Text(
                    isAr ? 'مركز الإيقاع اليومي' : 'Daily Spiritual Rhythm',
                    style: SakinahType.ui(
                      size: 13,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // 1. Sakinah Daily Ring (CustomPainter)
              SakinahSurface(
                radius: 22,
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: CustomPaint(
                        painter: _SakinahRingPainter(
                          adhkar: c.adhkarRingProgress,
                          reading: c.readingRingProgress,
                          tasbih: c.tasbihRingProgress,
                          trackColor: palette.arcTrack,
                          accentColor: palette.accent,
                          successColor: palette.success,
                          secondaryColor: palette.textSecondary,
                        ),
                        child: Center(
                          child: Text(
                            '${(c.combinedSakinahRing * 100).round()}%',
                            style: SakinahType.numeric(
                              size: 20,
                              weight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'حلقة السكينة اليومية' : 'Daily Sakinah Ring',
                            style: SakinahType.ui(
                              size: 16,
                              weight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _RingMetricRow(
                            label: isAr ? 'الأذكار' : 'Adhkar',
                            value: '${(c.adhkarRingProgress * 100).round()}%',
                            dotColor: palette.accent,
                          ),
                          const SizedBox(height: 6),
                          _RingMetricRow(
                            label: isAr ? 'القراءة' : 'Reading',
                            value: '${(c.readingRingProgress * 100).round()}%',
                            dotColor: palette.success,
                          ),
                          const SizedBox(height: 6),
                          _RingMetricRow(
                            label: isAr ? 'التسبيح' : 'Tasbih',
                            value: '${c.tasbihCount}',
                            dotColor: palette.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Guilt-free Flexible Khatma
              SakinahSurface(
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(CupertinoIcons.book_circle, size: 20, color: palette.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isAr ? 'الختمة المرنة بلا ذنب' : 'Guilt-Free Flexible Khatma',
                            style: SakinahType.ui(
                              size: 16,
                              weight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${c.khatmaPage}/${SakinahV2Controller.totalMushafPages}',
                          style: SakinahType.numeric(
                            size: 13,
                            weight: FontWeight.w700,
                            color: palette.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isAr
                          ? 'وِردك الموزّع لليوم: ${c.recommendedDailyPages} صفحات · يُعاد توزيع الصفحات تلقائياً عند انشغالك.'
                          : 'Today\'s redistributed goal: ${c.recommendedDailyPages} pages · Auto-adjusts if you miss a day.',
                      style: SakinahType.numeric(
                        size: 13,
                        weight: FontWeight.w500,
                        color: palette.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isAr ? 'هدف القراءة اليومي' : 'Daily reading target',
                            style: SakinahType.ui(
                              size: 13,
                              weight: FontWeight.w600,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        _GoalStepButton(
                          icon: CupertinoIcons.minus,
                          enabled: c.dailyGoalPages > 1,
                          onTap: () => c.setDailyGoalPages(c.dailyGoalPages - 1),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            isAr ? '${c.dailyGoalPages} صفحات' : '${c.dailyGoalPages} pages',
                            style: SakinahType.numeric(
                              size: 13,
                              weight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        _GoalStepButton(
                          icon: CupertinoIcons.plus,
                          enabled: c.dailyGoalPages < 40,
                          onTap: () => c.setDailyGoalPages(c.dailyGoalPages + 1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: c.khatmaProgress,
                        minHeight: 5,
                        backgroundColor: palette.arcTrack,
                        valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SakinahPressScale(
                            onTap: () => c.updateKhatmaPage(c.khatmaPage + 1),
                            child: Container(
                              height: 40,
                              decoration: BoxDecoration(
                                color: palette.accentSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                isAr ? '+ صفحة مقروءة' : '+1 Page Read',
                                style: SakinahType.ui(
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SakinahPressScale(
                            onTap: c.toggleKhatmaEased,
                            child: Container(
                              height: 40,
                              decoration: BoxDecoration(
                                color: c.khatmaEased
                                    ? palette.accent
                                    : palette.surfaceSecondary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                isAr ? 'تخفيف الوِرد' : 'Ease Goal',
                                style: SakinahType.ui(
                                  size: 13,
                                  weight: FontWeight.w600,
                                  color: c.khatmaEased
                                      ? (palette.isDark
                                          ? const Color(0xFF0C0D10)
                                          : Colors.white)
                                      : palette.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Interactive Tasbih with CustomPainter progress ring
              SakinahSurface(
                radius: 22,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          isAr ? 'المسبحة التفاعلية' : 'Interactive Tasbih',
                          style: SakinahType.ui(
                            size: 16,
                            weight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        SakinahPressScale(
                          onTap: c.resetTasbih,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.arrow_counterclockwise,
                                size: 15,
                                color: palette.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isAr ? 'تصفير' : 'Reset',
                                style: SakinahType.ui(
                                  size: 12.5,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SakinahPressScale(
                      enableHaptic: false, // Controller emits tailored 33/99 haptics
                      onTap: c.incrementTasbih,
                      child: SizedBox(
                        width: 156,
                        height: 156,
                        child: CustomPaint(
                          painter: _TasbihArcPainter(
                            progress: tasbihProgress,
                            trackColor: palette.arcTrack,
                            fillColor: palette.accent,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${c.tasbihCount}',
                                  style: SakinahType.numeric(
                                    size: 36,
                                    weight: FontWeight.w800,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                Text(
                                  '$cycleCount / 33',
                                  style: SakinahType.numeric(
                                    size: 12.5,
                                    weight: FontWeight.w600,
                                    color: palette.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isAr
                          ? 'اضغط داخل الحلقة للتسبيح · تنبيه لمسي عند 33 و 99'
                          : 'Tap inside the ring · Haptic milestone at 33 & 99',
                      style: SakinahType.ui(
                        size: 12,
                        color: palette.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. Silent Impact Dot Heatmap (28 - 90 days)
              SakinahSurface(
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          isAr ? 'خريطة الأثر الصامتة' : 'Silent Impact Map',
                          style: SakinahType.ui(
                            size: 15.5,
                            weight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        SakinahPressScale(
                          onTap: () => setState(
                            () => _heatmapDays = _heatmapDays == 28 ? 90 : 28,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: palette.surfaceSecondary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isAr ? '$_heatmapDays يوماً' : '${_heatmapDays}d',
                              style: SakinahType.numeric(
                                size: 12,
                                weight: FontWeight.w600,
                                color: palette.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ImpactDotGrid(
                      days: _heatmapDays,
                      now: c.now,
                      activity: c.activityDays,
                      activeColor: palette.accent,
                      inactiveColor: palette.arcTrack,
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _GoalStepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _GoalStepButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return SakinahPressScale(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: enabled ? palette.surfaceSecondary : palette.background,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: palette.border),
        ),
        child: Icon(
          icon,
          size: 15,
          color: enabled ? palette.textPrimary : palette.textTertiary,
        ),
      ),
    );
  }
}

class _RingMetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color dotColor;

  const _RingMetricRow({
    required this.label,
    required this.value,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: SakinahType.ui(size: 13, color: palette.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: SakinahType.numeric(
            size: 13,
            weight: FontWeight.w700,
            color: palette.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _SakinahRingPainter extends CustomPainter {
  final double adhkar;
  final double reading;
  final double tasbih;
  final Color trackColor;
  final Color accentColor;
  final Color successColor;
  final Color secondaryColor;

  _SakinahRingPainter({
    required this.adhkar,
    required this.reading,
    required this.tasbih,
    required this.trackColor,
    required this.accentColor,
    required this.successColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    _drawRing(canvas, center, size.width * 0.45, 7, adhkar, accentColor);
    _drawRing(canvas, center, size.width * 0.35, 7, reading, successColor);
    _drawRing(canvas, center, size.width * 0.25, 6, tasbih, secondaryColor);
  }

  void _drawRing(
    Canvas canvas,
    Offset center,
    double radius,
    double stroke,
    double progress,
    Color color,
  ) {
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, track);

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep <= 0.01) return;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _SakinahRingPainter old) =>
      old.adhkar != adhkar || old.reading != reading || old.tasbih != tasbih;
}

class _TasbihArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color fillColor;

  _TasbihArcPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    canvas.drawCircle(center, radius, track);

    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _TasbihArcPainter old) =>
      old.progress != progress || old.fillColor != fillColor;
}

class _ImpactDotGrid extends StatelessWidget {
  final int days;
  final DateTime now;
  final Map<String, int> activity;
  final Color activeColor;
  final Color inactiveColor;

  const _ImpactDotGrid({
    required this.days,
    required this.now,
    required this.activity,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    final dots = <Widget>[];
    final today = DateTime(now.year, now.month, now.day);
    for (int i = days - 1; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final key =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final count = activity[key] ?? 0;
      final color = count == 0
          ? inactiveColor
          : count < 3
              ? activeColor.withValues(alpha: 0.45)
              : activeColor;
      dots.add(
        Container(
          width: days > 35 ? 9 : 14,
          height: days > 35 ? 9 : 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );
    }

    return Wrap(
      spacing: days > 35 ? 5 : 8,
      runSpacing: days > 35 ? 5 : 8,
      children: dots,
    );
  }
}
