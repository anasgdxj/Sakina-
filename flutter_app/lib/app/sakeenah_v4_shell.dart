import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/bridge/android_native_bridge.dart';

import '../core/theme/sakeenah_theme.dart';

import '../data/quran_reader_store.dart';
import '../design/sakeenah_v4_tokens.dart';
import '../features/account/account_screen.dart';
import '../features/now/now_screen.dart';
import '../features/provisions/provisions_screen.dart';
import '../features/worship/adhkar/adhkar_screen.dart';
import '../features/worship/prayer/prayer_times_screen.dart';
import '../ui/screens/quran_reader_screen.dart';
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
  StreamSubscription<Map<String, dynamic>>? _audioSubscription;
  Map<String, dynamic> _audioState = const <String, dynamic>{};
  int _selectedSurahNumber = 1;
  int _quranReadRefreshToken = 0;
  Timer? _chronoTimer;
  String? _dismissedAudioError;

  bool get _isArabic => widget.locale.languageCode == 'ar';
  bool get _hasActiveAudio {
    final activeSurah = _audioState['activeSurahNumber'];
    return activeSurah is num && activeSurah.toInt() > 0;
  }

  @override
  void initState() {
    super.initState();
    _scheduleChronoRefresh();
    _audioSubscription = AndroidNativeBridge.observeAudioState().listen(
      (event) {
        if (!mounted) return;
        setState(() => _audioState = Map<String, dynamic>.from(event));
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              _isArabic
                  ? 'تعذّر تحديث حالة التلاوة.'
                  : 'Could not update recitation status.',
            ),
          ),
        );
      },
    );
  }

  @override
  void didUpdateWidget(covariant SakeenahV4Shell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.themeMode != widget.themeMode) {
      _scheduleChronoRefresh();
    }
  }

  void _scheduleChronoRefresh() {
    _chronoTimer?.cancel();
    if (widget.themeMode != SakeenahThemeMode.system) return;
    final now = DateTime.now();
    final boundaries = <DateTime>[
      DateTime(now.year, now.month, now.day, 5),
      DateTime(now.year, now.month, now.day, 10),
      DateTime(now.year, now.month, now.day, 16),
      DateTime(now.year, now.month, now.day, 19),
    ];
    final upcoming = boundaries.where((time) => time.isAfter(now)).toList();
    final next = upcoming.isNotEmpty
        ? upcoming.first
        : DateTime(now.year, now.month, now.day + 1, 5);
    _chronoTimer = Timer(next.difference(now), () {
      if (!mounted || widget.themeMode != SakeenahThemeMode.system) return;
      setState(() {});
      _scheduleChronoRefresh();
    });
  }

  @override
  void dispose() {
    _chronoTimer?.cancel();
    _audioSubscription?.cancel();
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    try {
      await AndroidNativeBridge.toggleQuranAudio();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            _isArabic ? 'تعذّر تغيير حالة التلاوة.' : 'Could not change playback state.',
          ),
        ),
      );
    }
  }

  Future<void> _stopAudio() async {
    try {
      await AndroidNativeBridge.stopQuranAudio();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            _isArabic ? 'تعذّر إيقاف التلاوة.' : 'Could not stop recitation.',
          ),
        ),
      );
    }
  }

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

  void _openQuran() => unawaited(_openQuranReader());

  Future<void> _openQuranReader() async {
    var selectedSurah = _selectedSurahNumber;
    var selectedAyah = 1;
    try {
      final lastRead = await QuranReaderStore.loadLastRead();
      final savedSurah = lastRead?['surah'];
      final savedAyah = lastRead?['ayah'];
      if (savedSurah is int && savedSurah >= 1 && savedSurah <= 114) {
        selectedSurah = savedSurah;
      }
      if (savedAyah is int && savedAyah >= 1) {
        selectedAyah = savedAyah;
      }
    } catch (_) {
      // Keep the last valid in-memory surah when local progress is unavailable.
    }
    if (!mounted) return;
    setState(() => _selectedSurahNumber = selectedSurah);

    final audioStream = AndroidNativeBridge.observeAudioState();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamBuilder<Map<String, dynamic>>(
          stream: audioStream,
          initialData: _audioState,
          builder: (context, snapshot) {
            final state = snapshot.data ?? _audioState;
            final nativeError = state['errorMessage']?.toString();
            final visibleError = nativeError == _dismissedAudioError
                ? null
                : nativeError;
            final legacyPalette = SakeenahSanctuaryPalette.resolve(
              mode: widget.themeMode,
              platformBrightness:
                  widget.themeMode == SakeenahThemeMode.obsidianNight
                      ? Brightness.dark
                      : Brightness.light,
              now: DateTime.now(),
            );
            return QuranReaderScreen(
              palette: legacyPalette,
              isArabic: _isArabic,
              selectedSurahNumber: _selectedSurahNumber,
              selectedAyahNumber: selectedAyah,
              isAudioPlaying: state['isPlaying'] == true,
              playingSurah:
                  (state['activeSurahNumber'] as num?)?.toInt() ?? 0,
              playingAyah:
                  (state['activeAyahNumber'] as num?)?.toInt() ?? 0,
              audioErrorMessage: visibleError,
              onDismissAudioError: () {
                if (!mounted) return;
                setState(() => _dismissedAudioError = nativeError);
              },
              onSelectSurah: (number) {
                if (!mounted || number < 1 || number > 114) return;
                setState(() => _selectedSurahNumber = number);
              },
            );
          },
        ),
      ),
    );
    if (mounted) {
      setState(() => _quranReadRefreshToken++);
    }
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
                    themeMode: widget.themeMode,
                    onThemeModeChanged: widget.onThemeModeChanged,
                    onMaterialStyleChanged: widget.onMaterialStyleChanged,
                    refreshToken: _quranReadRefreshToken,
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
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_hasActiveAudio)
            SakeenahDynamicAudioIsland(
              state: _audioState,
              palette: palette,
              isArabic: _isArabic,
              materialStyle: widget.materialStyle,
              onToggle: _toggleAudio,
              onStop: _stopAudio,
              onOpen: _openQuran,
            ),
          _WorldDock(
            selected: _world,
            palette: palette,
            isArabic: _isArabic,
            materialStyle: widget.materialStyle,
            onSelect: (world) => setState(() => _world = world),
          ),
        ],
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

