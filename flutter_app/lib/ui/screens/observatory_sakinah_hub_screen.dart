import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../widgets/sanctuary_dock_clearance.dart';

class ObservatorySakinahHubScreen extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final int tasbihCount;
  final VoidCallback onOpenPrayer;
  final VoidCallback onOpenAdhkar;
  final VoidCallback onOpenMore;
  final VoidCallback onOpenSettings;
  final List<PrayerTimeSlot> prayerSchedule;
  final int timeZoneOffsetMinutes;

  const ObservatorySakinahHubScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.tasbihCount,
    required this.onOpenPrayer,
    required this.onOpenAdhkar,
    required this.onOpenMore,
    required this.onOpenSettings,
    this.prayerSchedule = const [],
    this.timeZoneOffsetMinutes = 0,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: sanctuaryScreenListPadding(context, horizontal: 23, top: 18),
      children: [
        SwissSectionBar(
          palette: palette,
          indexCode: '03',
          title: isArabic ? 'المرصد والسكينة' : 'Observatory & Stillness',
          subtitle: isArabic
              ? 'الصلاة والقبلة والذكر وما يعين على حضور القلب'
              : 'Prayer, Qibla, remembrance and tools for mindful practice',
        ),
        const SizedBox(height: 18),
        if (prayerSchedule.isNotEmpty) ...[
          _buildPrayerStrip(),
          const SizedBox(height: 18),
        ],
        Text(
          isArabic ? 'مساراتك اليومية' : 'Your daily paths',
          style: TextStyle(
            color: palette.ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        _HubEntry(
          palette: palette,
          icon: Icons.explore_outlined,
          title: isArabic ? 'مواقيت الصلاة والقبلة' : 'Prayer times & Qibla',
          description: isArabic
              ? 'مواقيت مدينتك، اختيار طريقة الحساب، واتجاه القبلة'
              : 'Local prayer times, calculation method and Qibla direction',
          trailing: isArabic ? 'المرصد' : 'Observatory',
          onTap: onOpenPrayer,
        ),
        SwissHairline(palette: palette, margin: const EdgeInsets.symmetric(vertical: 4)),
        _HubEntry(
          palette: palette,
          icon: Icons.blur_circular_outlined,
          title: isArabic ? 'مرافق الحال والأذكار' : 'Remembrance & Tasbih',
          description: isArabic
              ? 'الأذكار اليومية والمسبحة اللمسية'
              : 'Daily adhkar and the tactile tasbih',
          trailing: tasbihCount > 0
              ? (isArabic ? 'اليوم: ${_arabicNumber(tasbihCount)}' : 'Today: $tasbihCount')
              : (isArabic ? 'الأذكار' : 'Adhkar'),
          onTap: onOpenAdhkar,
        ),
        SwissHairline(palette: palette, margin: const EdgeInsets.symmetric(vertical: 4)),
        _HubEntry(
          palette: palette,
          icon: Icons.auto_awesome_outlined,
          title: isArabic ? 'مساحة الأدوات والميزات' : 'Tools & features',
          description: isArabic
              ? 'المساعد، العادات، البطاقات، ومزايا السكينة بلس'
              : 'Assistant, habits, share cards and Sakeenah Plus features',
          trailing: isArabic ? 'استكشاف' : 'Explore',
          onTap: onOpenMore,
        ),
        SwissHairline(palette: palette, margin: const EdgeInsets.symmetric(vertical: 4)),
        _HubEntry(
          palette: palette,
          icon: Icons.tune_rounded,
          title: isArabic ? 'الحساب والبيانات والتحديث' : 'Account, data & updates',
          description: isArabic
              ? 'تسجيل Google، حفظ بياناتك، وفحص تحديث التطبيق'
              : 'Google sign-in, data backup and app updates',
          trailing: isArabic ? 'الإعدادات' : 'Settings',
          onTap: onOpenSettings,
        ),
        const SizedBox(height: 28),
        Center(
          child: Text(
            isArabic
                ? 'ثلاثة عوالم، ومساحة واحدة تجمع يومك وقراءتك وسكينتك.'
                : 'Three worlds bringing together your day, reading and stillness.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.inkSubtle,
              fontSize: 11.5,
              height: 1.7,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrayerStrip() {
    final utcNow = DateTime.now().toUtc();
    final nowMinutes = (utcNow.hour * 60 + utcNow.minute + timeZoneOffsetMinutes) % 1440;
    final slots = prayerSchedule.where((slot) => slot.id.toUpperCase() != 'SUNRISE').toList();
    var nextIndex = slots.indexWhere((slot) => slot.minutesOfDay > nowMinutes);
    if (nextIndex < 0) nextIndex = 0; // after Isha: Fajr is next
    return InkWell(
      onTap: onOpenPrayer,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.hairline, width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                isArabic ? 'مواقيت اليوم' : "Today's prayer times",
                style: TextStyle(color: palette.inkMuted, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < slots.length; i++)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: i == nextIndex ? palette.terracottaSoft : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: i == nextIndex ? palette.terracotta : Colors.transparent, width: 0.9),
                      ),
                      child: Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              isArabic ? slots[i].nameAr : slots[i].nameEn,
                              style: TextStyle(color: palette.inkMuted, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              slots[i].formattedTime,
                              style: TextStyle(
                                color: i == nextIndex ? palette.carmine : palette.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [FontFeature.tabularFigures()],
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
      ),
    );
  }

  String _arabicNumber(int value) {
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    return value.toString().split('').map((character) {
      final index = western.indexOf(character);
      return index < 0 ? character : eastern[index];
    }).join();
  }
}

class _HubEntry extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final IconData icon;
  final String title;
  final String description;
  final String trailing;
  final VoidCallback onTap;

  const _HubEntry({
    required this.palette,
    required this.icon,
    required this.title,
    required this.description,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: palette.terracottaSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: palette.terracotta, size: 20),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 13.2,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.inkMuted,
                      fontSize: 11.2,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              trailing,
              style: TextStyle(
                color: palette.carmine,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: palette.inkSubtle,
            ),
          ],
        ),
      ),
    );
  }
}
