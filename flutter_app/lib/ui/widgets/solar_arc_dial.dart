import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../data/offline_corpus.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';

/// القوس الفلكي التفاعلي (من اتجاه المرصد الفلكي) مدمجاً بالأرقام السويسرية الضخمة:
/// يعرض مدار اليوم بين الصلوات الخمس، ويتيح لمس أي صلاة لاستعراض توقيتها لحظياً.
class SolarArcDial extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final List<PrayerTimeSlot> schedule;
  final PrayerTimeSlot nextPrayer;
  final VoidCallback onOpenPrayerTab;

  const SolarArcDial({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.schedule,
    required this.nextPrayer,
    required this.onOpenPrayerTab,
  });

  @override
  State<SolarArcDial> createState() => _SolarArcDialState();
}

class _SolarArcDialState extends State<SolarArcDial> {
  String? _inspectedId;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final prayersOnly = widget.schedule.where((p) => p.id != 'SUNRISE').toList();
    final activeSlot = prayersOnly.firstWhere(
      (p) => p.id == (_inspectedId ?? widget.nextPrayer.id),
      orElse: () => widget.nextPrayer,
    );

    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final startMin = prayersOnly.first.minutesOfDay.toDouble();
    final endMin = prayersOnly.last.minutesOfDay.toDouble();
    final dayProgress = ((nowMin - startMin) / (endMin - startMin)).clamp(0.0, 1.0);

    final remainingMinutes = (activeSlot.minutesOfDay - nowMin + 1440) % 1440;
    final remH = remainingMinutes ~/ 60;
    final remM = remainingMinutes % 60;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.hairline, width: 0.8),
        gradient: RadialGradient(
          center: const Alignment(0, -0.35),
          radius: 1.15,
          colors: [palette.glowCenter, palette.surface],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        children: [
          // صف سويسري علوي: الرقم الفلكي والوقت المتبقي
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SanctuaryPill(
                      palette: palette,
                      label: widget.isArabic
                          ? (_inspectedId == null ? 'المرصد الزمني • الصلاة القادمة' : 'معاينة التوقيت')
                          : (_inspectedId == null ? 'Chrono Dial • Next Prayer' : 'Preview Slot'),
                      icon: Icons.wb_twilight_rounded,
                      accentCarmine: _inspectedId == null,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.isArabic ? activeSlot.nameAr : activeSlot.nameEn,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.isArabic
                          ? 'متبقي $remH س $remM د'
                          : 'In ${remH}h ${remM}m',
                      style: TextStyle(
                        color: palette.inkMuted,
                        fontSize: 13,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    activeSlot.formattedTime,
                    style: TextStyle(
                      color: palette.terracotta,
                      fontSize: 42,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: widget.onOpenPrayerTab,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.isArabic ? 'القبلة والمواقيت' : 'Qibla & Timings',
                            style: TextStyle(
                              color: palette.celestial,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.explore_outlined, size: 15, color: palette.celestial),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // القوس الفلكي المرسوم بـ CustomPaint
          SizedBox(
            height: 92,
            width: double.infinity,
            child: CustomPaint(
              painter: _SolarArcPainter(
                palette: palette,
                dayProgress: dayProgress,
                prayers: prayersOnly,
                selectedId: activeSlot.id,
              ),
            ),
          ),

          // محطات الصلوات الخمس التفاعلية أسفل القوس
          Row(
            children: prayersOnly.map((slot) {
              final isSelected = slot.id == activeSlot.id;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _inspectedId = slot.id),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected ? palette.carmine : palette.hairline,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          widget.isArabic ? slot.nameAr : slot.nameEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected ? palette.ink : palette.inkSubtle,
                            fontSize: 11.5,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                        Text(
                          slot.formattedTime,
                          style: TextStyle(
                            color: isSelected ? palette.terracotta : palette.inkMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SolarArcPainter extends CustomPainter {
  final SakeenahSanctuaryPalette palette;
  final double dayProgress;
  final List<PrayerTimeSlot> prayers;
  final String selectedId;

  _SolarArcPainter({
    required this.palette,
    required this.dayProgress,
    required this.prayers,
    required this.selectedId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height + 18);
    final radius = math.min(size.width * 0.45, size.height + 6);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // مسار القوس الكامل
    final trackPaint = Paint()
      ..color = palette.hairline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi * 1.08, math.pi * 0.84, false, trackPaint);

    // المسار المنقضي باللون التراكوتا
    final progressPaint = Paint()
      ..color = palette.terracotta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      math.pi * 1.08,
      math.pi * 0.84 * dayProgress,
      false,
      progressPaint,
    );

    // علامات الصلوات الخمس على القوس
    final startMin = prayers.first.minutesOfDay.toDouble();
    final spanMin = math.max(1.0, (prayers.last.minutesOfDay - startMin));

    for (final p in prayers) {
      final frac = ((p.minutesOfDay - startMin) / spanMin).clamp(0.0, 1.0);
      final angle = math.pi * (1.08 + 0.84 * frac);
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      final active = p.id == selectedId;
      canvas.drawCircle(
        pt,
        active ? 5.2 : 3.2,
        Paint()..color = active ? palette.carmine : palette.inkSubtle,
      );
    }

    // مؤشر الشمس / الزمن الحالي
    final sunAngle = math.pi * (1.08 + 0.84 * dayProgress);
    final sunPt = Offset(
      center.dx + radius * math.cos(sunAngle),
      center.dy + radius * math.sin(sunAngle),
    );
    canvas.drawCircle(
      sunPt,
      9,
      Paint()..color = palette.terracotta.withValues(alpha: 0.22),
    );
    canvas.drawCircle(sunPt, 4.5, Paint()..color = palette.terracotta);
  }

  @override
  bool shouldRepaint(covariant _SolarArcPainter oldDelegate) =>
      oldDelegate.dayProgress != dayProgress ||
      oldDelegate.selectedId != selectedId ||
      oldDelegate.palette != palette;
}