class SakeenahDynamicAudioIsland extends StatelessWidget {
  final Map<String, dynamic> state;
  final SakeenahV4Palette palette;
  final bool isArabic;
  final SakeenahMaterialStyle materialStyle;
  final VoidCallback onToggle;
  final VoidCallback onStop;
  final VoidCallback onOpen;

  const SakeenahDynamicAudioIsland({
    super.key,
    required this.state,
    required this.palette,
    required this.isArabic,
    required this.materialStyle,
    required this.onToggle,
    required this.onStop,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final surah = (state['activeSurahNumber'] as num?)?.toInt() ?? 0;
    final ayah = (state['activeAyahNumber'] as num?)?.toInt() ?? 0;
    if (surah < 1 || surah > 114) return const SizedBox.shrink();

    final playing = state['isPlaying'] == true;
    final buffering = state['isBuffering'] == true;
    final glass = materialStyle == SakeenahMaterialStyle.glass;
    final foreground = glass ? palette.canvas : palette.ink;
    final background = glass ? palette.ink.withValues(alpha: 0.94) : palette.surfaceRaised;

    Widget island = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(34),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsetsDirectional.fromSTEB(15, 8, 10, 8),
          decoration: BoxDecoration(
            color: background,
            gradient: glass
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.ink.withValues(alpha: 0.98),
                      palette.ink.withValues(alpha: 0.88),
                    ],
                  )
                : null,
            borderRadius: BorderRadius.circular(34),
            border: Border.all(
              color: glass
                  ? palette.canvas.withValues(alpha: 0.18)
                  : palette.line,
              width: 0.8,
            ),
            boxShadow: glass
                ? [
                    BoxShadow(
                      color: palette.ink.withValues(alpha: 0.16),
                      blurRadius: 22,
                      offset: const Offset(0, 7),
                    ),
                    BoxShadow(
                      color: palette.canvas.withValues(alpha: 0.11),
                      blurRadius: 0,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: palette.copper.withValues(alpha: glass ? 0.22 : 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.copper.withValues(alpha: 0.45)),
                ),
                child: Icon(Icons.graphic_eq_rounded, color: glass ? palette.canvas : palette.copper, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'تلاوة القرآن' : 'Quran recitation',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isArabic ? 'سورة $surah · الآية $ayah' : 'Surah $surah · Ayah $ayah',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground.withValues(alpha: 0.72),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: buffering
                    ? (isArabic ? 'جارٍ التحميل' : 'Buffering')
                    : playing
                        ? (isArabic ? 'إيقاف مؤقت' : 'Pause recitation')
                        : (isArabic ? 'استئناف التلاوة' : 'Resume recitation'),
                visualDensity: VisualDensity.compact,
                onPressed: onToggle,
                icon: buffering
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: foreground,
                        ),
                      )
                    : Icon(
                        playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: foreground,
                        size: 23,
                      ),
              ),
              IconButton(
                tooltip: isArabic ? 'إنهاء التلاوة' : 'Stop recitation',
                visualDensity: VisualDensity.compact,
                onPressed: onStop,
                icon: Icon(Icons.close_rounded, color: foreground.withValues(alpha: 0.76), size: 20),
              ),
            ],
          ),
        ),
      ),
    );

    if (glass) {
      island = ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: island,
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 7, 16, 5),
          child: island,
        ),
      ),
    );
  }
}
