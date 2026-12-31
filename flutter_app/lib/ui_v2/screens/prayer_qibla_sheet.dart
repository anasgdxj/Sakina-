import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/offline_corpus.dart';
import '../services/sakinah_v2_controller.dart';
import '../theme/sakinah_tokens.dart';

class PrayerQiblaSheet extends StatelessWidget {
  final SakinahV2Controller controller;

  const PrayerQiblaSheet({super.key, required this.controller});

  static Future<void> show(
    BuildContext context, {
    required SakinahV2Controller controller,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AnimatedBuilder(
        animation: controller,
        builder: (_, __) => PrayerQiblaSheet(controller: controller),
      ),
    );
  }

  static const _cities = [
    (nameAr: 'مكة المكرمة', nameEn: 'Makkah', lat: 21.4225, lng: 39.8262, method: 'UMM_AL_QURA'),
    (nameAr: 'المدينة المنورة', nameEn: 'Madinah', lat: 24.4672, lng: 39.6112, method: 'UMM_AL_QURA'),
    (nameAr: 'الرياض', nameEn: 'Riyadh', lat: 24.7136, lng: 46.6753, method: 'UMM_AL_QURA'),
    (nameAr: 'القاهرة', nameEn: 'Cairo', lat: 30.0444, lng: 31.2357, method: 'EGYPT'),
    (nameAr: 'إسطنبول', nameEn: 'Istanbul', lat: 41.0082, lng: 28.9784, method: 'DIYANET'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = controller.isArabic;
    final bearing = SakeenahOfflineCorpus.qiblaBearing(
      controller.latitude,
      controller.longitude,
    );
    final relativeAngle = (bearing - controller.qiblaAzimuth) * math.pi / 180.0;

    return Padding(
      padding: EdgeInsets.only(
        top: 48,
        left: 16,
        right: 16,
        bottom: MediaQuery.viewPaddingOf(context).bottom + 16,
      ),
      child: SakinahSurface(
        radius: 24,
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    isAr ? 'المواقيت والقبلة' : 'Prayer Times & Qibla',
                    style: SakinahType.ui(
                      size: 17,
                      weight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  SakinahPressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 22,
                      color: palette.textTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // City & GPS pills
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    SakinahPressScale(
                      onTap: () => controller.refreshLocation(requestPermission: true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: controller.isDeviceLocation
                              ? palette.accent
                              : palette.surfaceSecondary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.location_fill,
                              size: 13,
                              color: controller.isDeviceLocation
                                  ? (palette.isDark ? const Color(0xFF0C0D10) : Colors.white)
                                  : palette.textPrimary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              controller.isLocating
                                  ? (isAr ? 'تحديد...' : 'Locating...')
                                  : (isAr ? 'موقعي' : 'GPS'),
                              style: SakinahType.ui(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: controller.isDeviceLocation
                                    ? (palette.isDark ? const Color(0xFF0C0D10) : Colors.white)
                                    : palette.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    for (final c in _cities) ...[
                      SakinahPressScale(
                        onTap: () => controller.selectManualLocation(
                          latitude: c.lat,
                          longitude: c.lng,
                          label: isAr ? c.nameAr : c.nameEn,
                          methodId: c.method,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: palette.surfaceSecondary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            isAr ? c.nameAr : c.nameEn,
                            style: SakinahType.ui(
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Qibla compass dial
              Center(
                child: SizedBox(
                  width: 130,
                  height: 130,
                  child: CustomPaint(
                    painter: _QiblaDialPainter(
                      angleRad: relativeAngle,
                      trackColor: palette.arcTrack,
                      accentColor: palette.accent,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${bearing.round()}°',
                            style: SakinahType.numeric(
                              size: 18,
                              weight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            isAr ? 'القبلة' : 'Qibla',
                            style: SakinahType.ui(
                              size: 11.5,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Prayer schedule list
              SakinahInsetGroup(
                children: [
                  for (final slot in controller.prayerSchedule)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Text(
                            isAr ? slot.nameAr : slot.nameEn,
                            style: SakinahType.ui(
                              size: 14.5,
                              weight: slot.id == controller.nextPrayer.id
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: slot.id == controller.nextPrayer.id
                                  ? palette.accent
                                  : palette.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            slot.formattedTime,
                            style: SakinahType.numeric(
                              size: 14.5,
                              weight: FontWeight.w600,
                              color: slot.id == controller.nextPrayer.id
                                  ? palette.accent
                                  : palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  final double angleRad;
  final Color trackColor;
  final Color accentColor;

  _QiblaDialPainter({
    required this.angleRad,
    required this.trackColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final ring = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, ring);

    final tip = Offset(
      center.dx + math.sin(angleRad) * (radius - 6),
      center.dy - math.cos(angleRad) * (radius - 6),
    );
    final needle = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(tip, 6.0, needle);
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter old) =>
      old.angleRad != angleRad || old.accentColor != accentColor;
}
