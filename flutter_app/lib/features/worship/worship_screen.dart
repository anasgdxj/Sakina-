import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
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
  final SakeenahMaterialStyle materialStyle;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenAdhkar;
  final VoidCallback onOpenTasbih;

  const WorshipScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    this.materialStyle = SakeenahMaterialStyle.glass,
    required this.onOpenQuran,
    required this.onOpenAdhkar,
    required this.onOpenTasbih,
  });

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openPrayerTimes(BuildContext context) {
    _push(context, PrayerTimesScreen(palette: palette, isArabic: isArabic));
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
        _openPrayerTimes(context);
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
      _openPrayerTimes(context);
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
                    ? 'مساحة واضحة تجمع أهم عباداتك اليومية دون ازدحام.'
                    : 'A clear space for the essentials of daily worship.',
                style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 10.0;
                  final width = constraints.maxWidth;
                  final compact = width < 330;
                  final prayerFlex = compact ? 10 : 11;
                  final hifzFlex = compact ? 7 : 7;
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 138,
                              child: _WorshipTile(
                                palette: palette,
                                materialStyle: materialStyle,
                                icon: Icons.menu_book_rounded,
                                title: isArabic ? 'المصحف' : 'Mushaf',
                                subtitle: isArabic ? 'قراءة عثمانية وعلاماتك' : 'Uthmani reading and bookmarks',
                                onTap: onOpenQuran,
                              ),
                            ),
                          ),
                          const SizedBox(width: gap),
                          Expanded(
                            child: SizedBox(
                              height: 138,
                              child: _WorshipTile(
                                palette: palette,
                                materialStyle: materialStyle,
                                icon: Icons.repeat_rounded,
                                title: isArabic ? 'الختمة والورد' : 'Khatmah',
                                subtitle: isArabic ? 'خطة قراءة يومية' : 'A daily reading plan',
                                onTap: () => _push(context, KhatmahScreen(palette: palette, isArabic: isArabic)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: gap),
                      Row(
                        children: [
                          Expanded(
                            flex: prayerFlex,
                            child: SizedBox(
                              height: 138,
                              child: _WorshipTile(
                                palette: palette,
                                materialStyle: materialStyle,
                                icon: Icons.explore_outlined,
                                title: isArabic ? 'المواقيت والقبلة' : 'Prayer & Qibla',
                                subtitle: isArabic ? 'مواقيت الصلاة' : 'Prayer times',
                                secondaryLabel: isArabic ? 'اتجاه القبلة' : 'Qibla direction',
                                onSecondaryTap: () => _openQibla(context),
                                onTap: () => _openPrayerTimes(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: gap),
                          Expanded(
                            flex: hifzFlex,
                            child: SizedBox(
                              height: 138,
                              child: _WorshipTile(
                                palette: palette,
                                materialStyle: materialStyle,
                                icon: Icons.psychology_alt_outlined,
                                title: isArabic ? 'الحفظ' : 'Memorization',
                                subtitle: isArabic ? 'الحفظ والمراجعة' : 'Memorization and review',
                                onTap: () => _push(context, HifzScreen(palette: palette, isArabic: isArabic)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: gap),
                      Align(
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: width * (compact ? 0.46 : 0.40),
                          height: 112,
                          child: _WorshipTile(
                            key: const ValueKey<String>('worship-adhkar-tile'),
                            palette: palette,
                            materialStyle: materialStyle,
                            icon: Icons.spa_outlined,
                            title: isArabic ? 'الأذكار' : 'Adhkar',
                            subtitle: isArabic ? 'الصباح والمساء والدعاء' : 'Morning, evening and duas',
                            onTap: onOpenAdhkar,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              _QuickTasbihCounter(
                palette: palette,
                materialStyle: materialStyle,
                isArabic: isArabic,
                onOpenDetails: onOpenTasbih,
              ),
              const SizedBox(height: 27),
              _sectionTitle(isArabic ? 'المواسم والأدوات' : 'Seasons & tools'),
              _featureRow(
                icon: Icons.auto_awesome_rounded,
                title: isArabic ? 'الأذكار العائمة' : 'Floating adhkar',
                subtitle: isArabic ? '30 نمطاً وتخصيص للظهور فوق التطبيقات' : '30 styles and customizable overlay',
                onTap: () => _push(context, FloatingAdhkarScreen(palette: palette, isArabic: isArabic)),
              ),
              _divider(),
              _featureRow(
                icon: Icons.calendar_month_outlined,
                title: isArabic ? 'التقويم الهجري والصيام' : 'Hijri calendar and fasting',
                subtitle: isArabic ? 'الأيام البيض والمناسبات وخطة الصيام' : 'White days, occasions and fasting plan',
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
                subtitle: isArabic ? 'المراحل والمناسك ومتابعة الإنجاز' : 'Rites, stages and saved checklist',
                onTap: () => _push(context, HajjUmrahGuideScreen(palette: palette, isArabic: isArabic)),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 7),
        child: Text(
          title,
          style: SakeenahV4Type.meta(palette).copyWith(
            color: palette.mineral,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      );

  Widget _featureRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            SizedBox(width: 35, child: Icon(icon, size: 20, color: palette.mineral)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SakeenahV4Type.section(palette).copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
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

class _WorshipTile extends StatelessWidget {
  final SakeenahV4Palette palette;
  final SakeenahMaterialStyle materialStyle;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;

  const _WorshipTile({
    required this.palette,
    required this.materialStyle,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.secondaryLabel,
    this.onSecondaryTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeInOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      child: ClipRRect(
      key: ValueKey(materialStyle),
      borderRadius: BorderRadius.circular(19),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: materialStyle == SakeenahMaterialStyle.glass ? 16 : 0,
          sigmaY: materialStyle == SakeenahMaterialStyle.glass ? 16 : 0,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: materialStyle == SakeenahMaterialStyle.flat ? palette.surfaceRaised : null,
            gradient: materialStyle == SakeenahMaterialStyle.glass
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.surfaceRaised.withValues(alpha: 0.94),
                      palette.surfaceRaised.withValues(alpha: 0.76),
                    ],
                  )
                : null,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: palette.line.withValues(alpha: 0.85)),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(13, 13, 13, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 22, color: palette.copper),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SakeenahV4Type.section(palette).copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SakeenahV4Type.meta(palette),
                    ),
                    if (secondaryLabel != null && onSecondaryTap != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: onSecondaryTap,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
                            minimumSize: const Size(0, 25),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            secondaryLabel!,
                            style: SakeenahV4Type.meta(palette).copyWith(color: palette.copper),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _QuickTasbihCounter extends StatefulWidget {
  final SakeenahV4Palette palette;
  final SakeenahMaterialStyle materialStyle;
  final bool isArabic;
  final VoidCallback onOpenDetails;

  const _QuickTasbihCounter({
    required this.palette,
    required this.materialStyle,
    required this.isArabic,
    required this.onOpenDetails,
  });

  @override
  State<_QuickTasbihCounter> createState() => _QuickTasbihCounterState();
}

class _QuickTasbihCounterState extends State<_QuickTasbihCounter> {
  static const _storageKey = 'sakeenah_quick_tasbih_count_v1';
  int _count = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() => _count = (preferences.getInt(_storageKey) ?? 0).clamp(0, 999999).toInt());
    } catch (_) {}
  }

  Future<void> _increment() async {
    if (_saving) return;
    final next = _count + 1;
    setState(() {
      _count = next;
      _saving = true;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt(_storageKey, next);
      await AndroidNativeBridge.triggerTasbihHapticPulse(
        next % 33 == 0 ? 'MILESTONE_33' : 'SINGLE_TICK',
      );
    } catch (_) {
      // The visible count remains available even if haptics or storage are unavailable.
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reset() async {
    if (_saving) return;
    setState(() {
      _count = 0;
      _saving = true;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt(_storageKey, 0);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeInOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      child: ClipRRect(
      key: ValueKey(widget.materialStyle),
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: widget.materialStyle == SakeenahMaterialStyle.glass ? 18 : 0,
          sigmaY: widget.materialStyle == SakeenahMaterialStyle.glass ? 18 : 0,
        ),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 13, 12, 13),
          decoration: BoxDecoration(
            color: widget.materialStyle == SakeenahMaterialStyle.flat ? palette.surfaceRaised : null,
            gradient: widget.materialStyle == SakeenahMaterialStyle.glass
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.surfaceRaised.withValues(alpha: 0.95),
                      palette.surfaceRaised.withValues(alpha: 0.78),
                    ],
                  )
                : null,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: widget.onOpenDetails,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isArabic ? 'التسبيح' : 'Tasbih',
                        style: SakeenahV4Type.section(palette).copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isArabic
                            ? 'اضغط الدائرة للعدّ · كل 33 تسبيحة دورة'
                            : 'Tap the circle to count · every 33 completes a cycle',
                        style: SakeenahV4Type.meta(palette),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: widget.isArabic ? 'تصفير العداد' : 'Reset counter',
                onPressed: _saving ? null : _reset,
                icon: Icon(Icons.restart_alt_rounded, color: palette.inkMuted),
              ),
              InkWell(
                onTap: _increment,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.copper.withValues(alpha: 0.12),
                    border: Border.all(color: palette.copper, width: 1.3),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _count.toString(),
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        widget.isArabic ? 'اضغط' : 'Tap',
                        style: SakeenahV4Type.meta(palette).copyWith(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
