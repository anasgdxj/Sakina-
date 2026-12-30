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
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 28),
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
                  const gap = 12.0;
                  const columns = 2;
                  final tileWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: tileWidth,
                        height: 132,
                        child: _WorshipTile(
                          palette: palette,
                          icon: Icons.menu_book_rounded,
                          title: isArabic ? 'المصحف' : 'Mushaf',
                          subtitle: isArabic ? 'قراءة عثمانية وعلاماتك' : 'Uthmani reading and bookmarks',
                          onTap: onOpenQuran,
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        height: 132,
                        child: _WorshipTile(
                          palette: palette,
                          icon: Icons.repeat_rounded,
                          title: isArabic ? 'الختمة والورد' : 'Khatmah',
                          subtitle: isArabic ? 'خطة قراءة يومية' : 'A daily reading plan',
                          onTap: () => _push(context, KhatmahScreen(palette: palette, isArabic: isArabic)),
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        height: 132,
                        child: _WorshipTile(
                          palette: palette,
                          icon: Icons.explore_outlined,
                          title: isArabic ? 'المواقيت والقبلة' : 'Prayer & Qibla',
                          subtitle: isArabic ? 'مواقيت الصلاة' : 'Prayer times',
                          secondaryLabel: isArabic ? 'اتجاه القبلة' : 'Qibla direction',
                          onSecondaryTap: () => _openQibla(context),
                          onTap: () => _openPrayerTimes(context),
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        height: 132,
                        child: _WorshipTile(
                          palette: palette,
                          icon: Icons.psychology_alt_outlined,
                          title: isArabic ? 'الحفظ' : 'Memorization',
                          subtitle: isArabic ? 'الحفظ والمراجعة' : 'Memorization and review',
                          onTap: () => _push(context, HifzScreen(palette: palette, isArabic: isArabic)),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              _featureRow(
                icon: Icons.spa_outlined,
                title: isArabic ? 'الأذكار' : 'Adhkar',
                subtitle: isArabic
                    ? 'أذكار الصباح والمساء والدعاء والتسبيح'
                    : 'Morning and evening remembrance, duas and tasbih',
                onTap: onOpenAdhkar,
              ),
              _divider(),
              const SizedBox(height: 12),
              _QuickTasbihCounter(
                palette: palette,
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
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;

  const _WorshipTile({
    required this.palette,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.secondaryLabel,
    this.onSecondaryTap,
  });

  @override
  Widget build(BuildContext context) {
    final isGlass = palette.isGlass;
    final radius = BorderRadius.circular(22);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      child: SakeenahGlassBlur(
        key: ValueKey<bool>(isGlass),
        enabled: isGlass,
        borderRadius: radius,
        child: Container(
          decoration: BoxDecoration(
            color: isGlass ? null : palette.surfaceRaised,
            gradient: isGlass
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.surfaceRaised.withValues(alpha: 0.94),
                      palette.surfaceRaised.withValues(alpha: 0.78),
                    ],
                  )
                : null,
            borderRadius: radius,
            border: Border.all(
              color: isGlass ? Colors.white.withValues(alpha: 0.72) : palette.line,
              width: 1,
            ),
            boxShadow: isGlass
                ? [
                    BoxShadow(
                      color: palette.ink.withValues(alpha: 0.05),
                      blurRadius: 22,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : palette.isDark
                    ? const []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.035),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 24, color: palette.copper),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SakeenahV4Type.section(palette).copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SakeenahV4Type.meta(palette).copyWith(
                        color: palette.inkMuted,
                        fontSize: 11,
                      ),
                    ),
                    if (secondaryLabel != null && onSecondaryTap != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: onSecondaryTap,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 18),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            alignment: AlignmentDirectional.centerStart,
                            foregroundColor: palette.copper,
                          ),
                          child: Text(
                            secondaryLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SakeenahV4Type.meta(palette).copyWith(
                              color: palette.copper,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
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
    );
  }
}

class _QuickTasbihCounter extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final VoidCallback onOpenDetails;

  const _QuickTasbihCounter({
    required this.palette,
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
      child: SakeenahGlassBlur(
        key: ValueKey<bool>(palette.isGlass),
        enabled: palette.isGlass,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 13, 12, 13),
          decoration: BoxDecoration(
            color: palette.isGlass ? null : palette.surfaceRaised,
            gradient: palette.isGlass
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
            border: Border.all(
              color: palette.isGlass
                  ? Colors.white.withValues(alpha: 0.72)
                  : palette.line,
            ),
            boxShadow: palette.isGlass
                ? [
                    BoxShadow(
                      color: palette.ink.withValues(alpha: 0.05),
                      blurRadius: 22,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : palette.isDark
                    ? const []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.035),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ],
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  key: const ValueKey<String>('quick_tasbih_open'),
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
    );
  }
}
