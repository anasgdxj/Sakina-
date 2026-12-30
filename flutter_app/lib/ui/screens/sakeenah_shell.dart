import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../../data/sakeenah_backup_repository.dart';
import '../widgets/orbital_dock.dart';
import '../widgets/sanctuary_bottom_nav.dart';
import '../../core/theme/sanctuary_v3_tokens.dart';
import 'adhkar_tasbih_screen.dart';
import 'home_dashboard_screen.dart';
import 'prayer_qibla_screen.dart';
import 'quran_reader_screen.dart';
import 'settings_screen.dart';
import 'islamic_library_screen.dart';
import 'assistant_screen.dart';
import 'habits_screen.dart';
import 'more_hub_screen.dart';
import 'share_card_designer_screen.dart';
import 'advanced_features_screen.dart';
import 'plus_screen.dart';
import 'observatory_sakinah_hub_screen.dart';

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

class _SakeenahShellState extends State<SakeenahShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  List<PrayerTimeSlot> _homePrayerSchedule = const [];
  String _homePrayerLocationLabel = 'مكة المكرمة · مرجع احتياطي';
  bool _homePrayerLoading = true;
  String? _homePrayerError;
  bool _homePrayerUsesDeviceLocation = false;
  int _homePrayerUtcOffsetMinutes = 180;
  int _selectedSurahNumber = 1;
  int _tasbihCount = 0;
  bool _installedFromPlay = false;
  bool _smartHapticsEnabled = true;
  double _qiblaAzimuth = 0;
  String? _qiblaError = 'QIBLA_LOCATION_REQUIRED';
  bool _notificationsEnabled = false;
  bool _notifPermGranted = false;
  bool _locPermGranted = false;
  bool _isAudioPlaying = false;
  String? _audioErrorMessage;
  int _playingSurah = 0;
  int _playingAyah = 0;
  int _screenRevision = 0;
  bool _backupBusy = false;
  bool _accountBusy = false;
  Map<String, dynamic> _accountStatus = const <String, dynamic>{'signedIn': false};
  bool _appUpdateBusy = false;
  Map<String, dynamic>? _appUpdateStatus;
  String? _backupFeedback;
  bool _backupFeedbackIsError = false;
  bool _floatingAdhkarEnabled = false;
  double _floatingAdhkarRight = 16;
  double _floatingAdhkarBottom = 104;
  final SakeenahBackupRepository _backupRepository = SakeenahBackupRepository();

  StreamSubscription<double>? _qiblaSub;
  StreamSubscription<Map<String, dynamic>>? _audioSub;
  StreamSubscription<String>? _shortcutSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadOfflineState();
    AndroidNativeBridge.plusInstallSource().then((source) {
      if (mounted && source == 'play') setState(() => _installedFromPlay = true);
    }).catchError((_) {});
    _loadGoogleAccountStatus();
    _initNativeStreams();
    _initShortcutNavigation();
  }

  Future<void> _loadOfflineState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _tasbihCount = prefs.getInt('tasbih_count') ?? 0;
        _smartHapticsEnabled = prefs.getBool('smart_haptics_enabled') ?? true;
        _selectedSurahNumber = prefs.getInt('last_surah') ?? 1;
        _notificationsEnabled = prefs.getBool('notifications_enabled') ?? false;
        _floatingAdhkarEnabled = prefs.getBool('floating_adhkar_enabled') ?? false;
      });
    } catch (_) {}
    try {
      await _refreshPermissions(requestNotifications: false);
    } catch (error, stackTrace) {
      // Permission status is optional; it must never block offline prayer calculations.
      debugPrint('Permission status is temporarily unavailable: $error');
      if (kDebugMode) debugPrintStack(stackTrace: stackTrace);
    }
    await _loadHomePrayerData();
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

  Future<void> _loadHomePrayerData() async {
    if (!mounted) return;
    setState(() {
      _homePrayerLoading = true;
      _homePrayerError = null;
    });
    try {
      SharedPreferences? prefs;
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (error) {
        debugPrint('SharedPreferences unavailable for home prayer settings: $error');
      }
      Map<String, dynamic>? nativeFallback;
      if (prefs == null) {
        try {
          final saved = await AndroidNativeBridge.getPrayerPreferences();
          final latitudeValue = saved['latitude'];
          final longitudeValue = saved['longitude'];
          if (saved['hasExplicitLocation'] == true &&
              latitudeValue is num &&
              longitudeValue is num &&
              latitudeValue.toDouble().isFinite &&
              longitudeValue.toDouble().isFinite &&
              latitudeValue >= -90 &&
              latitudeValue <= 90 &&
              longitudeValue >= -180 &&
              longitudeValue <= 180) {
            nativeFallback = saved;
          }
        } catch (error) {
          debugPrint('Native prayer settings fallback is unavailable: $error');
        }
      }
      // Migrate the previous Kotlin DataStore settings once when Flutter has no local city yet.
      if (prefs != null &&
          (!prefs.containsKey('prayer_latitude') ||
              !prefs.containsKey('prayer_longitude'))) {
        try {
          final saved = await AndroidNativeBridge.getPrayerPreferences();
          final hasExplicitLocation = saved['hasExplicitLocation'] == true;
          final latitudeValue = saved['latitude'];
          final longitudeValue = saved['longitude'];
          if (hasExplicitLocation &&
              latitudeValue is num &&
              longitudeValue is num &&
              latitudeValue.toDouble().isFinite &&
              longitudeValue.toDouble().isFinite &&
              latitudeValue >= -90 &&
              latitudeValue <= 90 &&
              longitudeValue >= -180 &&
              longitudeValue <= 180) {
            final useDeviceTimeZone = saved['usesDeviceTimeZone'] == true;
            final savedCityName = saved['cityName']?.toString().trim() ?? 'Makkah';
            final normalizedCityName = savedCityName.toLowerCase();
            final usesCurrentLocation = const {
              'موقعي الحالي',
              'current location',
              'آخر موقع محفوظ',
              'last saved location',
            }.contains(normalizedCityName);
            await prefs.setDouble('prayer_latitude', latitudeValue.toDouble());
            await prefs.setDouble('prayer_longitude', longitudeValue.toDouble());
            await prefs.setString(
              'prayer_method',
              saved['methodId']?.toString() ?? 'UMM_AL_QURA',
            );
            await prefs.setString(
              'prayer_timezone_id',
              saved['timeZoneId']?.toString() ?? 'Asia/Riyadh',
            );
            await prefs.setBool('prayer_uses_device_timezone', useDeviceTimeZone);
            await prefs.setBool('prayer_uses_device_location', usesCurrentLocation);
            await prefs.setString(
              'prayer_city_name',
              savedCityName,
            );
            await prefs.setBool(
              'notifications_enabled',
              saved['notificationsEnabled'] == true,
            );
          }
        } catch (migrationError) {
          debugPrint('Prayer settings migration was skipped: $migrationError');
        }
      }
      // Older builds may have stored coordinates as ints. Read any numeric type safely.
      final latitudeValue = prefs?.get('prayer_latitude') ?? nativeFallback?['latitude'];
      final longitudeValue = prefs?.get('prayer_longitude') ?? nativeFallback?['longitude'];
      final latitude = latitudeValue is num ? latitudeValue.toDouble() : 21.4225;
      final longitude = longitudeValue is num ? longitudeValue.toDouble() : 39.8262;
      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        throw const FormatException('Saved prayer coordinates are invalid.');
      }

      const supportedMethods = <String>{
        'UMM_AL_QURA', 'MWL', 'ISNA', 'EGYPT', 'DIYANET', 'KARACHI',
      };
      final savedMethod = prefs?.get('prayer_method') ?? nativeFallback?['methodId'];
      final methodId = savedMethod is String && supportedMethods.contains(savedMethod)
          ? savedMethod
          : 'UMM_AL_QURA';
      final savedTimeZone = prefs?.get('prayer_timezone_id') ?? nativeFallback?['timeZoneId'];
      final timeZoneId = savedTimeZone is String && savedTimeZone.trim().isNotEmpty
          ? savedTimeZone.trim()
          : 'Asia/Riyadh';
      var usesDeviceTimeZone =
          prefs?.get('prayer_uses_device_timezone') == true ||
              nativeFallback?['usesDeviceTimeZone'] == true;

      late final ({
        Map<String, Map<String, dynamic>> prayers,
        int currentLocalMinutes,
        int utcOffsetMinutes,
      }) result;
      try {
        result = await AndroidNativeBridge.calculatePrayerTimes(
          latitude: latitude,
          longitude: longitude,
          methodId: methodId,
          timeZoneId: timeZoneId,
          usesDeviceTimeZone: usesDeviceTimeZone,
        );
      } catch (primaryError) {
        debugPrint('Prayer calculation with saved time zone failed: $primaryError');
        // Retry with Android's current device zone, preserving the selected coordinates.
        result = await AndroidNativeBridge.calculatePrayerTimes(
          latitude: latitude,
          longitude: longitude,
          methodId: methodId,
          timeZoneId: 'UTC',
          usesDeviceTimeZone: true,
        );
        if (prefs != null) {
          await prefs.setBool('prayer_uses_device_timezone', true);
        }
      }

      const labels = <String, (String, String)>{
        'FAJR': ('الفجر', 'Fajr'),
        'SUNRISE': ('الشروق', 'Sunrise'),
        'DHUHR': ('الظهر', 'Dhuhr'),
        'ASR': ('العصر', 'Asr'),
        'MAGHRIB': ('المغرب', 'Maghrib'),
        'ISHA': ('العشاء', 'Isha'),
      };
      final schedule = result.prayers.entries.map((entry) {
        final label = labels[entry.key];
        if (label == null) {
          throw FormatException('Unexpected prayer key: ${entry.key}');
        }
        final time = entry.value['time'];
        final minutes = entry.value['minutes'];
        if (time is! String || minutes is! num) {
          throw const FormatException('Native prayer time payload is invalid.');
        }
        return PrayerTimeSlot(
          id: entry.key,
          nameAr: label.$1,
          nameEn: label.$2,
          formattedTime: time,
          minutesOfDay: minutes.toInt(),
        );
      }).toList()
        ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));

      if (schedule.where((slot) => slot.id != 'SUNRISE').length != 5) {
        throw const FormatException('Native prayer schedule is incomplete.');
      }
      if (!mounted) return;
      setState(() {
        _homePrayerSchedule = schedule;
        final savedLocationName =
            prefs?.get('prayer_city_name') ?? nativeFallback?['cityName'];
        _homePrayerLocationLabel =
            savedLocationName is String && savedLocationName.trim().isNotEmpty
                ? savedLocationName
                : (_isArabic ? 'مكة المكرمة · مرجع احتياطي' : 'Makkah · fallback');
        final nativeLocationName = nativeFallback?['cityName'];
        final nativeUsesDeviceLocation = nativeLocationName is String &&
            const {
              'موقعي الحالي',
              'current location',
              'آخر موقع محفوظ',
              'last saved location',
            }.contains(nativeLocationName.trim().toLowerCase());
        _homePrayerUsesDeviceLocation =
            prefs?.get('prayer_uses_device_location') == true ||
                nativeUsesDeviceLocation;
        _homePrayerUtcOffsetMinutes = result.utcOffsetMinutes;
        _homePrayerLoading = false;
        _homePrayerError = null;
      });
    } catch (error, stackTrace) {
      debugPrint('Unable to load home prayer schedule: $error');
      if (kDebugMode) debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _homePrayerSchedule = const [];
        _homePrayerLoading = false;
        final diagnostic = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
        _homePrayerError = diagnostic.isEmpty
            ? error.runtimeType.toString()
            : (diagnostic.length > 180 ? diagnostic.substring(0, 180) : diagnostic);
      });
    }
  }

  void _initNativeStreams() {
    _audioSub = AndroidNativeBridge.observeAudioState().listen((state) {
      if (!mounted) return;
      setState(() {
        _isAudioPlaying = state['isPlaying'] == true;
        _playingSurah = (state['activeSurahNumber'] as num?)?.toInt() ?? 0;
        _playingAyah = (state['activeAyahNumber'] as num?)?.toInt() ?? 0;
        final error = state['errorMessage'];
        _audioErrorMessage = error is String && error.trim().isNotEmpty
            ? error.trim()
            : null;
      });
    }, onError: (Object error, [StackTrace? stackTrace]) {
      if (!mounted) return;
      setState(() {
        _audioErrorMessage = 'Audio state channel failed: $error';
      });
    });
  }

  Future<void> _subscribeQiblaStream(double latitude, double longitude) async {
    final validCoordinates = latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
    if (!validCoordinates) {
      if (mounted) {
        setState(() => _qiblaError = 'QIBLA_LOCATION_REQUIRED');
      }
      return;
    }

    await _qiblaSub?.cancel();
    if (!mounted) return;
    setState(() => _qiblaError = null);

    _qiblaSub = AndroidNativeBridge.observeQiblaAzimuth(
      latitude: latitude,
      longitude: longitude,
    ).listen(
      (degrees) {
        if (!mounted) return;
        setState(() {
          _qiblaAzimuth = degrees;
          _qiblaError = null;
        });
      },
      onError: (Object error, [StackTrace? stackTrace]) {
        if (!mounted) return;
        final code = error is PlatformException ? error.code : '';
        debugPrint('Sakeenah Qibla sensor stream failed: $error');
        setState(() {
          _qiblaError = code == 'QIBLA_LOCATION_REQUIRED'
              ? 'QIBLA_LOCATION_REQUIRED'
              : 'QIBLA_SENSOR_UNAVAILABLE';
        });
      },
    );
  }

  void _initShortcutNavigation() {
    _shortcutSub = AndroidNativeBridge.observeShortcutDestinations().listen(
      _navigateFromShortcut,
      onError: (_) {
        // Unsupported launchers and previews must not interrupt normal navigation.
      },
    );
    unawaited(_loadInitialShortcut());
  }

  Future<void> _loadInitialShortcut() async {
    try {
      final destination = await AndroidNativeBridge.getLaunchDestination();
      if (destination != null) _navigateFromShortcut(destination);
    } catch (_) {
      // Launcher shortcuts are an optional Android capability.
    }
  }

  void _navigateFromShortcut(String destination) {
    final tab = switch (destination) {
      'quran' || 'quran_resume' => 1,
      'prayer' => 2,
      'adhkar' || 'adhkar_morning' || 'adhkar_evening' || 'dhikr' || 'tasbih' => 3,
      'assistant' => 6,
      'habits' => 7,
      'khushu' => 10,
      'plus' => 12,
      _ => null,
    };
    if (tab == null || !mounted) return;
    setState(() => _tabIndex = tab);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncTasbihFromStorage());
      unawaited(_loadHomePrayerData());
      unawaited(AndroidNativeBridge.refreshHomeWidgets());
    }
  }

  Future<void> _toggleFloatingAdhkar(bool enabled) async {
    setState(() => _floatingAdhkarEnabled = enabled);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('floating_adhkar_enabled', enabled);
    } catch (_) {}
  }

  Widget _buildFloatingAdhkar(SakeenahSanctuaryPalette palette) {
    final maxRight = (MediaQuery.sizeOf(context).width - 178).clamp(8.0, 10000.0);
    final maxBottom = (MediaQuery.sizeOf(context).height - 150).clamp(72.0, 10000.0);
    final right = _floatingAdhkarRight.clamp(8.0, maxRight);
    final bottom = _floatingAdhkarBottom.clamp(72.0, maxBottom);
    return Positioned(
      right: right,
      bottom: bottom,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _floatingAdhkarRight = (_floatingAdhkarRight - details.delta.dx).clamp(8.0, maxRight);
            _floatingAdhkarBottom = (_floatingAdhkarBottom - details.delta.dy).clamp(72.0, maxBottom);
          });
        },
        child: Material(
          color: palette.surface,
          elevation: 8,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(7, 5, 6, 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: palette.terracotta.withValues(alpha: .55)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: _isArabic ? 'إضافة تسبيحة' : 'Add tasbih',
                  onPressed: _incrementTasbih,
                  icon: Icon(Icons.add_circle_rounded, color: palette.terracotta, size: 28),
                ),
                Text(
                  '$_tasbihCount',
                  style: TextStyle(color: palette.ink, fontWeight: FontWeight.w900, fontSize: 14),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: _isArabic ? 'إخفاء العداد' : 'Hide counter',
                  onPressed: () => _toggleFloatingAdhkar(false),
                  icon: Icon(Icons.close_rounded, color: palette.inkMuted, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _syncTasbihFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final storedCount = prefs.getInt('tasbih_count') ?? 0;
      if (!mounted || storedCount == _tasbihCount) return;
      setState(() => _tasbihCount = storedCount);
      unawaited(AndroidNativeBridge.refreshHomeWidgets());
    } catch (_) {
      // Keep the visible counter stable if local storage is temporarily unavailable.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _qiblaSub?.cancel();
    _audioSub?.cancel();
    _shortcutSub?.cancel();
    super.dispose();
  }

  void _navigateToTab(int index) {
    if (!mounted) return;
    setState(() => _tabIndex = index);
    if (index == 0) unawaited(_loadHomePrayerData());
  }

  void _selectWorld(int index) {
    final nextPage = switch (index) {
      0 => 0,
      1 => 1,
      _ => 11,
    };
    setState(() => _tabIndex = nextPage);
    if (nextPage == 0) unawaited(_loadHomePrayerData());
  }

  int get _selectedWorldIndex {
    if (_tabIndex == 0) return 0;
    if (_tabIndex == 1 || _tabIndex == 4) return 1;
    return 2;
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
    unawaited(AndroidNativeBridge.refreshHomeWidgets());
  }

  Future<void> _toggleSmartHaptics(bool enabled) async {
    if (!mounted) return;
    setState(() => _smartHapticsEnabled = enabled);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('smart_haptics_enabled', enabled);
    } catch (_) {}
  }

  Future<void> _resetTasbih() async {
    setState(() => _tasbihCount = 0);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('tasbih_count', 0);
    } catch (_) {}
    unawaited(AndroidNativeBridge.refreshHomeWidgets());
  }

  Future<void> _loadGoogleAccountStatus() async {
    try {
      final status = await AndroidNativeBridge.getGoogleAccountStatus();
      if (!mounted) return;
      setState(() => _accountStatus = status);
    } catch (_) {
      if (!mounted) return;
      setState(() => _accountStatus = const <String, dynamic>{'signedIn': false});
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_accountBusy) return;
    setState(() => _accountBusy = true);
    try {
      final status = await AndroidNativeBridge.signInWithGoogle();
      if (!mounted) return;
      setState(() {
        if (status['status'] == 'signed_in') {
          _accountStatus = {
            'signedIn': true,
            'displayName': status['displayName']?.toString() ?? '',
          };
        } else if (status['status'] == 'cancelled') {
          _accountStatus = {
            ..._accountStatus,
            'message': _isArabic ? 'تم إلغاء تسجيل الدخول.' : 'Sign-in was cancelled.',
          };
        } else {
          _accountStatus = {
            ..._accountStatus,
            'message': _isArabic
                ? 'تعذّر تسجيل الدخول عبر Google. حاول مجدداً.'
                : 'Google Sign-In failed. Please try again.',
          };
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _accountStatus = {
          ..._accountStatus,
          'message': _isArabic
              ? 'تعذّر الاتصال بخدمة تسجيل الدخول.'
              : 'Could not reach the sign-in service.',
        };
      });
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  Future<void> _signOutGoogle() async {
    if (_accountBusy) return;
    setState(() => _accountBusy = true);
    try {
      final signedOut = await AndroidNativeBridge.signOutGoogle();
      if (!mounted) return;
      setState(() {
        if (signedOut) {
          _accountStatus = const <String, dynamic>{'signedIn': false};
        } else {
          _accountStatus = {
            ..._accountStatus,
            'message': _isArabic ? 'تعذّر تسجيل الخروج.' : 'Could not sign out.',
          };
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _accountStatus = {
          ..._accountStatus,
          'message': _isArabic ? 'تعذّر تسجيل الخروج.' : 'Could not sign out.',
        };
      });
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  Future<void> _checkAppUpdate() async {
    if (_appUpdateBusy) return;
    setState(() {
      _appUpdateBusy = true;
      _appUpdateStatus = null;
    });
    try {
      final status = await AndroidNativeBridge.checkAppUpdate();
      if (!mounted) return;
      setState(() => _appUpdateStatus = status);
    } catch (error) {
      if (!mounted) return;
      setState(() => _appUpdateStatus = {
        'status': 'failed',
        'message': _isArabic
            ? 'تعذّر فحص التحديثات. تحقق من اتصال الإنترنت.'
            : 'Could not check for updates. Check your internet connection.',
      });
    } finally {
      if (mounted) setState(() => _appUpdateBusy = false);
    }
  }

  Future<void> _downloadAppUpdate() async {
    if (_appUpdateBusy) return;
    setState(() => _appUpdateBusy = true);
    try {
      final status = await AndroidNativeBridge.downloadAppUpdate();
      if (!mounted) return;
      setState(() => _appUpdateStatus = {
        ...?_appUpdateStatus,
        ...status,
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _appUpdateStatus = {
        ...?_appUpdateStatus,
        'status': 'failed',
        'message': _isArabic
            ? 'تعذّر تنزيل التحديث والتحقق منه.'
            : 'The update could not be downloaded and verified.',
      });
    } finally {
      if (mounted) setState(() => _appUpdateBusy = false);
    }
  }

  Future<void> _installAppUpdate() async {
    try {
      final result = await AndroidNativeBridge.installAppUpdate();
      if (!mounted) return;
      setState(() {
        if (result == 'permission_required') {
          _appUpdateStatus = {
            ...?_appUpdateStatus,
            'status': 'downloaded',
            'message': _isArabic
                ? 'اسمح لسكينة بتثبيت التطبيقات من هذا المصدر، ثم اضغط تثبيت مرة أخرى.'
                : 'Allow Sakeenah to install apps from this source, then tap Install again.',
          };
        } else if (result == 'installer_opened') {
          _appUpdateStatus = {
            ...?_appUpdateStatus,
            'message': _isArabic
                ? 'تم فتح مثبت أندرويد لإكمال التحديث.'
                : 'Android package installer opened to complete the update.',
          };
        } else {
          _appUpdateStatus = {
            ...?_appUpdateStatus,
            'message': _isArabic
                ? 'تعذّر فتح مثبت التحديث. أعد فحص التحديث وحاول مجدداً.'
                : 'Could not open the installer. Check for updates and try again.',
          };
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _appUpdateStatus = {
          ...?_appUpdateStatus,
          'message': _isArabic
              ? 'تعذّر فتح مثبت التحديث.'
              : 'Could not open the update installer.',
        };
      });
    }
  }

  Future<void> _exportBackup() async {
    if (_backupBusy) return;
    setState(() {
      _backupBusy = true;
      _backupFeedback = null;
      _backupFeedbackIsError = false;
    });
    try {
      final json = await _backupRepository.exportBackupJson();
      final saved = await AndroidNativeBridge.exportBackupJson(json);
      if (!mounted) return;
      setState(() {
        _backupFeedback = saved
            ? (_isArabic ? 'تم حفظ النسخة الاحتياطية على الجهاز.' : 'Backup saved on this device.')
            : (_isArabic ? 'لم يتم اختيار مكان لحفظ النسخة.' : 'No backup destination was selected.');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _backupFeedback = _isArabic
            ? 'تعذّر تصدير النسخة الاحتياطية: $error'
            : 'Could not export backup: $error';
        _backupFeedbackIsError = true;
      });
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importBackup() async {
    if (_backupBusy) return;
    setState(() {
      _backupBusy = true;
      _backupFeedback = null;
      _backupFeedbackIsError = false;
    });
    try {
      final raw = await AndroidNativeBridge.importBackupJson();
      if (raw == null) return;
      final summary = await _backupRepository.restoreBackupJson(raw);
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _tasbihCount = prefs.getInt('tasbih_count') ?? _tasbihCount;
        _selectedSurahNumber = prefs.getInt('last_surah') ?? _selectedSurahNumber;
        _screenRevision++;
        unawaited(AndroidNativeBridge.refreshHomeWidgets());
        _backupFeedback = _isArabic
            ? 'اكتملت الاستعادة: ${summary.addedBookmarks} آية، ${summary.addedCompletedJuz} جزء، ${summary.mergedFavoriteNames} اسم مفضل، و${summary.addedJournalEntries} تدوينة جديدة.'
            : 'Restored ${summary.addedBookmarks} bookmarks, ${summary.addedCompletedJuz} Juz, ${summary.mergedFavoriteNames} favorite names and ${summary.addedJournalEntries} journal entries.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _backupFeedback = _isArabic
            ? 'تعذّرت استعادة النسخة: $error'
            : 'Could not restore backup: $error';
        _backupFeedbackIsError = true;
      });
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _toggleNotifications(bool enable) async {
    final perms = await AndroidNativeBridge.checkAndRequestPermissions(
      requestNotifications: enable,
    );
    if (!mounted) return;
    final granted = perms['notifications'] ?? false;
    setState(() {
      _notifPermGranted = granted;
      _notificationsEnabled = enable && granted;
    });
    final prefs = await SharedPreferences.getInstance();
    try {
      await prefs.setBool('notifications_enabled', _notificationsEnabled);
    } catch (_) {}
    final savedLatitude = prefs.getDouble('prayer_latitude');
    final savedLongitude = prefs.getDouble('prayer_longitude');
    final savedMethod = prefs.getString('prayer_method');
    if (savedLatitude != null &&
        savedLongitude != null &&
        savedMethod != null) {
      await AndroidNativeBridge.schedulePrayerReminders(
        latitude: savedLatitude,
        longitude: savedLongitude,
        methodId: savedMethod,
        languageCode: widget.currentLocale.languageCode,
        timeZoneId: prefs.getString('prayer_timezone_id') ?? 'Asia/Riyadh',
        usesDeviceTimeZone: prefs.getBool('prayer_uses_device_timezone') ?? false,
        cityName: prefs.getString('prayer_city_name') ?? 'Saved location',
        enabled: _notificationsEnabled,
      );
    } else if (_notificationsEnabled) {
      setState(() => _notificationsEnabled = false);
      await prefs.setBool('notifications_enabled', false);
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
        icon: Icons.blur_on_outlined,
        selectedIcon: Icons.blur_on_rounded,
        label: _isArabic ? 'اللحظة' : 'Moment',
      ),
      (
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
        label: _isArabic ? 'المصحف والأثر' : 'Quran & Legacy',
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
        final miniBar = _buildMiniOrbitalAudioBar(palette);
        final v3Palette = SanctuaryV3Palette.ofBrightness(
          palette.isDark ? Brightness.dark : Brightness.light,
        );
        final sanctuaryDestinations = <SanctuaryNavDestination>[
          SanctuaryNavDestination(
            icon: Icons.blur_on_outlined,
            selectedIcon: Icons.blur_on_rounded,
            label: _isArabic ? 'اللحظة' : 'Moment',
          ),
          SanctuaryNavDestination(
            icon: Icons.menu_book_outlined,
            selectedIcon: Icons.menu_book_rounded,
            label: _isArabic ? 'المصحف والأثر' : 'Quran & Legacy',
          ),
          SanctuaryNavDestination(
            icon: Icons.explore_outlined,
            selectedIcon: Icons.explore_rounded,
            label: _isArabic ? 'المرصد والسكينة' : 'Observatory',
          ),
        ];

        return Theme(
          data: v3Palette.toThemeData(fontFamily: 'IBMPlexSansArabic'),
          child: Scaffold(
          backgroundColor: palette.canvas,
          extendBody: false,
          bottomNavigationBar: useRail
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (miniBar != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          12,
                          6,
                          12,
                          4,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 880),
                          child: miniBar,
                        ),
                      ),
                    SanctuaryBottomNavBar(
                      palette: v3Palette,
                      selectedIndex: _selectedWorldIndex,
                      destinations: sanctuaryDestinations,
                      onSelect: _selectWorld,
                    ),
                  ],
                ),
          body: SafeArea(
            bottom: false,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Row(
                  children: [
                if (useRail)
                  SanctuaryNavigationRail(
                    palette: palette,
                    selectedIndex: _selectedWorldIndex,
                    destinations: destinations,
                    onSelect: _selectWorld,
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
                                key: ValueKey('$_tabIndex-$_screenRevision'),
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
                if (_floatingAdhkarEnabled) _buildFloatingAdhkar(palette),
              ],
            ),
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

  Widget _buildScriptureWorld(SakeenahSanctuaryPalette palette) {
    final showLibrary = _tabIndex == 4;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 10, 22, 8),
          child: Container(
            height: 43,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: palette.surfaceMuted.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                _scriptureChoice(
                  palette: palette,
                  label: _isArabic ? 'المصحف' : 'Quran',
                  icon: Icons.menu_book_outlined,
                  selected: !showLibrary,
                  onTap: () => _navigateToTab(1),
                ),
                _scriptureChoice(
                  palette: palette,
                  label: _isArabic ? 'مكتبة الأثر' : 'Legacy library',
                  icon: Icons.auto_stories_outlined,
                  selected: showLibrary,
                  onTap: () => _navigateToTab(4),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: showLibrary
              ? IslamicLibraryScreen(
                  palette: palette,
                  isArabic: _isArabic,
                  onOpenQuran: () => _navigateToTab(1),
                )
              : QuranReaderScreen(
                  palette: palette,
                  isArabic: _isArabic,
                  selectedSurahNumber: _selectedSurahNumber,
                  isAudioPlaying: _isAudioPlaying,
                  playingSurah: _playingSurah,
                  playingAyah: _playingAyah,
                  audioErrorMessage: _audioErrorMessage,
                  onDismissAudioError: () => setState(() => _audioErrorMessage = null),
                  onSelectSurah: _selectSurah,
                ),
        ),
      ],
    );
  }

  Widget _scriptureChoice({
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
                      fontSize: 11.5,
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

  Widget _buildActiveScreen(SakeenahSanctuaryPalette palette) {
    return switch (_tabIndex) {
      0 => HomeDashboardScreen(
          palette: palette,
          isArabic: _isArabic,
          isAudioPlaying: _isAudioPlaying,
          playingSurah: _playingSurah,
          playingAyah: _playingAyah,
          lastSurahNumber: _selectedSurahNumber,
          tasbihCount: _tasbihCount,
          prayerSchedule: _homePrayerSchedule,
          locationLabel: _homePrayerLocationLabel,
          isDeviceLocation: _homePrayerUsesDeviceLocation,
          isLocating: false,
          prayerLoading: _homePrayerLoading,
          prayerError: _homePrayerError,
          timeZoneOffsetMinutes: _homePrayerUtcOffsetMinutes,
          onRequestLocation: () => _navigateToTab(2),
          onRetryPrayerTimes: _loadHomePrayerData,
          onNavigateTab: _navigateToTab,
          onOpenSurah: (num) => _selectSurah(num, navigateToReader: true),
        ),
      1 => _buildScriptureWorld(palette),
      2 => PrayerQiblaScreen(
          palette: palette,
          isArabic: _isArabic,
          deviceAzimuth: _qiblaAzimuth,
          notificationsEnabled: _notificationsEnabled,
          qiblaError: _qiblaError,
          onLocationChanged: _subscribeQiblaStream,
        ),
      3 => AdhkarTasbihScreen(
          palette: palette,
          isArabic: _isArabic,
          tasbihCount: _tasbihCount,
          smartHapticsEnabled: _smartHapticsEnabled,
          onIncrementTasbih: _incrementTasbih,
          onResetTasbih: _resetTasbih,
        ),
      4 => _buildScriptureWorld(palette),
      5 => MoreHubScreen(
          palette: palette,
          isArabic: _isArabic,
          onOpenAssistant: () => setState(() => _tabIndex = 6),
          onOpenHabits: () => setState(() => _tabIndex = 7),
          onOpenShareCard: () => setState(() => _tabIndex = 9),
          floatingAdhkarEnabled: _floatingAdhkarEnabled,
          onToggleFloatingAdhkar: _toggleFloatingAdhkar,
          onOpenSettings: () => setState(() => _tabIndex = 8),
          onOpenAdvanced: () => setState(() => _tabIndex = 10),
          onOpenPlus: () => setState(() => _tabIndex = 12),
        ),
      6 => AssistantScreen(
          palette: palette,
          isArabic: _isArabic,
          languageCode: widget.currentLocale.languageCode,
        ),
      7 => HabitsScreen(
          palette: palette,
          isArabic: _isArabic,
        ),
      9 => ShareCardDesignerScreen(
          palette: palette,
          isArabic: _isArabic,
        ),
      12 => PlusScreen(
          palette: palette,
          isArabic: _isArabic,
          onBack: () => setState(() => _tabIndex = 5),
          onOpenSettings: () => setState(() => _tabIndex = 8),
        ),
      10 => AdvancedFeaturesScreen(
          palette: palette,
          isArabic: _isArabic,
          onBack: () => setState(() => _tabIndex = 5),
          onOpenSettings: () => setState(() => _tabIndex = 8),
          onOpenPlus: () => setState(() => _tabIndex = 12),
        ),
      11 => ObservatorySakinahHubScreen(
          palette: palette,
          isArabic: _isArabic,
          tasbihCount: _tasbihCount,
          onOpenPrayer: () => _navigateToTab(2),
          onOpenAdhkar: () => _navigateToTab(3),
          onOpenMore: () => _navigateToTab(5),
          onOpenSettings: () => _navigateToTab(8),
          prayerSchedule: _homePrayerSchedule,
          timeZoneOffsetMinutes: _homePrayerUtcOffsetMinutes,
        ),
      _ => SettingsScreen(
          hideSelfUpdate: _installedFromPlay,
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
            requestLocation: false,
          ),
          backupBusy: _backupBusy,
          backupFeedback: _backupFeedback,
          backupFeedbackIsError: _backupFeedbackIsError,
          onExportBackup: _exportBackup,
          onImportBackup: _importBackup,
          smartHapticsEnabled: _smartHapticsEnabled,
          onToggleSmartHaptics: _toggleSmartHaptics,
          accountBusy: _accountBusy,
          accountStatus: _accountStatus,
          onSignInWithGoogle: _signInWithGoogle,
          onSignOutGoogle: _signOutGoogle,
          appUpdateBusy: _appUpdateBusy,
          appUpdateStatus: _appUpdateStatus,
          onCheckAppUpdate: _checkAppUpdate,
          onDownloadAppUpdate: _downloadAppUpdate,
          onInstallAppUpdate: _installAppUpdate,
        ),
    };
  }
}
