import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/sakeenah_theme.dart';

import '../design/sakeenah_v4_tokens.dart';
import '../features/account/account_screen.dart';
import '../features/now/now_screen.dart';
import '../features/provisions/provisions_screen.dart';
import '../features/worship/adhkar/adhkar_screen.dart';
import '../features/worship/prayer/prayer_times_screen.dart';
import '../features/worship/quran/quran_reader_screen.dart';
import '../features/worship/worship_screen.dart';

enum SakeenahWorld { home, quran, dhikr, prayer }

class SakeenahV4Shell extends StatefulWidget {
  final Locale locale;
  final SakeenahThemeMode themeMode;
  final SakeenahMaterialStyle materialStyle;
  final ValueChanged<SakeenahMaterialStyle>? onMaterialStyleChanged;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<SakeenahThemeMode> onThemeModeChanged;
  final bool migrationPending;
  final String? migrationError;
  final VoidCallback? onRetryMigration;

  const SakeenahV4Shell({
    super.key,
    required this.locale,
    required this.themeMode,
    this.materialStyle = SakeenahMaterialStyle.flat,
    this.onMaterialStyleChanged,
    required this.onLocaleChanged,
    required this.onThemeModeChanged,
    this.migrationPending = false,
    this.migrationError,
    this.onRetryMigration,
  });

  @override
  State<SakeenahV4Shell> createState() => _SakeenahV4ShellState();
}

class _SakeenahV4ShellState extends State<SakeenahV4Shell> {
  SakeenahWorld _world = SakeenahWorld.home;

  bool get _isArabic => widget.locale.languageCode == 'ar';

