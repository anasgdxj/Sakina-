import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../core/services/prayer_times_service.dart';
import '../../data/offline_corpus.dart';

class PrayerQiblaScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final double deviceAzimuth;
  final bool notificationsEnabled;
  final double latitude;
  final double longitude;
  final String locationLabel;
  final bool isDeviceLocation;
  final String prayerMethodId;
  final List<PrayerTimeSlot> prayerSchedule;
  final VoidCallback onRequestLocation;
  final void Function({
    required double latitude,
    required double longitude,
    required String label,
    required String methodId,
  }) onManualLocationSelected;

  const PrayerQiblaScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.deviceAzimuth,
    required this.notificationsEnabled,
    required this.latitude,
    required this.longitude,
    required this.locationLabel,
    required this.isDeviceLocation,
    required this.prayerMethodId,
    required this.prayerSchedule,
    required this.onRequestLocation,
    required this.onManualLocationSelected,
  });

  @override
  State<PrayerQiblaScreen> createState() => _PrayerQiblaScreenState();
}

class _PrayerQiblaScreenState extends State<PrayerQiblaScreen> {
  int _selectedCityIdx = -1;

  static const _cities = [
    (nameAr: 'مكة المكرمة', nameEn: 'Makkah', lat: 21.4225, lng: 39.8262, method: 'UMM_AL_QURA'),
    (nameAr: 'المدينة المنورة', nameEn: 'Madinah', lat: 24.4672, lng: 39.6112, method: 'UMM_AL_QURA'),
    (nameAr: 'الرياض', nameEn: 'Riyadh', lat: 24.7136, lng: 46.6753, method: 'UMM_AL_QURA'),
    (nameAr: 'القاهرة', nameEn: 'Cairo', lat: 30.0444, lng: 31.2357, method: 'EGYPT'),
    (nameAr: 'إسطنبول', nameEn: 'Istanbul', lat: 41.0082, lng: 28.9784, method: 'DIYANET'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final useDeviceLocation = _selectedCityIdx == -1;
    final city = useDeviceLocation ? null : _cities[_selectedCityIdx];
    final latitude = city?.lat ?? widget.latitude;
    final longitude = city?.lng ?? widget.longitude;
    final methodId = city?.method ?? widget.prayerMethodId;
    final cityName = city == null
        ? widget.locationLabel
        : (widget.isArabic ? city.nameAr : city.nameEn);
    final schedule = useDeviceLocation
        ? widget.prayerSchedule
        : PrayerTimesService.calculate(
            latitude: latitude,
            longitude: longitude,
            date: DateTime.now(),
            methodId: methodId,
          );
    final qiblaBearing = SakeenahOfflineCorpus.qiblaBearing(latitude, longitude);
    final relativeAngle = ((qiblaBearing - widget.deviceAzimuth) + 360) % 360;
    final aligned = relativeAngle <= 6 || relativeAngle >= 354;
    final nextPrayer = PrayerTimesService.nextPrayerForNow(schedule, DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
      children: [
        SwissSectionBar(
          palette: palette,
          indexCode: '03',
          title: widget.isArabic ? 'مرصد المواقيت والقبلة' : 'Observatory & Qibla',
          subtitle: widget.isArabic
              ? 'حساب فلكي دون إنترنت ومستشعر أندرويد الفوري'
              : 'Offline astronomy & live heading sensor',
        ),
        const SizedBox(height: 14),

        // اختيار المدينة
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _cities.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final isCurrentLocation = idx == 0;
              final cityIndex = idx - 1;
              final c = isCurrentLocation ? null : _cities[cityIndex];
              final active = isCurrentLocation
                  ? _selectedCityIdx == -1
                  : cityIndex == _selectedCityIdx;
              return ChoiceChip(
                selected: active,
                selectedColor: palette.celestial,
                backgroundColor: palette.surface,
                side: BorderSide(color: active ? palette.celestial : palette.hairline, width: 0.8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                label: Text(
                  isCurrentLocation
                      ? (widget.isDeviceLocation
                          ? (widget.isArabic ? 'موقعي' : 'My location')
                          : (widget.isArabic ? 'الموقع المرجعي' : 'Reference location'))
                      : (widget.isArabic ? c!.nameAr : c!.nameEn),
                  style: TextStyle(
                    color: active ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                onSelected: (_) {
                  if (isCurrentLocation) {
                    setState(() => _selectedCityIdx = -1);
                  } else {
                    final selectedCity = _cities[cityIndex];
                    setState(() => _selectedCityIdx = cityIndex);
                    widget.onManualLocationSelected(
                      latitude: selectedCity.lat,
                      longitude: selectedCity.lng,
                      label: widget.isArabic ? selectedCity.nameAr : selectedCity.nameEn,
                      methodId: selectedCity.method,
                    );
                  }
                },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () {
              setState(() => _selectedCityIdx = -1);
              widget.onRequestLocation();
            },
            icon: const Icon(Icons.my_location_rounded, size: 16),
            label: Text(widget.isArabic ? 'تحديث موقعي' : 'Refresh my location'),
            style: TextButton.styleFrom(
              foregroundColor: palette.carmine,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // بطاقة الأسطرلاب لاتجاه القبلة
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: aligned ? palette.carmine : palette.hairline,
              width: aligned ? 1.4 : 0.8,
            ),
            gradient: RadialGradient(
              radius: 1.0,
              colors: [
                aligned ? palette.carmine.withValues(alpha: 0.14) : palette.glowCenter,
                palette.surface,
              ],
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SanctuaryPill(
                        palette: palette,
                        label: aligned
                            ? (widget.isArabic ? 'مُتجه نحو القبلة ✓' : 'Aligned to Qibla ✓')
                            : (widget.isArabic ? 'بوصلة الأسطرلاب' : 'Astrolabe Qibla'),
                        accentCarmine: aligned,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        cityName,
                        style: TextStyle(color: palette.ink, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        widget.isArabic
                            ? 'اتجاه الجهاز: ${widget.deviceAzimuth.round()}°'
                            : 'Heading: ${widget.deviceAzimuth.round()}°',
                        style: TextStyle(
                          color: palette.inkMuted,
                          fontSize: 12.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${qiblaBearing.round()}°',
                    style: TextStyle(
                      color: aligned ? palette.carmine : palette.terracotta,
                      fontSize: 48,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 190,
                height: 190,
                child: CustomPaint(
                  painter: _AstronomicalQiblaPainter(
                    angleDegrees: relativeAngle,
                    accentColor: aligned ? palette.carmine : palette.terracotta,
                    ringColor: palette.celestial,
                    tickColor: palette.hairline,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  final ok = await AndroidNativeBridge.schedulePrayerReminders(
                    latitude: latitude,
                    longitude: longitude,
                    methodId: methodId,
                    languageCode: widget.isArabic ? 'ar' : 'en',
                    enabled: widget.notificationsEnabled,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? (widget.isArabic
                                ? 'تمت مزامنة منبهات الصلاة الموثوقة عبر أندرويد'
                                : 'Android prayer reminders synchronized')
                            : (widget.isArabic
                                ? 'يرجى السماح بالإشعارات أولاً من الإعدادات'
                                : 'Please enable notification permission in Settings'),
                      ),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: palette.celestial,
                  foregroundColor: palette.isDark ? palette.canvas : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(widget.isArabic ? 'جدولة منبهات أندرويد' : 'Sync Android Alarms'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // جدول الصلوات السويسري الدقيق
        ...schedule.asMap().entries.map((entry) {
          final idx = entry.key;
          final slot = entry.value;
          final isNext = slot.id == nextPrayer.id;
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
            decoration: BoxDecoration(
              color: isNext ? palette.terracottaSoft : Colors.transparent,
              border: Border(
                bottom: BorderSide(color: palette.hairline, width: 0.7),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    '0${idx + 1}',
                    style: TextStyle(
                      color: isNext ? palette.carmine : palette.inkSubtle,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    widget.isArabic ? slot.nameAr : slot.nameEn,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 17,
                      fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                if (isNext)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: SanctuaryPill(
                      palette: palette,
                      label: widget.isArabic ? 'القادمة' : 'Next',
                      accentCarmine: true,
                    ),
                  ),
                Text(
                  slot.formattedTime,
                  style: TextStyle(
                    color: isNext ? palette.carmine : palette.ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _AstronomicalQiblaPainter extends CustomPainter {
  final double angleDegrees;
  final Color accentColor;
  final Color ringColor;
  final Color tickColor;

  _AstronomicalQiblaPainter({
    required this.angleDegrees,
    required this.accentColor,
    required this.ringColor,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.shortestSide / 2 - 8;

    // درجات الأسطرلاب المحيطية
    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.2;
    for (int deg = 0; deg < 360; deg += 15) {
      final rad = deg * math.pi / 180.0;
      final isCardinal = deg % 90 == 0;
      final inner = outerR - (isCardinal ? 12 : 6);
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(rad), center.dy + inner * math.sin(rad)),
        Offset(center.dx + outerR * math.cos(rad), center.dy + outerR * math.sin(rad)),
        tickPaint,
      );
    }

    // دوائر الأسطرلاب
    canvas.drawCircle(
      center,
      outerR - 14,
      Paint()
        ..color = ringColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      center,
      outerR * 0.45,
      Paint()
        ..color = tickColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // مؤشر الكعبة المتحرك
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleDegrees * math.pi / 180.0);

    final pointer = Path()
      ..moveTo(0, -(outerR - 22))
      ..lineTo(-9, 10)
      ..lineTo(0, 3)
      ..lineTo(9, 10)
      ..close();
    canvas.drawPath(pointer, Paint()..color = accentColor);
    canvas.drawCircle(Offset.zero, 4.5, Paint()..color = ringColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AstronomicalQiblaPainter oldDelegate) =>
      oldDelegate.angleDegrees != angleDegrees ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.ringColor != ringColor;
}
