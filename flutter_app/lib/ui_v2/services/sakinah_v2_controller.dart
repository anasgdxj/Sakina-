import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/services/prayer_times_service.dart';
import '../../data/offline_corpus.dart';
import '../../data/full_quran_corpus.dart';
import '../theme/sakinah_tokens.dart';
import 'ramadan_countdown_service.dart';

@immutable
class AyahReflectionNote {
  final String id;
  final int surahNumber;
  final int ayahNumber;
  final String verseSnippet;
  final String note;
  final DateTime createdAt;

  const AyahReflectionNote({
    required this.id,
    required this.surahNumber,
    required this.ayahNumber,
    required this.verseSnippet,
    required this.note,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'surahNumber': surahNumber,
        'ayahNumber': ayahNumber,
        'verseSnippet': verseSnippet,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AyahReflectionNote.fromJson(Map<String, dynamic> json) {
    return AyahReflectionNote(
      id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      surahNumber: (json['surahNumber'] as num?)?.toInt() ?? 1,
      ayahNumber: (json['ayahNumber'] as num?)?.toInt() ?? 1,
      verseSnippet: json['verseSnippet'] as String? ?? '',
      note: json['note'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class SakinahV2Controller extends ChangeNotifier {
  static const int totalMushafPages = 604;

  // Legacy keys (preserved literally)
  static const String _kLocale = 'app_locale';
  static const String _kLegacyTheme = 'app_theme_mode';
  static const String _kLatitude = 'prayer_latitude';
  static const String _kLongitude = 'prayer_longitude';
  static const String _kLocationLabel = 'prayer_location_label';
  static const String _kMethodId = 'prayer_method_id';
  static const String _kDeviceLocation = 'prayer_device_location';
  static const String _kTasbihCount = 'tasbih_count';
  static const String _kLastSurah = 'last_surah';
  static const String _kLastReadAyah = 'sakinah_v2_last_read_ayah';
  static const String _kDailyGoalPages = 'sakinah_v2_daily_goal_pages';
  static const String _kNotificationsEnabled = 'notifications_enabled';

  // Additive v2 keys
  static const String _kSurfaceMode = 'sakinah_v2_surface_mode';
  static const String _kMishkat = 'sakinah_v2_mishkat';
  static const String _kQuietStart = 'sakinah_v2_quiet_start';
  static const String _kQuietEnd = 'sakinah_v2_quiet_end';
  static const String _kKhatmaPage = 'sakinah_v2_khatma_page';
  static const String _kKhatmaTargetDays = 'sakinah_v2_khatma_target_days';
  static const String _kKhatmaStartIso = 'sakinah_v2_khatma_start_iso';
  static const String _kKhatmaEased = 'sakinah_v2_khatma_eased';
  static const String _kAdhkarDate = 'sakinah_v2_adhkar_date';
  static const String _kAdhkarDone = 'sakinah_v2_adhkar_done';
  static const String _kBookmarks = 'sakinah_v2_bookmarks';
  static const String _kReaderFont = 'sakinah_v2_reader_font';
  static const String _kReflections = 'sakinah_v2_reflections';
  static const String _kActivityDays = 'sakinah_v2_activity_days';

  Locale _locale = const Locale('ar');
  SakinahSurfaceMode _surfaceMode = SakinahSurfaceMode.light;
  bool _mishkatEnabled = false;
  DateTime _now = DateTime.now();

  // Prayer & Location
  double _latitude = 21.4225;
  double _longitude = 39.8262;
  String _locationLabel = 'مكة المكرمة · مرجع احتياطي';
  String _prayerMethodId = 'UMM_AL_QURA';
  bool _isDeviceLocation = false;
  bool _isLocating = false;
  bool _notificationsEnabled = false;
  bool _notifPermGranted = false;
  bool _locPermGranted = false;
  double _qiblaAzimuth = 0;

  // Quiet Hours (minutes from midnight: 22:00 & 07:00)
  int _quietStartMinutes = 22 * 60;
  int _quietEndMinutes = 7 * 60;

  // Quran, Khatma & Audio
  int _selectedSurahNumber = 1;
  int _lastReadAyah = 1;
  int _dailyGoalPages = 4;
  List<OfflineSurah> _surahs = SakeenahOfflineCorpus.coreSurahs;
  bool _isQuranLoading = true;
  final Set<int> _surahDetailsLoading = <int>{};
  int _khatmaPage = 1;
  int _khatmaTargetDays = 30;
  DateTime _khatmaStartDate = DateTime.now();
  bool _khatmaEased = false;
  double _readerFontSize = 25.0;
  Set<String> _bookmarks = {};
  bool _isAudioPlaying = false;
  bool _isAudioBuffering = false;
  String? _audioErrorMessage;
  int _playingSurah = 0;
  int _playingAyah = 0;

  // Tasbih, Adhkar, Reflections & Impact Heatmap
  int _tasbihCount = 0;
  Set<String> _adhkarDoneToday = {};
  List<AyahReflectionNote> _reflections = [];
  Map<String, int> _activityDays = {};

  StreamSubscription<double>? _qiblaSub;
  StreamSubscription<Map<String, dynamic>>? _audioSub;
  Timer? _clockTimer;

  Locale get locale => _locale;
  String get lang => _locale.languageCode;
  bool get isArabic => lang == 'ar';
  SakinahSurfaceMode get surfaceMode => _surfaceMode;
  bool get mishkatEnabled => _mishkatEnabled;
  DateTime get now => _now;

  double get latitude => _latitude;
  double get longitude => _longitude;
  String get locationLabel => _locationLabel;
  String get prayerMethodId => _prayerMethodId;
  bool get isDeviceLocation => _isDeviceLocation;
  bool get isLocating => _isLocating;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get notifPermGranted => _notifPermGranted;
  bool get locPermGranted => _locPermGranted;
  double get qiblaAzimuth => _qiblaAzimuth;

  int get quietStartMinutes => _quietStartMinutes;
  int get quietEndMinutes => _quietEndMinutes;

  int get selectedSurahNumber => _selectedSurahNumber;
  int get lastReadAyah => _lastReadAyah;
  int get dailyGoalPages => _dailyGoalPages;
  List<OfflineSurah> get surahs => List.unmodifiable(_surahs);
  bool get isQuranLoading => _isQuranLoading;
  bool get hasFullQuran => _surahs.length == 114 && _surahs.fold<int>(0, (total, surah) => total + surah.ayahs.length) == 6236;
  int get khatmaPage => _khatmaPage;
  int get khatmaTargetDays => _khatmaTargetDays;
  bool get khatmaEased => _khatmaEased;
  double get readerFontSize => _readerFontSize;
  Set<String> get bookmarks => _bookmarks;
  bool get isAudioPlaying => _isAudioPlaying;
  bool get isAudioBuffering => _isAudioBuffering;
  String? get audioErrorMessage => _audioErrorMessage;
  int get playingSurah => _playingSurah;
  int get playingAyah => _playingAyah;

  int get tasbihCount => _tasbihCount;
  Set<String> get adhkarDoneToday => _adhkarDoneToday;
  List<AyahReflectionNote> get reflections => List.unmodifiable(_reflections);
  Map<String, int> get activityDays => Map.unmodifiable(_activityDays);

  List<PrayerTimeSlot> get prayerSchedule => PrayerTimesService.calculate(
        latitude: _latitude,
        longitude: _longitude,
        date: _now,
        methodId: _prayerMethodId,
      );

  PrayerTimeSlot get nextPrayer =>
      PrayerTimesService.nextPrayerForNow(prayerSchedule, _now);

  int get minutesUntilNextPrayer =>
      PrayerTimesService.minutesUntilNextPrayer(prayerSchedule, _now);

  double get prayerArcProgress =>
      PrayerTimesService.progressBetweenPrayers(prayerSchedule, _now);

  RamadanCountdownInfo get ramadanInfo => RamadanCountdownService.compute(_now);

  double get khatmaProgress => (_khatmaPage / totalMushafPages).clamp(0.0, 1.0);

  /// Guilt-free flexible Khatma: redistributes remaining pages over remaining days.
  int get recommendedDailyPages {
    final remainingPages = (totalMushafPages - _khatmaPage).clamp(0, totalMushafPages);
    if (remainingPages == 0) return 0;
    final elapsed = _now.difference(_khatmaStartDate).inDays.clamp(0, _khatmaTargetDays);
    final remainingDays = (_khatmaTargetDays - elapsed).clamp(1, _khatmaTargetDays);
    final raw = (remainingPages / remainingDays).ceil();
    if (_khatmaEased) {
      return (raw * 0.65).ceil().clamp(2, 20);
    }
    return raw.clamp(2, 40);
  }

  /// Daily Sakinah Ring components (0.0 .. 1.0 each)
  double get adhkarRingProgress {
    final total = SakeenahOfflineCorpus.verifiedAdhkar.length;
    if (total == 0) return 0;
    return (_adhkarDoneToday.length / total).clamp(0.0, 1.0);
  }

  double get readingRingProgress {
    final target = _dailyGoalPages.clamp(1, 40);
    final todayScore = (_activityDays[_todayKey] ?? 0);
    return (todayScore / target).clamp(0.0, 1.0);
  }

  double get tasbihRingProgress => ((_tasbihCount % 99) / 99.0).clamp(0.0, 1.0);

  double get combinedSakinahRing =>
      ((adhkarRingProgress + readingRingProgress + tasbihRingProgress) / 3.0)
          .clamp(0.0, 1.0);

  String get _todayKey => _dateKey(_now);

  String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> init() async {
    await _restoreState();
    await _loadFullQuranCorpus();
    _initNativeStreams();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _now = DateTime.now();
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _qiblaSub?.cancel();
    _audioSub?.cancel();
    super.dispose();
  }

  Future<void> _restoreState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final native = await AndroidNativeBridge.getNativePreferences();
      if (native != null) {
        if (!prefs.containsKey(_kLocale)) {
          final value = native['languageCode'];
          if (value is String && ['ar', 'en', 'tr'].contains(value)) {
            await prefs.setString(_kLocale, value);
          }
        }
        if (!prefs.containsKey(_kLegacyTheme)) {
          final value = native['themeMode'];
          if (value is String) {
            await prefs.setString(
              _kLegacyTheme,
              value == 'dark' ? 'obsidian_night' : 'clay_light',
            );
          }
        }
        if (!prefs.containsKey(_kLatitude) && native['latitude'] is num) {
          await prefs.setDouble(_kLatitude, (native['latitude'] as num).toDouble());
        }
        if (!prefs.containsKey(_kLongitude) && native['longitude'] is num) {
          await prefs.setDouble(_kLongitude, (native['longitude'] as num).toDouble());
        }
        if (!prefs.containsKey(_kLocationLabel) && native['cityName'] is String) {
          await prefs.setString(_kLocationLabel, native['cityName'] as String);
        }
        if (!prefs.containsKey(_kMethodId) && native['calculationMethod'] is String) {
          await prefs.setString(_kMethodId, native['calculationMethod'] as String);
        }
        if (!prefs.containsKey(_kTasbihCount) && native['tasbihCount'] is num) {
          await prefs.setInt(_kTasbihCount, (native['tasbihCount'] as num).toInt());
        }
        if (!prefs.containsKey(_kLastSurah) && native['lastReadSurah'] is num) {
          await prefs.setInt(_kLastSurah, (native['lastReadSurah'] as num).toInt());
        }
        if (!prefs.containsKey(_kDailyGoalPages) && native['dailyGoalPages'] is num) {
          await prefs.setInt(_kDailyGoalPages, (native['dailyGoalPages'] as num).toInt());
        }
        if (!prefs.containsKey(_kNotificationsEnabled) && native['notificationsEnabled'] is bool) {
          await prefs.setBool(_kNotificationsEnabled, native['notificationsEnabled'] as bool);
        }
      }

      final savedLang = prefs.getString(_kLocale);
      if (savedLang != null && ['ar', 'en', 'tr'].contains(savedLang)) {
        _locale = Locale(savedLang);
      }

      final v2Surface = prefs.getString(_kSurfaceMode);
      if (v2Surface != null) {
        _surfaceMode = SakinahSurfaceMode.fromId(v2Surface);
      } else {
        final legacyTheme = prefs.getString(_kLegacyTheme);
        if (legacyTheme == 'obsidian_night' || legacyTheme == 'charcoal_night') {
          _surfaceMode = SakinahSurfaceMode.dark;
        } else {
          _surfaceMode = SakinahSurfaceMode.light;
        }
      }

      _mishkatEnabled = prefs.getBool(_kMishkat) ?? false;
      _quietStartMinutes = prefs.getInt(_kQuietStart) ?? (22 * 60);
      _quietEndMinutes = prefs.getInt(_kQuietEnd) ?? (7 * 60);

      final savedLat = prefs.getDouble(_kLatitude);
      final savedLng = prefs.getDouble(_kLongitude);
      final validLoc = savedLat != null &&
          savedLng != null &&
          savedLat.isFinite &&
          savedLng.isFinite &&
          savedLat >= -90 &&
          savedLat <= 90 &&
          savedLng >= -180 &&
          savedLng <= 180;
      if (validLoc) {
        _latitude = savedLat;
        _longitude = savedLng;
      }
      _isDeviceLocation = (prefs.getBool(_kDeviceLocation) ?? false) && validLoc;
      _locationLabel = _isDeviceLocation
          ? (isArabic ? 'آخر موقع محفوظ' : 'Last saved location')
          : (prefs.getString(_kLocationLabel) ?? _locationLabel);
      _prayerMethodId = prefs.getString(_kMethodId) ?? _prayerMethodId;
      _notificationsEnabled = prefs.getBool(_kNotificationsEnabled) ?? true;

      _tasbihCount = prefs.getInt(_kTasbihCount) ?? 0;
      _selectedSurahNumber = prefs.getInt(_kLastSurah) ?? 1;
      _lastReadAyah = prefs.getInt(_kLastReadAyah) ?? ((native?['lastReadAyah'] as num?)?.toInt() ?? 1);
      _dailyGoalPages = (prefs.getInt(_kDailyGoalPages) ?? 4).clamp(1, 40).toInt();

      _khatmaPage = (prefs.getInt(_kKhatmaPage) ?? 1).clamp(1, totalMushafPages);
      _khatmaTargetDays = (prefs.getInt(_kKhatmaTargetDays) ?? 30).clamp(7, 365);
      _khatmaStartDate =
          DateTime.tryParse(prefs.getString(_kKhatmaStartIso) ?? '') ?? _now;
      _khatmaEased = prefs.getBool(_kKhatmaEased) ?? false;
      _readerFontSize = (prefs.getDouble(_kReaderFont) ?? 25.0).clamp(18.0, 38.0);
      _bookmarks = (prefs.getStringList(_kBookmarks) ?? []).toSet();

      final savedAdhkarDate = prefs.getString(_kAdhkarDate);
      if (savedAdhkarDate == _todayKey) {
        _adhkarDoneToday = (prefs.getStringList(_kAdhkarDone) ?? []).toSet();
      } else {
        _adhkarDoneToday = {};
      }

      final rawReflections = prefs.getString(_kReflections);
      if (rawReflections != null && rawReflections.isNotEmpty) {
        final decoded = jsonDecode(rawReflections) as List<dynamic>;
        _reflections = decoded
            .whereType<Map<String, dynamic>>()
            .map(AyahReflectionNote.fromJson)
            .toList();
      }

      final rawActivity = prefs.getString(_kActivityDays);
      if (rawActivity != null && rawActivity.isNotEmpty) {
        final decoded = jsonDecode(rawActivity) as Map<String, dynamic>;
        _activityDays = decoded.map(
          (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
        );
      }

      notifyListeners();
    } catch (_) {}

    await refreshPermissions(requestNotifications: false);
    if (_locPermGranted) {
      await refreshLocation(requestPermission: false);
    }
    if (_notificationsEnabled) {
      if (_notifPermGranted && !_locationLabel.contains('مرجع احتياطي')) {
        await AndroidNativeBridge.schedulePrayerReminders(
          latitude: _latitude,
          longitude: _longitude,
          methodId: _prayerMethodId,
          languageCode: lang,
          enabled: true,
        );
      } else {
        _notificationsEnabled = false;
        final savedPrefs = await SharedPreferences.getInstance();
        await savedPrefs.setBool(_kNotificationsEnabled, false);
        await _syncNativePreferences();
        await AndroidNativeBridge.schedulePrayerReminders(
          latitude: _latitude,
          longitude: _longitude,
          methodId: _prayerMethodId,
          languageCode: lang,
          enabled: false,
        );
      }
    }
  }

  Future<void> _loadFullQuranCorpus() async {
    try {
      _surahs = await FullQuranCorpus.load();
      _isQuranLoading = false;
      notifyListeners();
      unawaited(_loadNativeSurahDetails(_selectedSurahNumber));
    } catch (error) {
      _isQuranLoading = false;
      debugPrint('Full KFGQPC corpus could not be loaded: $error');
      notifyListeners();
    }
  }

  Future<void> _loadNativeSurahDetails(int surahNumber) async {
    if (_surahDetailsLoading.contains(surahNumber) || !_surahs.any((s) => s.number == surahNumber)) return;
    _surahDetailsLoading.add(surahNumber);
    try {
      final payload = await AndroidNativeBridge.loadSurahDetails(surahNumber);
      final rawAyahs = payload?['ayahs'];
      if (rawAyahs is! List) return;
      final byNumber = <int, Map<String, dynamic>>{};
      for (final item in rawAyahs) {
        if (item is Map) {
          final row = Map<String, dynamic>.from(item);
          final number = (row['ayahNumber'] as num?)?.toInt();
          if (number != null && number > 0) byNumber[number] = row;
        }
      }
      if (byNumber.isEmpty) return;
      _surahs = _surahs.map((surah) {
        if (surah.number != surahNumber) return surah;
        final ayahs = surah.ayahs.map((ayah) {
          final detail = byNumber[ayah.ayahNumber];
          if (detail == null) return ayah;
          String value(String key, String old) {
            final candidate = detail[key] as String?;
            return candidate != null && candidate.trim().isNotEmpty ? candidate : old;
          }
          return OfflineAyah(
            surahNumber: ayah.surahNumber,
            ayahNumber: ayah.ayahNumber,
            globalNumber: ayah.globalNumber,
            uthmaniText: ayah.uthmaniText,
            tafsirAr: value('tafsirAr', ayah.tafsirAr),
            translationEn: value('translationEn', ayah.translationEn),
            translationTr: value('translationTr', ayah.translationTr),
            page: (detail['page'] as num?)?.toInt() ?? ayah.page,
            juz: (detail['juz'] as num?)?.toInt() ?? ayah.juz,
            hizbQuarter: (detail['hizbQuarter'] as num?)?.toInt() ?? ayah.hizbQuarter,
          );
        }).toList(growable: false);
        return OfflineSurah(number: surah.number, nameAr: surah.nameAr, nameEn: surah.nameEn,
          revelationType: surah.revelationType, ayahCount: surah.ayahCount,
          pageStart: surah.pageStart, ayahs: ayahs);
      }).toList(growable: false);
      notifyListeners();
    } catch (error) {
      debugPrint('Cached Quran details could not be merged for $surahNumber: $error');
    } finally {
      _surahDetailsLoading.remove(surahNumber);
    }
  }

  Future<void> ensureSurahDetails(int surahNumber) => _loadNativeSurahDetails(surahNumber);

  Future<void> syncNativeState() => _syncNativePreferences();

  Future<void> _syncNativePreferences() async {
    await AndroidNativeBridge.syncNativePreferences(
      languageCode: lang,
      themeMode: _surfaceMode == SakinahSurfaceMode.dark ? 'dark' : 'light',
      cityName: _locationLabel,
      latitude: _latitude,
      longitude: _longitude,
      calculationMethod: _prayerMethodId,
      dailyGoalPages: _dailyGoalPages,
      lastReadSurah: _selectedSurahNumber,
      lastReadAyah: _lastReadAyah,
      tasbihCount: _tasbihCount,
      notificationsEnabled: _notificationsEnabled,
    );
  }

  void _initNativeStreams() {
    _qiblaSub = AndroidNativeBridge.observeQiblaAzimuth().listen((azimuth) {
      _qiblaAzimuth = azimuth;
      notifyListeners();
    }, onError: (_) {});

    _audioSub = AndroidNativeBridge.observeAudioState().listen((state) {
      _isAudioPlaying = state['isPlaying'] as bool? ?? false;
      _isAudioBuffering = state['isBuffering'] as bool? ?? false;
      _audioErrorMessage = state['errorMessage'] as String?;
      _playingSurah = (state['activeSurahNumber'] as num?)?.toInt() ?? _playingSurah;
      _playingAyah = (state['activeAyahNumber'] as num?)?.toInt() ?? _playingAyah;
      if (_playingSurah == 0) {
        _isAudioPlaying = false;
        _isAudioBuffering = false;
        _audioErrorMessage = null;
      }
      notifyListeners();
    }, onError: (_) {
      _isAudioPlaying = false;
      _isAudioBuffering = false;
      _audioErrorMessage = 'تعذر الاتصال بمشغل التلاوة';
      notifyListeners();
    });
  }

  Future<void> setLocale(Locale next) async {
    if (_locale == next) return;
    _locale = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLocale, next.languageCode);
    } catch (_) {}
    await _syncNativePreferences();
  }

  Future<void> setSurfaceMode(SakinahSurfaceMode mode) async {
    if (_surfaceMode == mode) return;
    _surfaceMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSurfaceMode, mode.id);
      await prefs.setString(
        _kLegacyTheme,
        switch (mode) {
          SakinahSurfaceMode.dark => 'obsidian_night',
          SakinahSurfaceMode.light => 'clay_light',
          SakinahSurfaceMode.glass => 'system',
        },
      );
    } catch (_) {}
    await _syncNativePreferences();
  }

  Future<void> setMishkatEnabled(bool enabled) async {
    if (_mishkatEnabled == enabled) return;
    _mishkatEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kMishkat, enabled);
    } catch (_) {}
  }

  Future<void> setQuietHours(int startMinutes, int endMinutes) async {
    _quietStartMinutes = startMinutes;
    _quietEndMinutes = endMinutes;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kQuietStart, startMinutes);
      await prefs.setInt(_kQuietEnd, endMinutes);
    } catch (_) {}
  }

  Future<void> selectSurah(int surahNumber) async {
    if (surahNumber < 1 || surahNumber > 114) return;
    _selectedSurahNumber = surahNumber;
    _lastReadAyah = 1;
    final surah = _surahs.firstWhere(
      (s) => s.number == surahNumber,
      orElse: () => _surahs.first,
    );
    _khatmaPage = surah.pageStart.clamp(1, totalMushafPages);
    _recordActivity(1);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLastSurah, surahNumber);
      await prefs.setInt(_kLastReadAyah, _lastReadAyah);
      await prefs.setInt(_kKhatmaPage, _khatmaPage);
    } catch (_) {}
    await _syncNativePreferences();
    unawaited(_loadNativeSurahDetails(surahNumber));
  }

  Future<void> recordReadingPosition(int surahNumber, int ayahNumber) async {
    if (surahNumber != _selectedSurahNumber || ayahNumber < 1) return;
    _lastReadAyah = ayahNumber;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLastReadAyah, ayahNumber);
    } catch (_) {}
    await _syncNativePreferences();
  }

  Future<void> setDailyGoalPages(int pages) async {
    _dailyGoalPages = pages.clamp(1, 40).toInt();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kDailyGoalPages, _dailyGoalPages);
    } catch (_) {}
    await _syncNativePreferences();
  }

  Future<void> updateKhatmaPage(int page) async {
    _khatmaPage = page.clamp(1, totalMushafPages);
    _recordActivity(1);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kKhatmaPage, _khatmaPage);
    } catch (_) {}
  }

  Future<void> toggleKhatmaEased() async {
    _khatmaEased = !_khatmaEased;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kKhatmaEased, _khatmaEased);
    } catch (_) {}
  }

  Future<void> setReaderFontSize(double size) async {
    _readerFontSize = size.clamp(18.0, 38.0);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kReaderFont, _readerFontSize);
    } catch (_) {}
  }

  Future<void> toggleBookmark(int surahNumber, int ayahNumber) async {
    final key = '$surahNumber:$ayahNumber';
    if (_bookmarks.contains(key)) {
      _bookmarks.remove(key);
    } else {
      _bookmarks.add(key);
    }
    HapticFeedback.selectionClick();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kBookmarks, _bookmarks.toList());
    } catch (_) {}
  }

  bool isBookmarked(int surahNumber, int ayahNumber) =>
      _bookmarks.contains('$surahNumber:$ayahNumber');

  Future<void> incrementTasbih() async {
    _tasbihCount += 1;
    if (_tasbihCount % 33 == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    _recordActivity(1);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kTasbihCount, _tasbihCount);
    } catch (_) {}
    if (_tasbihCount % 33 == 0) {
      await _syncNativePreferences();
    }
  }

  Future<void> resetTasbih() async {
    _tasbihCount = 0;
    HapticFeedback.mediumImpact();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kTasbihCount, 0);
    } catch (_) {}
    await _syncNativePreferences();
  }

  Future<void> toggleDhikrDone(String id) async {
    if (_adhkarDoneToday.contains(id)) {
      _adhkarDoneToday.remove(id);
    } else {
      _adhkarDoneToday.add(id);
      _recordActivity(1);
    }
    HapticFeedback.selectionClick();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAdhkarDate, _todayKey);
      await prefs.setStringList(_kAdhkarDone, _adhkarDoneToday.toList());
    } catch (_) {}
  }

  Future<void> addReflection({
    required int surahNumber,
    required int ayahNumber,
    required String verseSnippet,
    required String note,
  }) async {
    final trimmed = note.trim();
    if (trimmed.isEmpty) return;
    final entry = AyahReflectionNote(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
      verseSnippet: verseSnippet,
      note: trimmed,
      createdAt: DateTime.now(),
    );
    _reflections = [entry, ..._reflections];
    _recordActivity(1);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kReflections,
        jsonEncode(_reflections.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> deleteReflection(String id) async {
    _reflections = _reflections.where((e) => e.id != id).toList();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kReflections,
        jsonEncode(_reflections.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void _recordActivity(int delta) {
    final key = _todayKey;
    _activityDays[key] = (_activityDays[key] ?? 0) + delta;
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString(_kActivityDays, jsonEncode(_activityDays));
    }).catchError((_) {});
  }

  Future<void> refreshPermissions({
    bool requestNotifications = false,
    bool requestLocation = false,
  }) async {
    final perms = await AndroidNativeBridge.checkAndRequestPermissions(
      requestNotifications: requestNotifications,
      requestLocation: requestLocation,
    );
    _notifPermGranted = perms['notifications'] ?? false;
    _locPermGranted = perms['location'] ?? false;
    notifyListeners();
  }

  Future<void> refreshLocation({bool requestPermission = true}) async {
    if (_isLocating) return;
    _isLocating = true;
    notifyListeners();
    try {
      final perms = await AndroidNativeBridge.checkAndRequestPermissions(
        requestLocation: requestPermission,
      );
      _locPermGranted = perms['location'] ?? false;
      if (_locPermGranted) {
        final loc = await AndroidNativeBridge.getCurrentLocation();
        final lat = (loc?['latitude'] as num?)?.toDouble();
        final lng = (loc?['longitude'] as num?)?.toDouble();
        if (lat != null && lng != null && lat.isFinite && lng.isFinite) {
          _latitude = lat;
          _longitude = lng;
          _isDeviceLocation = true;
          _locationLabel = isArabic ? 'موقعي الحالي' : 'Current Location';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setDouble(_kLatitude, lat);
          await prefs.setDouble(_kLongitude, lng);
          await prefs.setString(_kLocationLabel, _locationLabel);
          await prefs.setBool(_kDeviceLocation, true);
        }
      }
    } catch (_) {
    } finally {
      _isLocating = false;
      notifyListeners();
    }
    if (_notificationsEnabled && !_locationLabel.contains('مرجع احتياطي')) {
      await AndroidNativeBridge.schedulePrayerReminders(
        latitude: _latitude,
        longitude: _longitude,
        methodId: _prayerMethodId,
        languageCode: lang,
        enabled: true,
      );
    }
  }

  Future<void> selectManualLocation({
    required double latitude,
    required double longitude,
    required String label,
    required String methodId,
  }) async {
    _latitude = latitude;
    _longitude = longitude;
    _locationLabel = label;
    _prayerMethodId = methodId;
    _isDeviceLocation = false;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kLatitude, latitude);
      await prefs.setDouble(_kLongitude, longitude);
      await prefs.setString(_kLocationLabel, label);
      await prefs.setString(_kMethodId, methodId);
      await prefs.setBool(_kDeviceLocation, false);
    } catch (_) {}
    await _syncNativePreferences();
    if (_notificationsEnabled) {
      await AndroidNativeBridge.schedulePrayerReminders(
        latitude: latitude,
        longitude: longitude,
        methodId: methodId,
        languageCode: lang,
        enabled: true,
      );
    }
  }

  Future<void> updatePrayerMethod(String methodId) async {
    _prayerMethodId = methodId;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kMethodId, methodId);
    } catch (_) {}
    await _syncNativePreferences();
    if (_notificationsEnabled) {
      await AndroidNativeBridge.schedulePrayerReminders(
        latitude: _latitude,
        longitude: _longitude,
        methodId: methodId,
        languageCode: lang,
        enabled: true,
      );
    }
  }

  Future<void> toggleNotifications(bool enable) async {
    if (enable && _locationLabel.contains('مرجع احتياطي')) {
      await refreshLocation(requestPermission: true);
      if (!_isDeviceLocation) {
        notifyListeners();
        return;
      }
    }
    final perms = await AndroidNativeBridge.checkAndRequestPermissions(
      requestNotifications: enable,
    );
    _notifPermGranted = perms['notifications'] ?? false;
    _notificationsEnabled = enable && _notifPermGranted;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kNotificationsEnabled, _notificationsEnabled);
    } catch (_) {}
    await _syncNativePreferences();
    final scheduled = await AndroidNativeBridge.schedulePrayerReminders(
      latitude: _latitude,
      longitude: _longitude,
      methodId: _prayerMethodId,
      languageCode: lang,
      enabled: _notificationsEnabled,
    );
    if (_notificationsEnabled && !scheduled) {
      _notificationsEnabled = false;
      final savedPrefs = await SharedPreferences.getInstance();
      await savedPrefs.setBool(_kNotificationsEnabled, false);
      await _syncNativePreferences();
      notifyListeners();
    }
  }

  Future<void> playAyahAudio({
    required int surahNumber,
    required int ayahNumber,
    required int globalNumber,
  }) async {
    final url = 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalNumber.mp3';
    _isAudioPlaying = false;
    _isAudioBuffering = true;
    _audioErrorMessage = null;
    _playingSurah = surahNumber;
    _playingAyah = ayahNumber;
    notifyListeners();
    try {
      await AndroidNativeBridge.playQuranAudio(
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
        audioUrl: url,
        reciterArabicName: 'مشاري راشد العفاسي',
      );
    } catch (error) {
      _isAudioPlaying = false;
      _isAudioBuffering = false;
      _audioErrorMessage = error.toString();
      notifyListeners();
    }
  }

  Future<void> playSurahAudio(int surahNumber) async {
    final surah = _surahs.firstWhere(
      (item) => item.number == surahNumber,
      orElse: () => _surahs.first,
    );
    if (surah.ayahs.isEmpty) return;
    _isAudioPlaying = false;
    _isAudioBuffering = true;
    _audioErrorMessage = null;
    _playingSurah = surah.number;
    _playingAyah = 1;
    notifyListeners();
    try {
      final queue = surah.ayahs
          .map((ayah) => <String, dynamic>{
                'ayahNumber': ayah.ayahNumber,
                'audioUrl': 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/${ayah.globalNumber}.mp3',
              })
          .toList(growable: false);
      await AndroidNativeBridge.playQuranSurah(
        surahNumber: surah.number,
        ayahs: queue,
        reciterArabicName: 'مشاري راشد العفاسي',
      );
    } catch (error) {
      _isAudioPlaying = false;
      _isAudioBuffering = false;
      _audioErrorMessage = error.toString();
      notifyListeners();
    }
  }

  Future<void> toggleAudio() async {
    try {
      await AndroidNativeBridge.toggleQuranAudio();
    } catch (_) {}
  }

  Future<void> stopAudio() async {
    try {
      await AndroidNativeBridge.stopQuranAudio();
      _isAudioPlaying = false;
      _isAudioBuffering = false;
      _audioErrorMessage = null;
      _playingSurah = 0;
      _playingAyah = 0;
      notifyListeners();
    } catch (_) {}
  }
}
