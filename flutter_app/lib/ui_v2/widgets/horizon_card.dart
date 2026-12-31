import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/offline_corpus.dart';
import '../services/ramadan_countdown_service.dart';
import '../theme/sakinah_tokens.dart';

class HorizonCard extends StatelessWidget {
  final PrayerTimeSlot nextPrayer;
  final int minutesRemaining;
  final double progress;
  final List<PrayerTimeSlot> schedule;
  final RamadanCountdownInfo ramadanInfo;
  final String locationLabel;
  final String languageCode;
  final DateTime now;
  final VoidCallback? onTapLocation;

  const HorizonCard({
    super.key,
    required this.nextPrayer,
    required this.minutesRemaining,
    required this.progress,
    required this.schedule,
    required this.ramadanInfo,
    required this.locationLabel,
    required this.languageCode,
    required this.now,
    this.onTapLocation,
  });

  String _formatCountdown(int mins) {
    final h = mins ~/ 60;
    final m = mins % 60;
    if (h == 0) {
      return switch (languageCode) {
        'en' => '${m}m',
        'tr' => '${m}dk',
        _ => '$m د',
      };
    }
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = languageCode == 'ar';
    final prayerName = isAr ? nextPrayer.nameAr : nextPrayer.nameEn;

    return SakinahSurface(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      palette.isMishkat
                          ? (isAr ? 'مِشْكَاة · قيام الليل' : 'Mishkat · Night Vigil')
                          : (isAr ? 'الصلاة القادمة' : 'Next Prayer'),
                      style: SakinahType.ui(
                        size: 12,
                        weight: FontWeight.w600,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            prayerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SakinahType.ui(
                              size: 26,
                              weight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          nextPrayer.formattedTime,
                          style: SakinahType.numeric(
                            size: 16,
                            weight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: palette.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isAr ? 'المتبقي' : 'In',
                      style: SakinahType.ui(
                        size: 11,
                        weight: FontWeight.w600,
                        color: palette.textSecondary,
                      ),
                    ),
                    Text(
                      _formatCountdown(minutesRemaining),
                      style: SakinahType.numeric(
                        size: 18,
                        weight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 64,
            child: CustomPaint(
              painter: _HorizonArcPainter(
                progress: palette.isMishkat ? _nightArcProgress(now, schedule) : progress,
                trackColor: palette.arcTrack,
                fillColor: palette.arcFill,
                dotColor: palette.accent,
                textColor: palette.textTertiary,
                isMishkat: palette.isMishkat,
              ),
            ),
          ),
          if (palette.isMishkat) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ArcLabel(isAr ? 'العشاء' : 'Isha', palette),
                _ArcLabel(isAr ? 'الثلث الأخير' : 'Last Third', palette),
                _ArcLabel(isAr ? 'السحور' : 'Suhoor', palette),
                _ArcLabel(isAr ? 'الفجر' : 'Fajr', palette),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 0.6, color: palette.divider),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                CupertinoIcons.moon_stars,
                size: 14,
                color: palette.accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ramadanInfo.label(languageCode: languageCode),
                  style: SakinahType.numeric(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (onTapLocation != null)
                SakinahPressScale(
                  onTap: onTapLocation,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 112),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.location,
                          size: 13,
                          color: palette.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            locationLabel.split('·').first.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SakinahType.ui(
                              size: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static double _nightArcProgress(DateTime now, List<PrayerTimeSlot> schedule) {
    final isha = schedule.firstWhere(
      (p) => p.id == 'ISHA',
      orElse: () => schedule.last,
    );
    final fajr = schedule.firstWhere(
      (p) => p.id == 'FAJR',
      orElse: () => schedule.first,
    );
    final nowMin = now.hour * 60 + now.minute;
    final start = isha.minutesOfDay;
    final end = fajr.minutesOfDay + 1440;
    final current = nowMin < fajr.minutesOfDay ? nowMin + 1440 : nowMin;
    if (current <= start) return 0.0;
    if (current >= end) return 1.0;
    return ((current - start) / (end - start)).clamp(0.0, 1.0);
  }
}

class _ArcLabel extends StatelessWidget {
  final String text;
  final SakinahPalette palette;
  const _ArcLabel(this.text, this.palette);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: SakinahType.ui(
        size: 11,
        weight: FontWeight.w500,
        color: palette.textSecondary,
      ),
    );
  }
}

class _HorizonArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color fillColor;
  final Color dotColor;
  final Color textColor;
  final bool isMishkat;

  _HorizonArcPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
    required this.dotColor,
    required this.textColor,
    required this.isMishkat,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = progress.clamp(0.0, 1.0);
    final startX = 12.0;
    final endX = size.width - 12.0;
    final baseY = size.height - 10.0;
    final amplitude = size.height - 22.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    final fullPath = Path();
    final activePath = Path();
    const steps = 60;
    Offset marker = Offset(startX, baseY);

    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = startX + (endX - startX) * t;
      final y = baseY - math.sin(t * math.pi) * amplitude;
      if (i == 0) {
        fullPath.moveTo(x, y);
        activePath.moveTo(x, y);
      } else {
        fullPath.lineTo(x, y);
        if (t <= clamped) {
          activePath.lineTo(x, y);
          marker = Offset(x, y);
        }
      }
    }

    canvas.drawPath(fullPath, trackPaint);
    canvas.drawPath(activePath, fillPaint);

    // Subtle horizon baseline
    final linePaint = Paint()
      ..color = trackColor
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(startX, baseY), Offset(endX, baseY), linePaint);

    // Mishkat milestone ticks (Isha, Last Third, Suhoor, Fajr)
    if (isMishkat) {
      final tickPaint = Paint()
        ..color = textColor.withValues(alpha: 0.65)
        ..style = PaintingStyle.fill;
      for (final t in const [0.0, 0.55, 0.82, 1.0]) {
        final tx = startX + (endX - startX) * t;
        final ty = baseY - math.sin(t * math.pi) * amplitude;
        canvas.drawCircle(Offset(tx, ty), 2.5, tickPaint);
      }
    }

    // Active indicator dot (no glow/halo in light/dark)
    final dotFill = Paint()..color = dotColor;
    canvas.drawCircle(marker, 5.0, dotFill);
  }

  @override
  bool shouldRepaint(covariant _HorizonArcPainter old) {
    return old.progress != progress ||
        old.trackColor != trackColor ||
        old.fillColor != fillColor ||
        old.isMishkat != isMishkat;
  }
}
