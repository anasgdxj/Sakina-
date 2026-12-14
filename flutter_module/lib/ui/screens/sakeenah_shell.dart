import 'dart:async';
import 'package:material_ui/material_ui.dart';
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
  int _selectedSurahNumber = 1;
  int _tasbihCount = 0;
  double _qiblaAzimuth = 0;
  bool _notificationsEnabled = false;
  bool _notifPermGranted = false;
  bool _locPermGranted = false;
  bool _isAudioPlaying = false;
  int _playingSurah = 0;
  int _playingAyah = 0;

  StreamSubscription<double>? _qiblaSub;
  StreamSubscription<Map<String, dynamic>>? _audioSub;

  @override
  void initState() {
    super.initState();
    _loadOfflineState();
    _initNativeStreams();
  }

  Future<void> _loadOfflineState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _tasbihCount = prefs.getInt('tasbih_count') ?? 0;
        _selectedSurahNumber = prefs.getInt('last_surah') ?? 1;
        _notificationsEnabled = prefs.getBool('notifications_enabled') ?? false;
      });
    } catch (_) {}
    await _refreshPermissions(requestNotifications: false);
    // Refresh previously enabled reminders with a fresh device location without prompting again.
    if (!mounted || !_notificationsEnabled || !_notifPermGranted || !_locPermGranted) return;
    final location = await AndroidNativeBridge.getCurrentLocation();
    if (!mounted || location == null) return;
    await AndroidNativeBridge.schedulePrayerReminders(
      latitude: location['latitude']!,
      longitude: location['longitude']!,
      methodId: 'UMM_AL_QURA',
      languageCode: widget.currentLocale.languageCode,
      enabled: true,
    );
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
    _qiblaSub = AndroidNativeBridge.observeQiblaAzimuth().listen((deg) {
      if (mounted) setState(() => _qiblaAzimuth = deg);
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
    _qiblaSub?.cancel();
    _audioSub?.cancel();
    super.dispose();
  }

  bool get _isArabic => widget.currentLocale.languageCode == 'ar';

  Future<void> _selectSurah(int surahNumber, {bool navigateToReader = false}) async {
    setState(() {
      _selectedSurahNumber = surahNumber;
      if (navigateToReader) {
        _tabIndex = 1;
      }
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

  Future<void> _persistNotificationToggle(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notifications_enabled', enabled);
    } catch (_) {}
  }

  void _showSettingsMessage(BuildContext context, String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _toggleNotifications(BuildContext context, bool enable) async {
    if (!enable) {
      final cancelled = await AndroidNativeBridge.schedulePrayerReminders(
        latitude: 0,
        longitude: 0,
        methodId: 'UMM_AL_QURA',
        languageCode: widget.currentLocale.languageCode,
        enabled: false,
      );
      if (!mounted) return;
      setState(() => _notificationsEnabled = false);
      await _persistNotificationToggle(false);
      if (!cancelled) {
        _showSettingsMessage(
          context,
          _isArabic ? 'تعذّر إيقاف التنبيهات. حاول مرة أخرى.' : 'Could not disable reminders. Please try again.',
        );
      }
      return;
    }

    final perms = await AndroidNativeBridge.checkAndRequestPermissions(
      requestNotifications: true,
      requestLocation: true,
    );
    if (!mounted) return;
    final notificationsGranted = perms['notifications'] ?? false;
    final locationGranted = perms['location'] ?? false;
    setState(() {
      _notifPermGranted = notificationsGranted;
      _locPermGranted = locationGranted;
      _notificationsEnabled = false;
    });

    if (!notificationsGranted || !locationGranted) {
      await _persistNotificationToggle(false);
      final message = !notificationsGranted
          ? (_isArabic ? 'اسمح بالإشعارات أولاً لتفعيل تنبيهات الصلاة.' : 'Allow notifications to enable prayer reminders.')
          : (_isArabic ? 'إذن الموقع مطلوب لحساب مواقيت الصلاة في مدينتك.' : 'Location permission is required to calculate prayer times for your area.');
      _showSettingsMessage(context, message);
      return;
    }

    final location = await AndroidNativeBridge.getCurrentLocation();
    if (!mounted) return;
    if (location == null) {
      await _persistNotificationToggle(false);
      _showSettingsMessage(
        context,
        _isArabic
            ? 'تعذّر تحديد موقعك. تحقق من إعدادات الموقع ثم حاول مجدداً.'
            : 'Could not determine your location. Check location settings and try again.',
      );
      return;
    }

    final scheduled = await AndroidNativeBridge.schedulePrayerReminders(
      latitude: location['latitude']!,
      longitude: location['longitude']!,
      methodId: 'UMM_AL_QURA',
      languageCode: widget.currentLocale.languageCode,
      enabled: true,
    );
    if (!mounted) return;
    setState(() => _notificationsEnabled = scheduled);
    await _persistNotificationToggle(scheduled);
    if (!scheduled) {
      _showSettingsMessage(
        context,
        _isArabic ? 'تعذّر جدولة التنبيهات. تحقق من الأذونات وحاول مجدداً.' : 'Could not schedule reminders. Check permissions and try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakeenahSanctuaryPalette.resolve(
      mode: widget.themeMode,
      platformBrightness: MediaQuery.platformBrightnessOf(context),
    );

    final destinations = <OrbitalDestination>[
      (
        icon: Icons.wb_twilight_outlined,
        selectedIcon: Icons.wb_twilight_rounded,
        label: _isArabic ? 'المحراب' : 'Home',
      ),
      (
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
        label: _isArabic ? 'القرآن' : 'Quran',
      ),
      (
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
        label: _isArabic ? 'المرصد' : 'Prayer',
      ),
      (
        icon: Icons.spa_outlined,
        selectedIcon: Icons.spa_rounded,
        label: _isArabic ? 'الأذكار' : 'Adhkar',
      ),
      (
        icon: Icons.tune_outlined,
        selectedIcon: Icons.tune_rounded,
        label: _isArabic ? 'الإعدادات' : 'Settings',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 680;
        final miniBar = _buildMiniOrbitalAudioBar(palette);

        return Scaffold(
          backgroundColor: palette.canvas,
          extendBody: !useRail,
          bottomNavigationBar: useRail
              ? null
              : FloatingOrbitalDock(
                  palette: palette,
                  selectedIndex: _tabIndex,
                  destinations: destinations,
                  onSelect: (i) => setState(() => _tabIndex = i),
                  miniPlayer: miniBar,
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
                    onSelect: (i) => setState(() => _tabIndex = i),
                  ),
                Expanded(
                  child: Column(
                    children: [
                      if (useRail && miniBar != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 880),
                            child: miniBar,
                          ),
                        ),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 880),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              child: KeyedSubtree(
                                key: ValueKey(_tabIndex),
                                child: _buildActiveScreen(context, palette),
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
      (s) => s.number == _playingSurah,
      orElse: () => SakeenahOfflineCorpus.coreSurahs.first,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.hairline, width: 0.8),
      ),
      child: Row(
        children: [
          Icon(Icons.graphic_eq_rounded, color: palette.carmine, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isArabic
                  ? 'سورة ${surah.nameAr} • آية $_playingAyah'
                  : 'Surah ${surah.nameEn} • Ayah $_playingAyah',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.ink,
                fontSize: 12.5,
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
            tooltip: _isArabic ? 'تشغيل / إيقاف مؤقت' : 'Play / Pause',
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: AndroidNativeBridge.stopQuranAudio,
            icon: Icon(Icons.close_rounded, color: palette.inkMuted),
            tooltip: _isArabic ? 'إيقاف' : 'Stop',
          ),
        ],
      ),
    );
  }

  Widget _buildActiveScreen(BuildContext context, SakeenahSanctuaryPalette palette) {
    return switch (_tabIndex) {
      0 => HomeDashboardScreen(
          palette: palette,
          isArabic: _isArabic,
          isAudioPlaying: _isAudioPlaying,
          playingSurah: _playingSurah,
          playingAyah: _playingAyah,
          lastSurahNumber: _selectedSurahNumber,
          tasbihCount: _tasbihCount,
          onNavigateTab: (idx) => setState(() => _tabIndex = idx),
          onOpenSurah: (num) => _selectSurah(num, navigateToReader: true),
        ),
      1 => QuranReaderScreen(
          palette: palette,
          isArabic: _isArabic,
          selectedSurahNumber: _selectedSurahNumber,
          isAudioPlaying: _isAudioPlaying,
          playingSurah: _playingSurah,
          playingAyah: _playingAyah,
          onSelectSurah: _selectSurah,
        ),
      2 => PrayerQiblaScreen(
          palette: palette,
          isArabic: _isArabic,
          deviceAzimuth: _qiblaAzimuth,
          notificationsEnabled: _notificationsEnabled,
        ),
      3 => AdhkarTasbihScreen(
          palette: palette,
          isArabic: _isArabic,
          tasbihCount: _tasbihCount,
          onIncrementTasbih: _incrementTasbih,
          onResetTasbih: _resetTasbih,
        ),
      _ => SettingsScreen(
          palette: palette,
          currentLocale: widget.currentLocale,
          themeMode: widget.themeMode,
          notificationsEnabled: _notificationsEnabled,
          notifPermGranted: _notifPermGranted,
          locPermGranted: _locPermGranted,
          onLocaleChanged: widget.onLocaleChanged,
          onThemeModeChanged: widget.onThemeModeChanged,
          onToggleNotifications: (enable) => _toggleNotifications(context, enable),
          onRefreshPermissions: () => _refreshPermissions(
            requestNotifications: true,
            requestLocation: true,
          ),
        ),
    };
  }
}
