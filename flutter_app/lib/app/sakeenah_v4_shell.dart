import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/bridge/android_native_bridge.dart';
import '../core/theme/sakeenah_theme.dart';

import '../design/sakeenah_v4_tokens.dart';
import '../features/account/account_screen.dart';
import '../features/audio/sakeenah_audio_mini_island.dart';
import '../features/now/now_screen.dart';
import '../features/provisions/provisions_screen.dart';
import '../features/worship/adhkar/adhkar_screen.dart';
import '../features/worship/prayer/prayer_times_screen.dart';
import '../features/worship/quran/quran_reader_screen.dart';
import '../features/worship/worship_screen.dart';

enum SakeenahWorld { home, worship, provisions }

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
  StreamSubscription<Map<String, dynamic>>? _audioSubscription;
  Map<String, dynamic> _audioState = const <String, dynamic>{};

  bool get _isArabic => widget.locale.languageCode == 'ar';

  int _audioInteger(String key) {
    final value = _audioState[key];
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  bool get _hasActiveRecitation {
    final surah = _audioInteger('activeSurahNumber');
    final ayah = _audioInteger('activeAyahNumber');
    final error = _audioState['errorMessage'];
    return surah >= 1 &&
        surah <= 114 &&
        ayah >= 1 &&
        (error == null || error.toString().trim().isEmpty);
  }

  @override
  void initState() {
    super.initState();
    _audioSubscription = AndroidNativeBridge.observeAudioState().listen(
      (state) {
        if (!mounted) return;
        setState(() => _audioState = Map<String, dynamic>.from(state));
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Sakeenah audio state stream unavailable: $error');
      },
    );
  }

  @override
  void dispose() {
    final subscription = _audioSubscription;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    try {
      await AndroidNativeBridge.toggleQuranAudio();
    } catch (error) {
      _showAudioError(error);
    }
  }

  Future<void> _stopAudio() async {
    try {
      await AndroidNativeBridge.stopQuranAudio();
    } catch (error) {
      _showAudioError(error);
    }
  }

  void _showAudioError(Object error) {
    if (!mounted) return;
    debugPrint('Sakeenah audio command failed: $error');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isArabic
              ? 'تعذّر التحكم في التلاوة. أعد المحاولة.'
              : 'Audio control failed. Please try again.',
        ),
      ),
    );
  }

  SakeenahV4Palette _currentPalette() => SakeenahV4Palette.fromChrono(
        mode: widget.themeMode,
        now: DateTime.now(),
      );

  void _openSettings() {
    final palette = _currentPalette();
    final effectiveMaterialStyle = palette.isGlass
        ? SakeenahMaterialStyle.glass
        : SakeenahMaterialStyle.flat;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SakeenahAccountScreen(
          locale: widget.locale,
          themeMode: widget.themeMode,
          materialStyle: effectiveMaterialStyle,
          onMaterialStyleChanged: widget.onMaterialStyleChanged,
          onLocaleChanged: widget.onLocaleChanged,
          onThemeModeChanged: widget.onThemeModeChanged,
        ),
      ),
    );
  }

  Future<void> _openPrayerTimes() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PrayerTimesScreen(
          palette: _currentPalette(),
          isArabic: _isArabic,
        ),
      ),
    );
  }

  void _openQuran() {
    final palette = _currentPalette();
    final effectiveMaterialStyle = palette.isGlass
        ? SakeenahMaterialStyle.glass
        : SakeenahMaterialStyle.flat;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SakeenahQuranReaderScreen(
          palette: palette,
          isArabic: _isArabic,
          materialStyle: effectiveMaterialStyle,
        ),
      ),
    );
  }

  void _openAdhkar({String initialCategory = 'ALL'}) {
    final palette = _currentPalette();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SakeenahAdhkarScreen(
          palette: palette,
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
    final effectiveMaterialStyle = palette.isGlass
        ? SakeenahMaterialStyle.glass
        : SakeenahMaterialStyle.flat;
    final wideLayout = MediaQuery.sizeOf(context).width >= 900;
    final navigation = _WorldDock(
      selected: _world,
      palette: palette,
      isArabic: _isArabic,
      materialStyle: effectiveMaterialStyle,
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
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          IndexedStack(
                            index: _world.index,
                        children: [
                          NowScreen(
                            palette: palette,
                            isArabic: _isArabic,
                            materialStyle: effectiveMaterialStyle,
                            onOpenQuran: _openQuran,
                            onOpenAdhkar: _openAdhkar,
                            onOpenMore: () => setState(
                              () => _world = SakeenahWorld.provisions,
                            ),
                            onOpenSettings: _openSettings,
                            onOpenPrayerTimes: _openPrayerTimes,
                          ),
                          WorshipScreen(
                            palette: palette,
                            isArabic: _isArabic,
                            materialStyle: effectiveMaterialStyle,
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
                          if (_hasActiveRecitation)
                            PositionedDirectional(
                              start: 12,
                              end: 12,
                              bottom: 12,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 560),
                                  child: SakeenahAudioMiniIsland(
                                    palette: palette,
                                    materialStyle: effectiveMaterialStyle,
                                    isArabic: _isArabic,
                                    surahNumber: _audioInteger('activeSurahNumber'),
                                    ayahNumber: _audioInteger('activeAyahNumber'),
                                    isPlaying: _audioState['isPlaying'] == true,
                                    isBuffering: _audioState['isBuffering'] == true,
                                    onOpen: _openQuran,
                                    onToggle: _toggleAudio,
                                    onStop: _stopAudio,
                                  ),
                                ),
                              ),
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
          label: isArabic ? 'الآن' : 'Today',
          icon: Icons.today_outlined,
          selectedIcon: Icons.today_rounded,
          onTap: onSelect,
        ),
        _WorldDockItem(
          world: SakeenahWorld.worship,
          selected: selected == SakeenahWorld.worship,
          palette: palette,
          label: isArabic ? 'العبادة' : 'Worship',
          icon: Icons.spa_outlined,
          selectedIcon: Icons.spa_rounded,
          onTap: onSelect,
        ),
        _WorldDockItem(
          world: SakeenahWorld.provisions,
          selected: selected == SakeenahWorld.provisions,
          palette: palette,
          label: isArabic ? 'الزاد' : 'Provisions',
          icon: Icons.auto_stories_outlined,
          selectedIcon: Icons.auto_stories_rounded,
          onTap: onSelect,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final isGlass = palette.isGlass;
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
              key: ValueKey<String>('world-dock-${world.name}'),
              container: true,
              label: label,
              button: true,
              selected: selected,
              onTap: () => onTap(world),
              child: ExcludeSemantics(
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
              ),
            );
          },
        ),
      ),
    );
  }
}
