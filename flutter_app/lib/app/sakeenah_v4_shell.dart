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

enum SakeenahWorld { now, worship, provisions }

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
    this.materialStyle = SakeenahMaterialStyle.glass,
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
  SakeenahWorld _world = SakeenahWorld.now;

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
          materialStyle: widget.materialStyle,
          onMaterialStyleChanged: widget.onMaterialStyleChanged,
          onLocaleChanged: widget.onLocaleChanged,
          onThemeModeChanged: widget.onThemeModeChanged,
        ),
      ),
    );
  }

  Future<void> _openPrayerTimes() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrayerTimesScreen(
          palette: _currentPalette(),
          isArabic: _isArabic,
        ),
      ),
    );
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
    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        bottom: false,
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
              child: IndexedStack(
                index: _world.index,
                children: [
                  NowScreen(
                    palette: palette,
                    isArabic: _isArabic,
                    materialStyle: widget.materialStyle,
                    onOpenQuran: _openQuran,
                    onOpenAdhkar: _openAdhkar,
                    onOpenSettings: _openSettings,
                    onOpenPrayerTimes: _openPrayerTimes,
                  ),
                  WorshipScreen(
                    palette: palette,
                    isArabic: _isArabic,
                    materialStyle: widget.materialStyle,
                    onOpenQuran: _openQuran,
                    onOpenAdhkar: _openAdhkar,
                    onOpenTasbih: _openTasbih,
                  ),
                  ProvisionsScreen(
                    palette: palette,
                    isArabic: _isArabic,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _WorldDock(
        selected: _world,
        palette: palette,
        isArabic: _isArabic,
        materialStyle: widget.materialStyle,
        onSelect: (world) => setState(() => _world = world),
      ),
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

class _WorldDock extends StatelessWidget {
  final SakeenahWorld selected;
  final SakeenahV4Palette palette;
  final bool isArabic;
  final SakeenahMaterialStyle materialStyle;
  final ValueChanged<SakeenahWorld> onSelect;

  const _WorldDock({
    required this.selected,
    required this.palette,
    required this.isArabic,
    required this.materialStyle,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeInOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      child: Container(
        key: ValueKey(materialStyle),
      margin: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 8),
      decoration: BoxDecoration(
        color: materialStyle == SakeenahMaterialStyle.flat ? palette.canvas : null,
        gradient: materialStyle == SakeenahMaterialStyle.glass
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  palette.surfaceRaised.withValues(alpha: 0.92),
                  palette.surfaceRaised.withValues(alpha: 0.72),
                ],
              )
            : null,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.line.withValues(alpha: 0.9), width: 0.7),
        boxShadow: materialStyle == SakeenahMaterialStyle.glass
            ? [BoxShadow(color: palette.ink.withValues(alpha: 0.07), blurRadius: 24, offset: const Offset(0, 7))]
            : const [],
      ),
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: materialStyle == SakeenahMaterialStyle.glass ? 18 : 0,
          sigmaY: materialStyle == SakeenahMaterialStyle.glass ? 18 : 0,
        ),
        child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
          child: Row(
            children: [
              _WorldDockItem(
                world: SakeenahWorld.now,
                selected: selected == SakeenahWorld.now,
                palette: palette,
                label: isArabic ? 'الآن' : 'Now',
                icon: Icons.schedule_rounded,
                onTap: onSelect,
              ),
              _WorldDockItem(
                world: SakeenahWorld.worship,
                selected: selected == SakeenahWorld.worship,
                palette: palette,
                label: isArabic ? 'العبادة' : 'Worship',
                icon: Icons.menu_book_rounded,
                onTap: onSelect,
              ),
              _WorldDockItem(
                world: SakeenahWorld.provisions,
                selected: selected == SakeenahWorld.provisions,
                palette: palette,
                label: isArabic ? 'الزاد' : 'Provisions',
                icon: Icons.local_library_outlined,
                onTap: onSelect,
              ),
            ],
          ),
        ),
        ),
      ),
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
  final ValueChanged<SakeenahWorld> onTap;

  const _WorldDockItem({
    required this.world,
    required this.selected,
    required this.palette,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? palette.copper : palette.inkMuted;
    return Expanded(
      child: Semantics(
        label: label,
        button: true,
        selected: selected,
        onTap: () => onTap(world),
        child: ExcludeSemantics(
          child: InkWell(
            excludeFromSemantics: true,
            onTap: () => onTap(world),
            borderRadius: BorderRadius.circular(9),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: foreground),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: SakeenahV4Type.arabic,
                      color: foreground,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  AnimatedContainer(
                    duration: MediaQuery.maybeOf(context)?.disableAnimations == true
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    width: selected ? 19 : 4,
                    height: 2,
                    decoration: BoxDecoration(
                      color: selected ? palette.copper : palette.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
