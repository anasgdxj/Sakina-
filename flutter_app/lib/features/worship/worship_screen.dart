import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';

import '../../design/sakeenah_v4_tokens.dart';
import 'calendar/hijri_calendar_screen.dart';
import 'hifz/hifz_screen.dart';
import 'khatmah/khatmah_screen.dart';
import 'prayer/prayer_times_screen.dart';
import 'prayer/qibla_compass_screen.dart';
import 'zakat/zakat_calculator_screen.dart';
import 'hajj/hajj_umrah_guide_screen.dart';
import 'adhkar/floating_adhkar_screen.dart';

class WorshipScreen extends StatelessWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenAdhkar;
  final VoidCallback onOpenTasbih;

  const WorshipScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.onOpenQuran,
    required this.onOpenAdhkar,
    required this.onOpenTasbih,
  });

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openPrayerTimesForLocation(BuildContext context) {
    _push(
      context,
      PrayerTimesScreen(palette: palette, isArabic: isArabic),
    );
  }

  Future<void> _openQibla(BuildContext context) async {
    try {
      final settings = await AndroidNativeBridge.getPrayerPreferences();
      final hasExplicitLocation = settings['hasExplicitLocation'] == true;
      final latitude = (settings['latitude'] as num?)?.toDouble();
      final longitude = (settings['longitude'] as num?)?.toDouble();
      if (!context.mounted) return;
      if (!hasExplicitLocation ||
          latitude == null ||
          longitude == null ||
          !latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        _openPrayerTimesForLocation(context);
        return;
      }
      _push(
        context,
        QiblaCompassScreen(
          palette: palette,
          isArabic: isArabic,
          latitude: latitude,
          longitude: longitude,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      _openPrayerTimesForLocation(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 23, 22, 34),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(
                isArabic ? 'العبادة' : 'Worship',
                style: SakeenahV4Type.display(palette),
              ),
              const SizedBox(height: 7),
              Text(
                isArabic
                    ? 'مسارات متصلة للصلاة والقرآن والذكر والمواسم.'
                    : 'Connected paths for prayer, Quran, remembrance and sacred seasons.',
                style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: 29),
              _sectionTitle(isArabic ? 'الصلاة والوقت' : 'Prayer and time'),
              _featureRow(
                icon: Icons.schedule_rounded,
                title: isArabic ? 'مواقيت الصلاة' : 'Prayer times',
                subtitle: isArabic ? 'موقعك، حسابك، والشروق' : 'Your location, calculation and sunrise',
                onTap: () => _push(
                  context,
                  PrayerTimesScreen(palette: palette, isArabic: isArabic),
                ),
              ),
              _divider(),
              _featureRow(
                icon: Icons.explore_outlined,
                title: isArabic ? 'اتجاه القبلة' : 'Qibla direction',
                subtitle: isArabic ? 'بوصلة حيّة من مستشعر الجهاز' : 'Live compass from the device sensor',
                onTap: () => _openQibla(context),
              ),
              const SizedBox(height: 21),
              _sectionTitle(isArabic ? 'القرآن' : 'The Quran'),
              _featureRow(
                icon: Icons.menu_book_rounded,
                title: isArabic ? 'المصحف' : 'The Mushaf',
                subtitle: isArabic ? 'قراءة عثمانية، حفظ موضعك، وعلاماتك' : 'Uthmani text, saved position and bookmarks',
                onTap: onOpenQuran,
                prominent: true,
              ),
              _divider(),
              _featureRow(
                icon: Icons.repeat_rounded,
                title: isArabic ? 'الختمة والورد' : 'Khatmah and wird',
                subtitle: isArabic ? 'خطة قراءة تقاس من يوم بدايتها' : 'A reading plan measured from its start',
                onTap: () => _push(context, KhatmahScreen(palette: palette, isArabic: isArabic)),
              ),
              _divider(),
              _featureRow(
                icon: Icons.psychology_alt_outlined,
                title: isArabic ? 'الحفظ والمراجعة' : 'Memorization and review',
                subtitle: isArabic ? 'تثبيت الآيات ومواعيد مراجعتها' : 'Track verses and spaced review',
                onTap: () => _push(context, HifzScreen(palette: palette, isArabic: isArabic)),
              ),
              const SizedBox(height: 21),
              _sectionTitle(isArabic ? 'الذكر' : 'Remembrance'),
              _featureRow(
                icon: Icons.spa_outlined,
                title: isArabic ? 'الأذكار' : 'Adhkar',
                subtitle: isArabic ? 'الصباح والمساء وما بعد الصلاة' : 'Morning, evening and post-prayer',
                onTap: onOpenAdhkar,
              ),
              _divider(),
              _featureRow(
                icon: Icons.auto_awesome_rounded,
                title: isArabic ? 'الأذكار العائمة' : 'Floating adhkar',
                subtitle: isArabic ? '30 نمطاً، توقيت ذكي، وتخصيص للظهور فوق التطبيقات' : '30 styles, smart timing and overlay controls',
                onTap: () => _push(
                  context,
                  FloatingAdhkarScreen(palette: palette, isArabic: isArabic),
                ),
              ),
              _divider(),
              _featureRow(
                icon: Icons.fingerprint_rounded,
                title: isArabic ? 'التسبيح' : 'Tasbih',
                subtitle: isArabic ? 'عدادات شخصية وذكر محفوظ المصدر' : 'Personal counters with cited remembrances',
                onTap: onOpenTasbih,
              ),
              const SizedBox(height: 21),
              _sectionTitle(isArabic ? 'المواسم' : 'Sacred seasons'),
              _featureRow(
                icon: Icons.calendar_month_outlined,
                title: isArabic ? 'التقويم الهجري والصيام' : 'Hijri calendar and fasting',
                subtitle: isArabic ? 'الأيام البيض، المناسبات، وخطة الصيام' : 'White days, occasions and a personal fasting plan',
                onTap: () => _push(context, HijriCalendarScreen(palette: palette, isArabic: isArabic)),
              ),
              _divider(),
              _featureRow(
                icon: Icons.volunteer_activism_outlined,
                title: isArabic ? 'حاسبة الزكاة' : 'Zakat calculator',
                subtitle: isArabic ? 'النصاب والحول والأموال الخاضعة للزكاة' : 'Nisab, hawl and eligible wealth',
                onTap: () => _push(context, ZakatCalculatorScreen(palette: palette, isArabic: isArabic)),
              ),
              _divider(),
              _featureRow(
                icon: Icons.route_outlined,
                title: isArabic ? 'دليل الحج والعمرة' : 'Hajj and Umrah guide',
                subtitle: isArabic ? 'المراحل والمناسك ومتابعة الإنجاز' : 'Rites, stages and a saved checklist',
                onTap: () => _push(context, HajjUmrahGuideScreen(palette: palette, isArabic: isArabic)),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 6),
        child: Text(
          title,
          style: SakeenahV4Type.meta(palette).copyWith(
            color: palette.mineral,
            fontWeight: FontWeight.w800,
            fontSize: 12,
            letterSpacing: 0.2,
          ),
        ),
      );

  Widget _featureRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool prominent = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: prominent ? 20 : 15),
        child: Row(
          children: [
            SizedBox(
              width: 35,
              child: Icon(
                icon,
                size: prominent ? 24 : 20,
                color: prominent ? palette.copper : palette.mineral,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: SakeenahV4Type.section(palette).copyWith(
                      fontSize: prominent ? 19 : 16,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(subtitle, style: SakeenahV4Type.meta(palette)),
                ],
              ),
            ),
            Icon(
              isArabic ? Icons.arrow_back_ios_new_rounded : Icons.arrow_forward_ios_rounded,
              size: 14,
              color: palette.inkFaint,
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Divider(height: 1, color: palette.line);
}
