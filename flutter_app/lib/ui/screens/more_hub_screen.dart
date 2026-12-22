import 'package:flutter/material.dart';

import '../../core/theme/sakeenah_theme.dart';
import '../widgets/sanctuary_dock_clearance.dart';

class MoreHubScreen extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final VoidCallback onOpenAssistant;
  final VoidCallback onOpenHabits;
  final VoidCallback onOpenShareCard;
  final bool floatingAdhkarEnabled;
  final ValueChanged<bool> onToggleFloatingAdhkar;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenAdvanced;
  final VoidCallback onOpenPlus;

  const MoreHubScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.onOpenAssistant,
    required this.onOpenHabits,
    required this.onOpenShareCard,
    required this.floatingAdhkarEnabled,
    required this.onToggleFloatingAdhkar,
    required this.onOpenSettings,
    required this.onOpenAdvanced,
    required this.onOpenPlus,
  });

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final items = [
      (
        title: isArabic ? 'سكينة بلس' : 'Sakeenah Plus',
        subtitle: isArabic ? 'العضوية الاختيارية: أنماط وأيقونات حصرية وطرق دفع متعددة' : 'Optional membership: exclusive styles, icons and flexible payment',
        icon: Icons.auto_awesome_rounded,
        action: onOpenPlus,
      ),
      (
        title: isArabic ? 'المساعد البحثي' : 'Research assistant',
        subtitle: isArabic ? 'اسأل وابحث واحفظ خلاصاتك محلياً' : 'Ask questions and save research locally',
        icon: Icons.auto_awesome_rounded,
        action: onOpenAssistant,
      ),
      (
        title: isArabic ? 'متابعة العادات' : 'Daily habits',
        subtitle: isArabic ? 'سجل الصلاة والأذكار وورد القرآن' : 'Track prayers, adhkar and Quran reading',
        icon: Icons.checklist_rounded,
        action: onOpenHabits,
      ),
      (
        title: isArabic ? 'مصمم بطاقات المشاركة' : 'Share card designer',
        subtitle: isArabic ? 'صمّم بطاقة صورة وشاركها من جهازك' : 'Design an image card and share it from your device',
        icon: Icons.palette_outlined,
        action: onOpenShareCard,
      ),
      (
        title: isArabic ? 'الميزات الإضافية' : 'Extended features',
        subtitle: isArabic ? 'المحراب والخشوع، الأيقونات والأدوات' : 'Khushu, launcher icons and widgets',
        icon: Icons.auto_awesome_mosaic_rounded,
        action: onOpenAdvanced,
      ),
      (
        title: isArabic ? 'الإعدادات' : 'Settings',
        subtitle: isArabic ? 'الحساب الاختياري واللغة والمظهر والنسخ الاحتياطي' : 'Optional account, language, appearance and backup',
        icon: Icons.tune_rounded,
        action: onOpenSettings,
      ),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(18, 18, 18, dockClearance),
      children: [
        Text(
          isArabic ? 'المزيد من سكينة' : 'More from Sakeenah',
          style: TextStyle(color: palette.ink, fontSize: 23, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        Text(
          isArabic ? 'أدواتك المساندة في مكان واحد.' : 'Your supporting tools in one place.',
          style: TextStyle(color: palette.inkMuted, fontSize: 12),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          margin: const EdgeInsets.only(bottom: 11),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border.all(color: palette.hairline),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Icon(Icons.bubble_chart_rounded, color: palette.terracotta, size: 27),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'المسبحة العائمة' : 'Floating tasbih',
                      style: TextStyle(color: palette.ink, fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isArabic ? 'عداد صغير يظهر داخل شاشات سكينة فقط.' : 'A small counter shown within Sakeenah screens only.',
                      style: TextStyle(color: palette.inkMuted, fontSize: 11, height: 1.35),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: floatingAdhkarEnabled,
                activeThumbColor: palette.terracotta,
                onChanged: onToggleFloatingAdhkar,
              ),
            ],
          ),
        ),
        ...items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Material(
                color: palette.surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: item.action,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.hairline),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: palette.terracottaSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(item.icon, color: palette.terracotta),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.title, style: TextStyle(color: palette.ink, fontWeight: FontWeight.w900, fontSize: 14)),
                              const SizedBox(height: 4),
                              Text(item.subtitle, style: TextStyle(color: palette.inkMuted, fontSize: 11.5, height: 1.4)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: palette.inkMuted),
                      ],
                    ),
                  ),
                ),
              ),
            )),
      ],
    );
  }
}
