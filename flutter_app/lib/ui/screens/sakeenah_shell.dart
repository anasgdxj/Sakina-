import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../widgets/orbital_dock.dart';
import 'adhkar_tasbih_screen.dart';
import 'home_dashboard_screen.dart';
import 'prayer_qibla_screen.dart';
import 'quran_reader_screen.dart';
import 'settings_screen.dart';

class SakeenahShell extends StatefulWidget {
  final Locale currentLocale;
  final SakeenahThemeMode themeMode;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<SakeenahThemeMode> onThemeModeChanged;

  const SakeenahShell({
    super.key,
    required this.currentLocale,
    required this.themeMode,
    required this.onLocaleChanged,
    required this.onThemeModeChanged,
  });

  @override
  State<SakeenahShell> createState() => _SakeenahShellState();
}

class _SakeenahShellState extends State<SakeenahShell> {
  int _tabIndex = 0;
  int _observatorySection = 0;
  int _selectedSurahNumber = 1;
  int _tasbihCount = 0;
  double _qiblaAzimuth = 0;
  bool _notificationsEnabled = true;
  bool _notifPermGranted = false;
  bool _locPermGranted = false;
  bool _isAudioPlaying = false;
  bool _settingsOpen = false;
  int _playingSurah = 0;
  int _playingAyah = 0;
  DateTime _now = DateTime.now();

  StreamSubscription<double>? _qiblaSub;
  StreamSubscription<Map<String, dynamic>>? _audioSub;
  Timer? _chronoTimer;