  SakeenahV4Palette _currentPalette() => SakeenahV4Palette.fromChrono(
        mode: widget.themeMode,
        now: DateTime.now(),
      );

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SakeenahAccountScreen(
          locale: widget.locale,
          themeMode: widget.themeMode,
          onLocaleChanged: widget.onLocaleChanged,
          onThemeModeChanged: widget.onThemeModeChanged,
        ),
      ),
    );
  }

  void _openMoreTools() {
    final palette = _currentPalette();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => Scaffold(
          backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
          appBar: AppBar(
            backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
            foregroundColor: palette.ink,
            elevation: 0,
            title: Text(_isArabic ? 'المزيد من الأدوات' : 'More tools'),
          ),
          body: SakeenahV4Backdrop(
            palette: palette,
            child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 28),
            children: [
              _MoreToolTile(
                palette: palette,
                icon: Icons.volunteer_activism_outlined,
                title: _isArabic ? 'مساحة العبادة' : 'Worship',
                subtitle: _isArabic
                    ? 'الختمة والحفظ والتقويم والقبلة وسائر الأدوات'
                    : 'Khatmah, memorization, calendar, Qibla and more',
                onTap: () => Navigator.of(routeContext).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
                      body: SakeenahV4Backdrop(
                        palette: palette,
                        child: SafeArea(
                          child: WorshipScreen(
                            palette: palette,
                            isArabic: _isArabic,
                            materialStyle: widget.materialStyle,
                            onOpenQuran: _openQuran,
                            onOpenAdhkar: _openAdhkar,
                            onOpenTasbih: _openTasbih,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _MoreToolTile(
                palette: palette,
                icon: Icons.auto_stories_outlined,
                title: _isArabic ? 'الزاد والمكتبة' : 'Library',
                subtitle: _isArabic
                    ? 'المعرفة والمحتوى الإسلامي والأدوات المساندة'
                    : 'Islamic knowledge, content and companion tools',
                onTap: () => Navigator.of(routeContext).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
                      body: SakeenahV4Backdrop(
                        palette: palette,
                        child: SafeArea(
                          child: ProvisionsScreen(
                            palette: palette,
                            isArabic: _isArabic,
                          ),
                        ),
                      ),
                    ),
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

  Future<void> _openPrayerTimes() async {
    setState(() => _world = SakeenahWorld.prayer);
  }

  void _openQuran() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SakeenahQuranReaderScreen(
          palette: _currentPalette(),
          isArabic: _isArabic,
          materialStyle: widget.materialStyle,
        ),
      ),
    );
  }

  void _openAdhkar({String initialCategory = 'ALL'}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SakeenahAdhkarScreen(
          palette: _currentPalette(),
          isArabic: _isArabic,
          initialCategory: initialCategory,
        ),
      ),
    );
  }

  void _openTasbih() => _openAdhkar(initialCategory: 'TASBIH');

  @override
  Widget build(BuildContext context) {
    final palette = _currentPalette();
    final wideLayout = MediaQuery.sizeOf(context).width >= 900;
    final navigation = _WorldDock(
      selected: _world,
      palette: palette,
      isArabic: _isArabic,
      materialStyle: widget.materialStyle,
      vertical: wideLayout,
      onSelect: (world) => setState(() => _world = world),
    );

    return Scaffold(
      backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
      body: SakeenahV4Backdrop(
        palette: palette,
        child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (wideLayout) navigation,
            Expanded(
              child: Column(
                children: [
                  if (widget.migrationPending || widget.migrationError != null)
                    _MigrationNotice(
                      palette: palette,
                      isArabic: _isArabic,
                      isLoading: widget.migrationPending,
                      error: widget.migrationError,
                      onRetry: widget.onRetryMigration,
                    ),
                  Expanded(
                    child: FocusTraversalGroup(
                      child: IndexedStack(
                        index: _world.index,
                        children: [
                          NowScreen(
                            palette: palette,
                            isArabic: _isArabic,
                            materialStyle: widget.materialStyle,
                            onOpenQuran: () => setState(() => _world = SakeenahWorld.quran),
                            onOpenAdhkar: () => setState(() => _world = SakeenahWorld.dhikr),
                            onOpenMore: _openMoreTools,
                            onOpenSettings: _openSettings,
                            onOpenPrayerTimes: _openPrayerTimes,
                          ),
                          SakeenahQuranReaderScreen(
                            palette: palette,
                            isArabic: _isArabic,
                            materialStyle: widget.materialStyle,
                            onClose: () => setState(() => _world = SakeenahWorld.home),
                          ),
                          SakeenahAdhkarScreen(
                            palette: palette,
                            isArabic: _isArabic,
                            initialCategory: 'ALL',
                          ),
                          PrayerTimesScreen(
                            palette: palette,
                            isArabic: _isArabic,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
      bottomNavigationBar: wideLayout ? null : navigation,
    );
  }
}

class _MigrationNotice extends StatelessWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final bool isLoading;
  final String? error;
  final VoidCallback? onRetry;

  const _MigrationNotice({
    required this.palette,
    required this.isArabic,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsetsDirectional.fromSTEB(14, 8, 14, 6),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLoading ? palette.line : palette.negative.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isLoading ? Icons.backup_outlined : Icons.info_outline_rounded,
            color: isLoading ? palette.mineral : palette.negative,
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              isLoading
                  ? (isArabic
                      ? 'نحفظ بيانات نور السابقة في الخلفية؛ يمكنك استخدام سكينة الآن.'
                      : 'Preserving previous Noor data in the background. You can use Sakeenah now.')
                  : (isArabic
                      ? 'تعذّر استيراد بعض بيانات نور. لم تُحذف بيانات المصدر، ويمكن إعادة المحاولة.'
                      : 'Some Noor data could not be imported. Source data was not deleted; you can retry.'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.ink),
            ),
          ),
          if (isLoading)
            SizedBox(
              width: 34,
              child: LinearProgressIndicator(
                minHeight: 2,
                backgroundColor: palette.line,
                color: palette.mineral,
              ),
            )
          else
            TextButton(
              key: const ValueKey('migration_retry'),
              onPressed: onRetry,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
        ],
      ),
    );
  }
}

class _MoreToolTile extends StatelessWidget {
  final SakeenahV4Palette palette;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MoreToolTile({
    required this.palette,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.surfaceRaised,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: palette.copperSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: palette.copper),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: SakeenahV4Type.section(palette).copyWith(fontSize: 16)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: SakeenahV4Type.meta(palette)),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: palette.inkFaint),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorldDock extends StatelessWidget {
  final SakeenahWorld selected;
  final SakeenahV4Palette palette;
  final bool isArabic;
  final SakeenahMaterialStyle materialStyle;
  final bool vertical;
  final ValueChanged<SakeenahWorld> onSelect;

  const _WorldDock({
    required this.selected,
    required this.palette,
    required this.isArabic,
    required this.materialStyle,
    this.vertical = false,
    required this.onSelect,
  });

  List<Widget> _dockItems() => [
        _WorldDockItem(
          world: SakeenahWorld.home,
          selected: selected == SakeenahWorld.home,
          palette: palette,
          label: isArabic ? 'الرئيسية' : 'Home',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          onTap: onSelect,
        ),
        _WorldDockItem(
          world: SakeenahWorld.quran,
          selected: selected == SakeenahWorld.quran,
          palette: palette,
          label: isArabic ? 'المصحف' : 'Quran',
          icon: Icons.menu_book_outlined,
          selectedIcon: Icons.menu_book_rounded,
          onTap: onSelect,
        ),
        _WorldDockItem(
          world: SakeenahWorld.dhikr,
          selected: selected == SakeenahWorld.dhikr,
          palette: palette,
          label: isArabic ? 'الذّكر' : 'Dhikr',
          icon: Icons.spa_outlined,
          selectedIcon: Icons.spa_rounded,
          onTap: onSelect,
        ),
        _WorldDockItem(
          world: SakeenahWorld.prayer,
          selected: selected == SakeenahWorld.prayer,
          palette: palette,
          label: isArabic ? 'المواقيت' : 'Prayer',
          icon: Icons.schedule_outlined,
          selectedIcon: Icons.schedule_rounded,
          onTap: onSelect,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final isGlass = materialStyle == SakeenahMaterialStyle.glass;
    final radius = BorderRadius.circular(isGlass ? 25 : 18);
    final dock = Container(
      margin: vertical
          ? EdgeInsetsDirectional.fromSTEB(
              isGlass ? 8 : 0,
              isGlass ? 12 : 0,
              isGlass ? 8 : 0,
              isGlass ? 12 : 0,
            )
          : EdgeInsetsDirectional.fromSTEB(
              isGlass ? 12 : 0,
              0,
              isGlass ? 12 : 0,
              isGlass ? 8 : 0,
            ),
      decoration: BoxDecoration(
        color: isGlass ? null : palette.surfaceRaised,
        gradient: isGlass
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xEFFFFFFF),
                  Color(0xC9F4F8FA),
                ],
              )
            : null,
        borderRadius: radius,
        border: Border.all(
          color: isGlass ? const Color(0xCFFFFFFF) : palette.line,
          width: 1,
        ),
        boxShadow: isGlass
            ? [
                BoxShadow(
                  color: const Color(0xFF536C79).withValues(alpha: 0.13),
                  blurRadius: 26,
                  offset: const Offset(0, 8),
                ),
              ]
            : const [],
      ),
      clipBehavior: Clip.antiAlias,
      width: vertical ? 86 : null,
      child: SafeArea(
        top: !vertical,
        bottom: !vertical,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            isGlass ? 9 : 10,
            7,
            isGlass ? 9 : 10,
            7,
          ),
          child: vertical
              ? Column(
                  children: _dockItems(),
                )
              : Row(
                  children: _dockItems(),
                ),
        ),
      ),
    );

    if (!isGlass) {
      return dock;
    }

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: dock,
      ),
    );
  }
}

class _WorldDockItem extends StatelessWidget {
  final SakeenahWorld world;
  final bool selected;
  final SakeenahV4Palette palette;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final ValueChanged<SakeenahWorld> onTap;

  const _WorldDockItem({
    required this.world,
    required this.selected,
    required this.palette,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? palette.copper : palette.inkMuted;
    final isGlass = !palette.isDark &&
        palette.canvas == SakeenahV4Palette.glass.canvas;
    return Expanded(
      child: Focus(
        child: Builder(
          builder: (context) {
            final focused = Focus.of(context).hasFocus;
            return Semantics(
              label: label,
              button: true,
              selected: selected,
              onTap: () => onTap(world),
              child: AnimatedContainer(
                duration: MediaQuery.maybeOf(context)?.disableAnimations == true
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? palette.copperSoft
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(isGlass ? 16 : 13),
                  border: Border.all(
                    color: focused ? palette.copper : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  onTap: () => onTap(world),
                  borderRadius: BorderRadius.circular(isGlass ? 16 : 13),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          selected ? selectedIcon : icon,
                          size: 21,
                          color: foreground,
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: SakeenahV4Type.arabic,
                              color: foreground,
                              fontSize: 10.5,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
