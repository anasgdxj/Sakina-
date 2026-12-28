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
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<SakeenahThemeMode> onThemeModeChanged;

  const SakeenahV4Shell({
    super.key,
    required this.locale,
    required this.themeMode,
    required this.onLocaleChanged,
    required this.onThemeModeChanged,
  });

  @override
  State<SakeenahV4Shell> createState() => _SakeenahV4ShellState();
}

class _SakeenahV4ShellState extends State<SakeenahV4Shell> {
  SakeenahWorld _world = SakeenahWorld.now;

  bool get _isArabic => widget.locale.languageCode == 'ar';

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

  Future<void> _openPrayerTimes() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrayerTimesScreen(
          palette: SakeenahV4Palette.fromBrightness(
            Theme.of(context).brightness,
          ),
          isArabic: _isArabic,
        ),
      ),
    );
  }

  void _openQuran() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SakeenahQuranReaderScreen(
          palette: SakeenahV4Palette.fromBrightness(Theme.of(context).brightness),
          isArabic: _isArabic,
        ),
      ),
    );
  }

  void _openAdhkar({String initialCategory = 'ALL'}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SakeenahAdhkarScreen(
          palette: SakeenahV4Palette.fromBrightness(Theme.of(context).brightness),
          isArabic: _isArabic,
          initialCategory: initialCategory,
        ),
      ),
    );
  }

  void _openTasbih() => _openAdhkar(initialCategory: 'TASBIH');

  @override
  Widget build(BuildContext context) {
    final palette = SakeenahV4Palette.fromBrightness(Theme.of(context).brightness);
    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _world.index,
          children: [
            NowScreen(
              palette: palette,
              isArabic: _isArabic,
              onOpenQuran: _openQuran,
              onOpenAdhkar: _openAdhkar,
              onOpenSettings: _openSettings,
              onOpenPrayerTimes: _openPrayerTimes,
            ),
            WorshipScreen(
              palette: palette,
              isArabic: _isArabic,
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
      bottomNavigationBar: _WorldDock(
        selected: _world,
        palette: palette,
        isArabic: _isArabic,
        onSelect: (world) => setState(() => _world = world),
      ),
    );
  }
}

class _WorldDock extends StatelessWidget {
  final SakeenahWorld selected;
  final SakeenahV4Palette palette;
  final bool isArabic;
  final ValueChanged<SakeenahWorld> onSelect;

  const _WorldDock({
    required this.selected,
    required this.palette,
    required this.isArabic,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.canvas,
        border: Border(top: BorderSide(color: palette.line)),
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
      child: InkWell(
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
                duration: const Duration(milliseconds: 180),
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
    );
  }
}