  @override
  void initState() {
    super.initState();
    _loadOfflineState();
    _initNativeStreams();
    _chronoTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  Future<void> _loadOfflineState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _tasbihCount = prefs.getInt('tasbih_count') ?? 0;
        _selectedSurahNumber = prefs.getInt('last_surah') ?? 1;
        _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
      });
    } catch (_) {}
    await _refreshPermissions(requestNotifications: false);
  }

  Future<void> _refreshPermissions({
    bool requestNotifications = false,
    bool requestLocation = false,
  }) async {
    final perms = await AndroidNativeBridge.checkAndRequestPermissions(
      requestNotifications: requestNotifications,
      requestLocation: requestLocation,
    );
    if (!mounted) return;
    setState(() {
      _notifPermGranted = perms['notifications'] ?? false;
      _locPermGranted = perms['location'] ?? false;
    });
  }

  void _initNativeStreams() {
    _qiblaSub = AndroidNativeBridge.observeQiblaAzimuth().listen((degrees) {
      if (mounted) setState(() => _qiblaAzimuth = degrees);
    });
    _audioSub = AndroidNativeBridge.observeAudioState().listen((state) {
      if (!mounted) return;
      setState(() {
        _isAudioPlaying = state['isPlaying'] == true;
        _playingSurah = (state['activeSurahNumber'] as num?)?.toInt() ?? 0;
        _playingAyah = (state['activeAyahNumber'] as num?)?.toInt() ?? 0;
      });
    });
  }

  @override
  void dispose() {
    _chronoTimer?.cancel();
    _qiblaSub?.cancel();
    _audioSub?.cancel();
    super.dispose();
  }

  bool get _isArabic => widget.currentLocale.languageCode == 'ar';

  void _handleHomeNavigation(int index) {
    setState(() {
      _settingsOpen = index == 4;
      if (index == 3) {
        _tabIndex = 2;
        _observatorySection = 1;
      } else if (index == 2) {
        _tabIndex = 2;
        _observatorySection = 0;
      } else if (index == 1) {
        _tabIndex = 1;
      } else if (index == 0) {
        _tabIndex = 0;
      }
    });
  }

  void _selectWorld(int index) {
    setState(() {
      _tabIndex = index;
      _settingsOpen = false;
    });
  }

  Future<void> _selectSurah(int surahNumber, {bool navigateToReader = false}) async {
    setState(() {
      _selectedSurahNumber = surahNumber;
      _settingsOpen = false;
      if (navigateToReader) _tabIndex = 1;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('last_surah', surahNumber);
    } catch (_) {}
  }

  Future<void> _incrementTasbih() async {
    final next = _tasbihCount + 1;
    setState(() => _tasbihCount = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('tasbih_count', next);
    } catch (_) {}
  }

  Future<void> _resetTasbih() async {
    setState(() => _tasbihCount = 0);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('tasbih_count', 0);
    } catch (_) {}
  }

  Future<void> _toggleNotifications(bool enable) async {
    final permissions = await AndroidNativeBridge.checkAndRequestPermissions(
      requestNotifications: enable,
    );
    if (!mounted) return;
    final granted = permissions['notifications'] ?? false;
    setState(() {
      _notifPermGranted = granted;
      _notificationsEnabled = enable && granted;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notifications_enabled', _notificationsEnabled);
    } catch (_) {}
    await AndroidNativeBridge.schedulePrayerReminders(
      latitude: 21.4225,
      longitude: 39.8262,
      methodId: 'UMM_AL_QURA',
      languageCode: widget.currentLocale.languageCode,
      enabled: _notificationsEnabled,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakeenahSanctuaryPalette.resolve(
      mode: widget.themeMode,
      platformBrightness: MediaQuery.platformBrightnessOf(context),
      now: _now,
    );
    final destinations = <OrbitalDestination>[
      (
        icon: Icons.blur_on_outlined,
        selectedIcon: Icons.blur_on_rounded,
        label: _isArabic ? 'اللحظة' : 'Moment',
      ),
      (
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
        label: _isArabic ? 'المصحف والأثر' : 'Quran & Reflections',
      ),
      (
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
        label: _isArabic ? 'المرصد والسكينة' : 'Observatory',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 680;
        final miniPlayer = _buildMiniOrbitalAudioBar(palette);

        return Scaffold(
          backgroundColor: palette.canvas,
          extendBody: !useRail,
          bottomNavigationBar: useRail
              ? null
              : FloatingOrbitalDock(
                  palette: palette,
                  selectedIndex: _tabIndex,
                  destinations: destinations,
                  onSelect: _selectWorld,
                  miniPlayer: miniPlayer,
                ),
          body: SafeArea(
            bottom: false,
            child: Row(
              children: [
                if (useRail)
                  SanctuaryNavigationRail(
                    palette: palette,
                    selectedIndex: _tabIndex,
                    destinations: destinations,
                    onSelect: _selectWorld,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      if (useRail && miniPlayer != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 880),
                            child: miniPlayer,
                          ),
                        ),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 880),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: KeyedSubtree(
                                key: ValueKey('$_tabIndex-$_observatorySection-$_settingsOpen'),
                                child: _buildActiveScreen(palette),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget? _buildMiniOrbitalAudioBar(SakeenahSanctuaryPalette palette) {
    if (_playingSurah <= 0 && !_isAudioPlaying) return null;
    final surah = SakeenahOfflineCorpus.coreSurahs.firstWhere(
      (item) => item.number == _playingSurah,
      orElse: () => SakeenahOfflineCorpus.coreSurahs.first,
    );

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 8, 4),
      decoration: BoxDecoration(
        color: palette.dockBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.hairline, width: 0.65),
      ),
      child: Row(
        children: [
          Icon(Icons.graphic_eq_rounded, color: palette.carmine, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isArabic
                  ? 'سورة ' + surah.nameAr + ' · آية ' + _playingAyah.toString()
                  : 'Surah ' + surah.nameEn + ' · Ayah ' + _playingAyah.toString(),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: AndroidNativeBridge.toggleQuranAudio,
            icon: Icon(
              _isAudioPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: palette.terracotta,
            ),
            tooltip: _isArabic ? 'تشغيل أو إيقاف مؤقت' : 'Play or pause',
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: AndroidNativeBridge.stopQuranAudio,
            icon: Icon(Icons.close_rounded, color: palette.inkMuted),
            tooltip: _isArabic ? 'إيقاف التلاوة' : 'Stop playback',
          ),
        ],
      ),
    );
  }

  Widget _buildActiveScreen(SakeenahSanctuaryPalette palette) {
    if (_settingsOpen) {
      return SettingsScreen(
        palette: palette,
        currentLocale: widget.currentLocale,
        themeMode: widget.themeMode,
        notificationsEnabled: _notificationsEnabled,
        notifPermGranted: _notifPermGranted,
        locPermGranted: _locPermGranted,
        onLocaleChanged: widget.onLocaleChanged,
        onThemeModeChanged: widget.onThemeModeChanged,
        onToggleNotifications: _toggleNotifications,
        onRefreshPermissions: () => _refreshPermissions(
          requestNotifications: true,
          requestLocation: true,
        ),
      );
    }

    switch (_tabIndex) {
      case 0:
        return HomeDashboardScreen(
          palette: palette,
          isArabic: _isArabic,
          isAudioPlaying: _isAudioPlaying,
          playingSurah: _playingSurah,
          playingAyah: _playingAyah,
          lastSurahNumber: _selectedSurahNumber,
          tasbihCount: _tasbihCount,
          onNavigateTab: _handleHomeNavigation,
          onOpenSurah: (number) => _selectSurah(number, navigateToReader: true),
        );
      case 1:
        return QuranReaderScreen(
          palette: palette,
          isArabic: _isArabic,
          selectedSurahNumber: _selectedSurahNumber,
          isAudioPlaying: _isAudioPlaying,
          playingSurah: _playingSurah,
          playingAyah: _playingAyah,
          onSelectSurah: _selectSurah,
        );
      default:
        return Column(
          children: [
            _buildObservatorySwitch(palette),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(_observatorySection),
                  child: _observatorySection == 0
                      ? PrayerQiblaScreen(
                          palette: palette,
                          isArabic: _isArabic,
                          deviceAzimuth: _qiblaAzimuth,
                          notificationsEnabled: _notificationsEnabled,
                        )
                      : AdhkarTasbihScreen(
                          palette: palette,
                          isArabic: _isArabic,
                          tasbihCount: _tasbihCount,
                          onIncrementTasbih: _incrementTasbih,
                          onResetTasbih: _resetTasbih,
                        ),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildObservatorySwitch(SakeenahSanctuaryPalette palette) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 3),
      child: Container(
        height: 43,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: palette.surfaceMuted.withValues(alpha: 0.48),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: [
            _observatoryChoice(
              palette: palette,
              label: _isArabic ? 'المرصد والقبلة' : 'Prayer & Qibla',
              icon: Icons.explore_outlined,
              selected: _observatorySection == 0,
              onTap: () => setState(() => _observatorySection = 0),
            ),
            _observatoryChoice(
              palette: palette,
              label: _isArabic ? 'السكينة والذكر' : 'Remembrance',
              icon: Icons.blur_circular_outlined,
              selected: _observatorySection == 1,
              onTap: () => setState(() => _observatorySection = 1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _observatoryChoice({
    required SakeenahSanctuaryPalette palette,
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: selected ? palette.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: selected ? palette.carmine : palette.inkMuted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? palette.ink : palette.inkMuted,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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
