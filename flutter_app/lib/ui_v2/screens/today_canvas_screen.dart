import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/offline_corpus.dart';
import '../services/sakinah_v2_controller.dart';
import '../theme/sakinah_tokens.dart';
import '../widgets/horizon_card.dart';
import '../widgets/share_ayah_sheet.dart';

class TodayCanvasScreen extends StatelessWidget {
  final SakinahV2Controller controller;
  final VoidCallback onOpenMoment;
  final VoidCallback onOpenMushaf;
  final VoidCallback onOpenWirdi;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenPrayerQibla;

  const TodayCanvasScreen({
    super.key,
    required this.controller,
    required this.onOpenMoment,
    required this.onOpenMushaf,
    required this.onOpenWirdi,
    required this.onOpenSettings,
    required this.onOpenPrayerQibla,
  });

  ({OfflineSurah surah, OfflineAyah ayah}) _ayahOfTheDay(
    DateTime now,
    List<OfflineSurah> surahs,
  ) {
    final all = <({OfflineSurah surah, OfflineAyah ayah})>[];
    for (final s in surahs) {
      for (final a in s.ayahs) {
        if (s.number == 1 && a.ayahNumber == 1) continue;
        all.add((surah: s, ayah: a));
      }
    }
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    return all[dayOfYear % all.length];
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = controller.isArabic;
    final currentSurah = controller.surahs.firstWhere(
      (s) => s.number == controller.selectedSurahNumber,
      orElse: () => controller.surahs.first,
    );
    final daily = _ayahOfTheDay(controller.now, controller.surahs);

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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'اليوم' : 'Today',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: SakinahType.ui(
                            size: 30,
                            weight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        Text(
                          isAr ? 'سَكِينَة · حضور يومي هادئ' : 'Sakinah · Daily Sanctuary',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: SakinahType.ui(
                            size: 13,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SakinahPressScale(
                    onTap: onOpenSettings,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.border),
                      ),
                      child: Icon(
                        CupertinoIcons.person_crop_circle,
                        size: 22,
                        color: palette.textPrimary,
                      ),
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
              HorizonCard(
                nextPrayer: controller.nextPrayer,
                minutesRemaining: controller.minutesUntilNextPrayer,
                progress: controller.prayerArcProgress,
                schedule: controller.prayerSchedule,
                ramadanInfo: controller.ramadanInfo,
                locationLabel: controller.locationLabel,
                languageCode: controller.lang,
                now: controller.now,
                onTapLocation: onOpenPrayerQibla,
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _QuickActionChip(
                      icon: CupertinoIcons.wind,
                      label: isAr ? 'لحظة سَكِينَة' : 'Sakinah Moment',
                      onTap: onOpenMoment,
                    ),
                    const SizedBox(width: 8),
                    _QuickActionChip(
                      icon: CupertinoIcons.book,
                      label: isAr ? 'تابع القراءة' : 'Continue Reading',
                      onTap: onOpenMushaf,
                    ),
                    const SizedBox(width: 8),
                    _QuickActionChip(
                      icon: CupertinoIcons.circle,
                      label: isAr
                          ? 'تسبيح سريع (${controller.tasbihCount})'
                          : 'Quick Tasbih (${controller.tasbihCount})',
                      onTap: controller.incrementTasbih,
                    ),
                    const SizedBox(width: 8),
                    _QuickActionChip(
                      customLeading: SakinahMonolineCrescent(
                        size: 16,
                        color: controller.mishkatEnabled
                            ? palette.accent
                            : palette.textPrimary,
                      ),
                      label: isAr ? 'مِشْكَاة' : 'Mishkat',
                      active: controller.mishkatEnabled,
                      onTap: () => controller
                          .setMishkatEnabled(!controller.mishkatEnabled),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Apple Books-style Khatma continuation card
              SakinahSurface(
                radius: 20,
                padding: const EdgeInsets.all(18),
                onTap: onOpenMushaf,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 54,
                          decoration: BoxDecoration(
                            color: palette.accentSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: palette.border),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            CupertinoIcons.book_fill,
                            size: 20,
                            color: palette.accent,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr ? 'متابعة الختمة' : 'Continue Khatma',
                                style: SakinahType.ui(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: palette.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAr
                                    ? 'سورة ${currentSurah.nameAr}'
                                    : 'Surah ${currentSurah.nameEn}',
                                style: SakinahType.ui(
                                  size: 18,
                                  weight: FontWeight.w700,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAr
                                    ? 'صفحة ${controller.khatmaPage} من ${SakinahV2Controller.totalMushafPages} · وِرد اليوم ${controller.recommendedDailyPages} صفحات'
                                    : 'Page ${controller.khatmaPage} of ${SakinahV2Controller.totalMushafPages} · Daily ${controller.recommendedDailyPages}p',
                                style: SakinahType.numeric(
                                  size: 12.5,
                                  weight: FontWeight.w500,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          CupertinoIcons.chevron_forward,
                          size: 18,
                          color: palette.textTertiary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: controller.khatmaProgress,
                        minHeight: 4,
                        backgroundColor: palette.arcTrack,
                        valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Ayah of the Day card
              SakinahSurface(
                radius: 20,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          isAr ? 'آية اليوم' : 'Ayah of the Day',
                          style: SakinahType.ui(
                            size: 13,
                            weight: FontWeight.w700,
                            color: palette.accent,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${daily.surah.nameAr} · ${daily.ayah.ayahNumber}',
                          style: SakinahType.numeric(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '﴿ ${daily.ayah.uthmaniText} ﴾',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: SakinahType.quran(
                        size: 24,
                        color: palette.textPrimary,
                        height: 2.05,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isAr ? daily.ayah.tafsirAr : daily.ayah.translationEn,
                      style: SakinahType.ui(
                        size: 13.5,
                        color: palette.textSecondary,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _CardActionButton(
                            icon: CupertinoIcons.doc_on_doc,
                            label: isAr ? 'نسخ' : 'Copy',
                            onTap: () async {
                              final text =
                                  '﴿${daily.ayah.uthmaniText}﴾ [${daily.surah.nameAr}: ${daily.ayah.ayahNumber}]';
                              await Clipboard.setData(ClipboardData(text: text));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isAr ? 'تم نسخ الآية' : 'Ayah copied',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _CardActionButton(
                            icon: CupertinoIcons.share,
                            label: isAr ? 'تصدير كبطاقة مشاركة' : 'Share Card',
                            accent: true,
                            onTap: () => ShareAyahSheet.show(
                              context,
                              surah: daily.surah,
                              ayah: daily.ayah,
                              languageCode: controller.lang,
                            ),
                          ),
                        ),
                      ],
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

class _QuickActionChip extends StatelessWidget {
  final IconData? icon;
  final Widget? customLeading;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _QuickActionChip({
    this.icon,
    this.customLeading,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return SakinahSurface(
      radius: 999,
      color: active ? palette.accentSoft : palette.surface,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (customLeading != null)
            customLeading!
          else if (icon != null)
            Icon(
              icon,
              size: 16,
              color: active ? palette.accent : palette.textPrimary,
            ),
          const SizedBox(width: 7),
          Text(
            label,
            style: SakinahType.numeric(
              size: 13,
              weight: FontWeight.w600,
              color: active ? palette.accent : palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool accent;
  final VoidCallback onTap;

  const _CardActionButton({
    required this.icon,
    required this.label,
    this.accent = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return SakinahPressScale(
      onTap: onTap,
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: accent ? palette.accentSoft : palette.surfaceSecondary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: accent ? palette.accent : palette.textPrimary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SakinahType.ui(
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: accent ? palette.accent : palette.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
