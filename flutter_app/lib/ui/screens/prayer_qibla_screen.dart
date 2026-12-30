import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/utils/prayer_time_digits.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../widgets/sanctuary_dock_clearance.dart';
import '../widgets/sanctuary_state_card.dart';

class PrayerQiblaScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final double deviceAzimuth;
  final bool notificationsEnabled;
  final String? qiblaError;
  final void Function(double latitude, double longitude)? onLocationChanged;

  const PrayerQiblaScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.deviceAzimuth,
    required this.notificationsEnabled,
    this.qiblaError,
    this.onLocationChanged,
  });

  @override
  State<PrayerQiblaScreen> createState() => _PrayerQiblaScreenState();
}

typedef _PrayerPlace = ({
  String nameAr,
  String nameEn,
  double lat,
  double lng,
  String method,
  String timeZoneId,
  bool usesDeviceTimeZone,
});

class _PrayerQiblaScreenState extends State<PrayerQiblaScreen> {
  int _selectedCityIdx = 0;
  _PrayerPlace? _deviceLocation;
  String _selectedMethodId = 'UMM_AL_QURA';
  bool _isLocating = false;
  int _utcOffsetMinutes = 0;
  List<PrayerTimeSlot> _prayerSchedule = const [];
  bool _isLoadingSchedule = true;
  String? _scheduleError;

  _PrayerPlace get _activePlace => _deviceLocation ?? _cities[_selectedCityIdx];

  void _notifyQiblaLocation(_PrayerPlace place) {
    final latitude = place.lat;
    final longitude = place.lng;
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return;
    }
    widget.onLocationChanged?.call(latitude, longitude);
  }

  // Preferences are persistence, not a prerequisite for calculating prayer times.
  // If Android fails to attach the Pigeon plugin channel, keep the observatory usable.
  Future<SharedPreferences?> _tryLoadPreferences() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (error) {
      debugPrint('Sakeenah prayer preferences unavailable: $error');
      return null;
    }
  }

  Future<void> _savePreferences(
    Future<void> Function(SharedPreferences prefs) save,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await save(prefs);
    } catch (error) {
      debugPrint('Sakeenah prayer preferences could not be saved: $error');
    }
  }

  Future<void> _saveNativePrayerPreferences(
    _PrayerPlace place, {
    required String methodId,
  }) async {
    try {
      await AndroidNativeBridge.savePrayerPreferences(
        cityName: widget.isArabic ? place.nameAr : place.nameEn,
        latitude: place.lat,
        longitude: place.lng,
        methodId: methodId,
        timeZoneId: place.timeZoneId,
        usesDeviceTimeZone: place.usesDeviceTimeZone,
      );
    } catch (error) {
      // Native persistence is a second best-effort copy; calculation must continue.
      debugPrint('Sakeenah native prayer preferences could not be saved: $error');
    }
  }

  double? _readStoredDouble(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  int? _readStoredInt(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  bool _readStoredBool(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    if (value is bool) return value;
    if (value is String) return value.trim().toLowerCase() == 'true';
    return false;
  }

  String? _readStoredString(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    return value is String ? value : null;
  }

  String _validatedMethod(String? candidate, String fallback) {
    return _methods.any((method) => method.$1 == candidate) ? candidate! : fallback;
  }

  static const _prayerLabels = <String, (String, String)>{
    'FAJR': ('الفجر', 'Fajr'),
    'SUNRISE': ('الشروق', 'Sunrise'),
    'DHUHR': ('الظهر', 'Dhuhr'),
    'ASR': ('العصر', 'Asr'),
    'MAGHRIB': ('المغرب', 'Maghrib'),
    'ISHA': ('العشاء', 'Isha'),
  };

  @override
  void initState() {
    super.initState();
    _restoreCityAndLoadSchedule();
  }

  Future<void> _restoreCityAndLoadSchedule() async {
    final prefs = await _tryLoadPreferences();
    var shouldRequestLocationOnFirstVisit = false;
    if (prefs != null) {
      shouldRequestLocationOnFirstVisit =
          prefs.getBool('prayer_location_prompted') != true &&
          !prefs.containsKey('prayer_city_index') &&
          prefs.getBool('prayer_uses_device_location') != true;
    }
    if (prefs == null) {
      // SharedPreferences may be unavailable while the native Android bridge is
      // still healthy. Recover the last city/method from the app's native DataStore
      // before falling back to the built-in default, so we do not silently replace
      // a user's saved location with Makkah.
      try {
        final nativePrefs = await AndroidNativeBridge.getPrayerPreferences();
        final hasExplicitLocation = nativePrefs['hasExplicitLocation'] == true;
        final latitudeValue = nativePrefs['latitude'];
        final longitudeValue = nativePrefs['longitude'];
        final latitude = latitudeValue is num ? latitudeValue.toDouble() : double.nan;
        final longitude = longitudeValue is num ? longitudeValue.toDouble() : double.nan;
        if (hasExplicitLocation &&
            latitude.isFinite &&
            longitude.isFinite &&
            latitude >= -90 &&
            latitude <= 90 &&
            longitude >= -180 &&
            longitude <= 180) {
          final matchingCityIndex = _cities.indexWhere((city) =>
              (city.lat - latitude).abs() < 0.02 &&
              (city.lng - longitude).abs() < 0.02);
          final cityName = nativePrefs['cityName'] is String
              ? (nativePrefs['cityName'] as String).trim()
              : '';
          final fallbackCity = matchingCityIndex >= 0 ? _cities[matchingCityIndex] : _cities.first;
          final methodId = _validatedMethod(
            nativePrefs['methodId'] is String ? nativePrefs['methodId'] as String : null,
            fallbackCity.method,
          );
          final nativeTimeZone = nativePrefs['timeZoneId'];
          final timeZoneId = nativeTimeZone is String && nativeTimeZone.trim().isNotEmpty
              ? nativeTimeZone.trim()
              : fallbackCity.timeZoneId;
          final usesDeviceTimeZone = nativePrefs['usesDeviceTimeZone'] == true;
          final place = (
            nameAr: cityName.isEmpty ? fallbackCity.nameAr : cityName,
            nameEn: cityName.isEmpty ? fallbackCity.nameEn : cityName,
            lat: latitude,
            lng: longitude,
            method: methodId,
            timeZoneId: timeZoneId,
            usesDeviceTimeZone: usesDeviceTimeZone,
          );
          if (!mounted) return;
          setState(() {
            if (matchingCityIndex >= 0) _selectedCityIdx = matchingCityIndex;
            _deviceLocation = matchingCityIndex >= 0 ? null : place;
            _selectedMethodId = methodId;
          });
          _notifyQiblaLocation(place);
          await _loadSchedule(place, methodId: methodId);
          return;
        }
      } catch (error) {
        debugPrint('Sakeenah native prayer settings unavailable: $error');
      }

      // The native settings fallback was unavailable or had no explicit city.
      // Keep a deterministic default; the user can still select their city.
      final fallbackCity = _cities[_selectedCityIdx];
      if (!mounted) return;
      setState(() {
        _deviceLocation = null;
        _selectedMethodId = fallbackCity.method;
      });
      await _loadSchedule(fallbackCity, methodId: fallbackCity.method);
      return;
    }
    final savedCityName = _readStoredString(prefs, 'prayer_city_name')?.trim().toLowerCase();
    final savedLatitude = _readStoredDouble(prefs, 'prayer_latitude');
    final savedLongitude = _readStoredDouble(prefs, 'prayer_longitude');
    var inferredCityIndex = -1;
    if (savedCityName != null && savedCityName.isNotEmpty) {
      inferredCityIndex = _cities.indexWhere((city) =>
          city.nameAr.trim().toLowerCase() == savedCityName ||
          city.nameEn.trim().toLowerCase() == savedCityName ||
          (savedCityName == 'istanbul' || savedCityName == 'i̇stanbul' || savedCityName == 'إسطنبول') &&
              city.nameEn == 'Istanbul');
    }
    if (inferredCityIndex < 0 &&
        savedLatitude != null &&
        savedLongitude != null &&
        savedLatitude.isFinite &&
        savedLongitude.isFinite) {
      inferredCityIndex = _cities.indexWhere((city) =>
          (city.lat - savedLatitude).abs() < 0.02 &&
          (city.lng - savedLongitude).abs() < 0.02);
    }
    final savedIndex = ((_readStoredInt(prefs, 'prayer_city_index')) ??
            (inferredCityIndex >= 0 ? inferredCityIndex : 0))
        .clamp(0, _cities.length - 1)
        .toInt();
    final savedMethod = _readStoredString(prefs, 'prayer_method');

    if (_readStoredBool(prefs, 'prayer_uses_device_location')) {
      final latitude = savedLatitude;
      final longitude = savedLongitude;
      if (latitude != null &&
          longitude != null &&
          latitude.isFinite &&
          longitude.isFinite &&
          latitude >= -90 &&
          latitude <= 90 &&
          longitude >= -180 &&
          longitude <= 180) {
        final methodId = _validatedMethod(savedMethod, 'MWL');
        final place = (
          nameAr: 'آخر موقع محفوظ',
          nameEn: 'Last saved location',
          lat: latitude,
          lng: longitude,
          method: methodId,
          timeZoneId: _readStoredString(prefs, 'prayer_timezone_id') ?? 'Etc/UTC',
          usesDeviceTimeZone: true,
        );
        if (!mounted) return;
        setState(() {
          _selectedCityIdx = savedIndex;
          _deviceLocation = place;
          _selectedMethodId = methodId;
        });
        _notifyQiblaLocation(place);
        await _savePreferences((stored) async {
          await stored.setString('prayer_timezone_id', place.timeZoneId);
          await stored.setBool('prayer_uses_device_timezone', true);
        });
        await _saveNativePrayerPreferences(place, methodId: methodId);
        await _loadSchedule(place, methodId: methodId);
        return;
      }
    }

    final city = _cities[savedIndex];
    final methodId = _validatedMethod(savedMethod, city.method);
    if (!mounted) return;
    setState(() {
      _selectedCityIdx = savedIndex;
      _deviceLocation = null;
      _selectedMethodId = methodId;
    });
    final hasExplicitSavedCity =
        prefs.getBool('prayer_city_user_selected') == true ||
        (!shouldRequestLocationOnFirstVisit && savedIndex != 0);
    if (hasExplicitSavedCity) _notifyQiblaLocation(city);
    await _savePreferences((stored) async {
      await stored.setDouble('prayer_latitude', city.lat);
      await stored.setDouble('prayer_longitude', city.lng);
      await stored.setString('prayer_method', methodId);
      await stored.setString('prayer_timezone_id', city.timeZoneId);
      await stored.setBool('prayer_uses_device_timezone', false);
      await stored.setBool('prayer_uses_device_location', false);
      await stored.setString('prayer_city_name', widget.isArabic ? city.nameAr : city.nameEn);
    });
    await _saveNativePrayerPreferences(city, methodId: methodId);
    final fallbackScheduleReady = await _loadSchedule(city, methodId: methodId);

    // First-time users get a single location prompt when they open prayer times.
    // Do not request permission until the fallback schedule is actually available.
    if (shouldRequestLocationOnFirstVisit && mounted && fallbackScheduleReady) {
      // The fallback schedule is now loaded. Persist the one-time prompt marker
      // immediately before asking, so an interrupted calculation cannot consume
      // the first-visit prompt without ever showing Android's permission dialog.
      try {
        await prefs.setBool('prayer_location_prompted', true);
      } catch (error) {
        debugPrint('Sakeenah first-visit location prompt state could not be saved: $error');
      }
      if (!mounted) return;
      await _useCurrentLocation();
    }
  }

  Future<void> _selectCity(int index) async {
    final city = _cities[index];
    setState(() {
      _selectedCityIdx = index;
      _deviceLocation = null;
      _selectedMethodId = city.method;
      _isLoadingSchedule = true;
      _scheduleError = null;
    });
    _notifyQiblaLocation(city);
    await _savePreferences((prefs) async {
      await prefs.setInt('prayer_city_index', index);
      await prefs.setBool('prayer_city_user_selected', true);
      await prefs.setBool('prayer_uses_device_location', false);
      await prefs.setDouble('prayer_latitude', city.lat);
      await prefs.setDouble('prayer_longitude', city.lng);
      await prefs.setString('prayer_method', city.method);
      await prefs.setString('prayer_timezone_id', city.timeZoneId);
      await prefs.setBool('prayer_uses_device_timezone', false);
      await prefs.setString('prayer_city_name', widget.isArabic ? city.nameAr : city.nameEn);
    });
    await _saveNativePrayerPreferences(city, methodId: city.method);
    await _loadSchedule(city, methodId: city.method);
  }

  Future<void> _selectCalculationMethod(String? methodId) async {
    if (methodId == null || methodId == _selectedMethodId) return;
    final place = _activePlace;
    setState(() {
      _selectedMethodId = methodId;
      _isLoadingSchedule = true;
      _scheduleError = null;
    });
    await _savePreferences((prefs) async {
      await prefs.setString('prayer_method', methodId);
    });
    await _saveNativePrayerPreferences(place, methodId: methodId);
    await _loadSchedule(place, methodId: methodId);
  }

  Future<void> _useCurrentLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      final permissions = await AndroidNativeBridge.checkAndRequestPermissions(
        requestLocation: true,
      );
      if (permissions['location'] != true) {
        throw StateError('location_permission_denied');
      }

      final raw = await AndroidNativeBridge.getCurrentLocation();
      final latitudeValue = raw['latitude'];
      final longitudeValue = raw['longitude'];
      if (latitudeValue is! num ||
          longitudeValue is! num ||
          !latitudeValue.toDouble().isFinite ||
          !longitudeValue.toDouble().isFinite) {
        throw StateError('invalid_location');
      }
      final latitude = latitudeValue.toDouble();
      final longitude = longitudeValue.toDouble();
      if (latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180) {
        throw StateError('invalid_location');
      }

      const methodId = 'MWL';
      final timeZoneId = raw['timeZoneId'];
      if (timeZoneId is! String || timeZoneId.trim().isEmpty) {
        throw StateError('device_timezone_unavailable');
      }
      final place = (
        nameAr: 'موقعي الحالي',
        nameEn: 'Current location',
        lat: latitude,
        lng: longitude,
        method: methodId,
        timeZoneId: timeZoneId,
        usesDeviceTimeZone: true,
      );
      if (!mounted) return;
      setState(() {
        _deviceLocation = place;
        _selectedMethodId = methodId;
        _isLoadingSchedule = true;
        _scheduleError = null;
      });
      _notifyQiblaLocation(place);
      await _savePreferences((prefs) async {
        await prefs.setBool('prayer_uses_device_location', true);
        await prefs.setBool('prayer_city_user_selected', false);
        await prefs.setDouble('prayer_latitude', latitude);
        await prefs.setDouble('prayer_longitude', longitude);
        await prefs.setString('prayer_method', methodId);
        await prefs.setString('prayer_timezone_id', timeZoneId);
        await prefs.setBool('prayer_uses_device_timezone', true);
        await prefs.setString('prayer_city_name', widget.isArabic ? place.nameAr : place.nameEn);
      });
      await _saveNativePrayerPreferences(place, methodId: methodId);
      await _loadSchedule(place, methodId: methodId);
    } catch (error) {
      if (!mounted) return;
      final denied = error.toString().contains('location_permission_denied') ||
          error.toString().contains('LOCATION_PERMISSION_REQUIRED');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: widget.palette.surface,
          margin: EdgeInsetsDirectional.fromSTEB(
            16, 8, 16, (sanctuaryDockBottomPadding(context) + 16).clamp(0.0, double.infinity).toDouble(),
          ),
          content: Text(
            denied
                ? (widget.isArabic
                    ? 'يلزم السماح بالوصول التقريبي للموقع لحساب مواقيت مدينتك.'
                    : 'Allow approximate location access to calculate local prayer times.')
                : (widget.isArabic
                    ? 'تعذّر تحديد الموقع. تأكد من تشغيل خدمات الموقع وحاول مجدداً.'
                    : 'Could not determine your location. Turn on location services and try again.'),
            style: TextStyle(color: widget.palette.ink),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<bool> _loadSchedule(_PrayerPlace city, {required String methodId}) async {
    if (!mounted) return false;
    setState(() {
      _isLoadingSchedule = true;
      _scheduleError = null;
    });
    try {
      final result = await AndroidNativeBridge.calculatePrayerTimes(
        latitude: city.lat,
        longitude: city.lng,
        methodId: methodId,
        timeZoneId: city.timeZoneId,
        usesDeviceTimeZone: city.usesDeviceTimeZone,
      );
      final schedule = result.prayers.entries.map((entry) {
        final labels = _prayerLabels[entry.key]!;
        final value = Map<String, dynamic>.from(entry.value);
        return PrayerTimeSlot(
          id: entry.key,
          nameAr: labels.$1,
          nameEn: labels.$2,
          formattedTime: value['time'] as String,
          minutesOfDay: (value['minutes'] as num).toInt(),
        );
      }).toList()
        ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));
      if (schedule.length != _prayerLabels.length) {
        throw const FormatException('Prayer schedule is incomplete.');
      }
      if (!mounted) return false;
      setState(() {
        _prayerSchedule = schedule;
        _utcOffsetMinutes = result.utcOffsetMinutes;
        _isLoadingSchedule = false;
        _scheduleError = null;
      });
      return true;
    } catch (error) {
      if (!mounted) return false;
      final diagnostic = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
      final detail = diagnostic.isEmpty
          ? error.runtimeType.toString()
          : (diagnostic.length > 150 ? diagnostic.substring(0, 150) : diagnostic);
      setState(() {
        _prayerSchedule = const [];
        _isLoadingSchedule = false;
        _scheduleError = widget.isArabic
            ? 'تعذّر حساب المواقيت حالياً. $detail'
            : 'Prayer times could not be calculated. $detail';
      });
      return false;
    }
  }

  static const List<_PrayerPlace> _cities = [
    (nameAr: 'مكة المكرمة', nameEn: 'Makkah', lat: 21.4225, lng: 39.8262, method: 'UMM_AL_QURA', timeZoneId: 'Asia/Riyadh', usesDeviceTimeZone: false),
    (nameAr: 'المدينة المنورة', nameEn: 'Madinah', lat: 24.4672, lng: 39.6112, method: 'UMM_AL_QURA', timeZoneId: 'Asia/Riyadh', usesDeviceTimeZone: false),
    (nameAr: 'الرياض', nameEn: 'Riyadh', lat: 24.7136, lng: 46.6753, method: 'UMM_AL_QURA', timeZoneId: 'Asia/Riyadh', usesDeviceTimeZone: false),
    (nameAr: 'القاهرة', nameEn: 'Cairo', lat: 30.0444, lng: 31.2357, method: 'EGYPT', timeZoneId: 'Africa/Cairo', usesDeviceTimeZone: false),
    (nameAr: 'إسطنبول', nameEn: 'Istanbul', lat: 41.0082, lng: 28.9784, method: 'DIYANET', timeZoneId: 'Europe/Istanbul', usesDeviceTimeZone: false),
    (nameAr: 'دبي', nameEn: 'Dubai', lat: 25.2048, lng: 55.2708, method: 'UMM_AL_QURA', timeZoneId: 'Asia/Dubai', usesDeviceTimeZone: false),
    (nameAr: 'عمّان', nameEn: 'Amman', lat: 31.9454, lng: 35.9284, method: 'MWL', timeZoneId: 'Asia/Amman', usesDeviceTimeZone: false),
    (nameAr: 'القدس', nameEn: 'Jerusalem', lat: 31.7683, lng: 35.2137, method: 'MWL', timeZoneId: 'Asia/Jerusalem', usesDeviceTimeZone: false),
    (nameAr: 'لندن', nameEn: 'London', lat: 51.5072, lng: -0.1276, method: 'MWL', timeZoneId: 'Europe/London', usesDeviceTimeZone: false),
    (nameAr: 'نيويورك', nameEn: 'New York', lat: 40.7128, lng: -74.0060, method: 'ISNA', timeZoneId: 'America/New_York', usesDeviceTimeZone: false),
    (nameAr: 'كوالالمبور', nameEn: 'Kuala Lumpur', lat: 3.1390, lng: 101.6869, method: 'MWL', timeZoneId: 'Asia/Kuala_Lumpur', usesDeviceTimeZone: false),
    (nameAr: 'كراتشي', nameEn: 'Karachi', lat: 24.8607, lng: 67.0011, method: 'KARACHI', timeZoneId: 'Asia/Karachi', usesDeviceTimeZone: false),
  ];

  static const _methods = <(String, String, String)>[
    ('UMM_AL_QURA', 'أم القرى (مكة)', 'Umm al-Qura'),
    ('MWL', 'رابطة العالم الإسلامي', 'Muslim World League'),
    ('ISNA', 'أمريكا الشمالية (ISNA)', 'ISNA (North America)'),
    ('EGYPT', 'الهيئة المصرية العامة', 'Egyptian General Authority'),
    ('DIYANET', 'رئاسة الشؤون الدينية التركية', 'Diyanet (Turkey)'),
    ('KARACHI', 'جامعة كراتشي', 'University of Karachi'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final city = _activePlace;
    final qiblaBearing = SakeenahOfflineCorpus.qiblaBearing(city.lat, city.lng);
    final relativeAngle = ((qiblaBearing - widget.deviceAzimuth) + 360) % 360;
    final aligned = relativeAngle <= 6 || relativeAngle >= 354;
    final localNow = DateTime.now().toUtc().add(Duration(minutes: _utcOffsetMinutes));
    final nowMinutes = localNow.hour * 60 + localNow.minute;
    final prayerOnly = _prayerSchedule.where((slot) => slot.id != 'SUNRISE').toList();
    final upcomingPrayers = prayerOnly.where((slot) => slot.minutesOfDay > nowMinutes).toList();
    final nextPrayer = upcomingPrayers.isNotEmpty
        ? upcomingPrayers.first
        : (prayerOnly.isNotEmpty ? prayerOnly.first : null);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        sanctuaryDockBottomPadding(context),
      ),
      children: [
        SwissSectionBar(
          palette: palette,
          indexCode: '03',
          title: widget.isArabic ? 'مرصد المواقيت والقبلة' : 'Observatory & Qibla',
          subtitle: widget.isArabic
              ? 'حساب فلكي دون إنترنت ومستشعر أندرويد الفوري'
              : 'Offline astronomy & live heading sensor',
        ),
        const SizedBox(height: 14),

        // اختيار المدينة
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _cities.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final c = _cities[idx];
              final active = _deviceLocation == null && idx == _selectedCityIdx;
              return ChoiceChip(
                selected: active,
                selectedColor: sanctuaryChipSelectedBackground(palette),
                checkmarkColor: sanctuaryChipSelectedForeground(palette),
                backgroundColor: widget.palette.surface,
                side: BorderSide(color: active ? palette.celestial : palette.hairline, width: 0.8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                label: Text(
                  widget.isArabic ? c.nameAr : c.nameEn,
                  style: TextStyle(
                    color: active ? sanctuaryChipSelectedForeground(palette) : palette.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                onSelected: (_) => _selectCity(idx),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.isArabic
              ? 'يمكنك اختيار مدينة يدوياً أو استخدام موقع تقريبي عند الطلب. يُحفظ آخر موقع على جهازك لتحديث المواقيت، ولا يُرسل إلى خوادم سكينة.'
              : 'Choose a city or use approximate location on request. Your last selected location is stored on this device and is not sent to Sakeenah servers.',
          style: TextStyle(color: palette.inkMuted, fontSize: 11.5, height: 1.45),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: _isLocating ? null : _useCurrentLocation,
            icon: _isLocating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded, size: 18),
            label: Text(widget.isArabic ? 'استخدام موقعي الحالي' : 'Use my current location'),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _selectedMethodId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: widget.isArabic ? 'طريقة حساب مواقيت الصلاة' : 'Prayer calculation method',
            filled: true,
            fillColor: palette.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          items: _methods
              .map(
                (method) => DropdownMenuItem<String>(
                  value: method.$1,
                  child: Text(widget.isArabic ? method.$2 : method.$3),
                ),
              )
              .toList(),
          onChanged: _selectCalculationMethod,
        ),
        const SizedBox(height: 16),

        // بطاقة الأسطرلاب السويسري لاتجاه القبلة
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: aligned ? palette.carmine : palette.hairline,
              width: aligned ? 1.4 : 0.8,
            ),
            gradient: RadialGradient(
              radius: 1.0,
              colors: [
                aligned ? palette.carmine.withValues(alpha: 0.14) : palette.glowCenter,
                palette.surface,
              ],
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                   child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SanctuaryPill(
                        palette: palette,
                        label: aligned
                            ? (widget.isArabic ? 'مُتجه نحو القبلة ✓' : 'Aligned to Qibla ✓')
                            : (widget.isArabic ? 'بوصلة الأسطرلاب' : 'Astrolabe Qibla'),
                        accentCarmine: aligned,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.isArabic ? city.nameAr : city.nameEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.ink, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        widget.isArabic
                            ? 'اتجاه الجهاز: ${widget.deviceAzimuth.round()}°'
                            : 'Heading: ${widget.deviceAzimuth.round()}°',
                        style: TextStyle(
                          color: palette.inkMuted,
                          fontSize: 12.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                   ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${qiblaBearing.round()}°',
                    style: TextStyle(
                      color: aligned ? palette.carmine : palette.terracotta,
                      fontSize: 48,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (widget.qiblaError != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: palette.carmine.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: palette.carmine.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: palette.carmine,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          widget.qiblaError == 'QIBLA_LOCATION_REQUIRED'
                              ? (widget.isArabic
                                  ? 'اختر مدينتك من القائمة أو استخدم موقعك الحالي لتشغيل بوصلة القبلة.'
                                  : 'Select your city or use your current location to enable the Qibla compass.')
                              : (widget.isArabic
                                  ? 'مستشعر اتجاه الجهاز غير متاح. تحقق من المستشعرات وأعد المحاولة.'
                                  : 'The device heading sensor is unavailable. Check the device sensors and try again.'),
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: 190,
                  height: 190,
                  child: CustomPaint(
                    painter: _AstronomicalQiblaPainter(
                      angleDegrees: relativeAngle,
                      accentColor: aligned ? palette.carmine : palette.terracotta,
                      ringColor: palette.celestial,
                      tickColor: palette.hairline,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  final ok = await AndroidNativeBridge.schedulePrayerReminders(
                    latitude: city.lat,
                    longitude: city.lng,
                    methodId: _selectedMethodId,
                    languageCode: widget.isArabic ? 'ar' : 'en',
                    timeZoneId: city.timeZoneId,
                    usesDeviceTimeZone: city.usesDeviceTimeZone,
                    cityName: widget.isArabic ? city.nameAr : city.nameEn,
                    enabled: widget.notificationsEnabled,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: widget.palette.surface,
                                  margin: EdgeInsetsDirectional.fromSTEB(
            16, 8, 16, (sanctuaryDockBottomPadding(context) + 16).clamp(0.0, double.infinity).toDouble(),
          ),
          content: Text(
                        ok
                            ? (widget.isArabic
                                ? 'تمت مزامنة منبهات الصلاة الموثوقة عبر أندرويد'
                                : 'Android prayer reminders synchronized')
                            : (widget.isArabic
                                ? 'يرجى السماح بالإشعارات أولاً من الإعدادات'
                                : 'Please enable notification permission in Settings'),
                        style: TextStyle(color: widget.palette.ink),
                      ),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: palette.celestial,
                  foregroundColor: palette.isDark ? Colors.white : palette.canvas,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(widget.isArabic ? 'جدولة منبهات أندرويد' : 'Sync Android Alarms'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // جدول الصلوات المحسوب من Kotlin للمدينة المختارة واليوم الحالي
        if (_isLoadingSchedule)
          SanctuaryStateCard.loading(
            title: widget.isArabic ? 'جارٍ حساب مواقيت الصلاة' : 'Calculating prayer times',
            message: widget.isArabic
                ? 'يتم الحساب محلياً وفق المدينة وطريقة الحساب والمنطقة الزمنية المختارة.'
                : 'Calculating locally from the selected city, method and time zone.',
            isArabic: widget.isArabic,
            surfaceColor: palette.surface,
            borderColor: palette.hairline,
            inkColor: palette.ink,
            mutedInkColor: palette.inkMuted,
            accentColor: palette.terracotta,
          )
        else if (_scheduleError != null)
          SanctuaryStateCard.error(
            title: widget.isArabic ? 'تعذّر حساب مواقيت الصلاة' : 'Prayer times could not be calculated',
            message: widget.isArabic
                ? 'تحقق من المدينة وطريقة الحساب، ثم أعد المحاولة.'
                : 'Check the selected city and calculation method, then retry.',
            diagnostic: _scheduleError,
            isArabic: widget.isArabic,
            primaryActionLabel: widget.isArabic ? 'إعادة المحاولة' : 'Retry',
            onPrimaryAction: () {
              _loadSchedule(_activePlace, methodId: _selectedMethodId);
            },
            surfaceColor: palette.surface,
            borderColor: palette.hairline,
            inkColor: palette.ink,
            mutedInkColor: palette.inkMuted,
            subtleInkColor: palette.inkSubtle,
            accentColor: palette.carmine,
          )
        else
        ..._prayerSchedule.asMap().entries.map((entry) {
          final idx = entry.key;
          final slot = entry.value;
          final isNext = nextPrayer != null && slot.id == nextPrayer.id;
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
            decoration: BoxDecoration(
              color: isNext ? palette.terracottaSoft : Colors.transparent,
              border: Border(
                bottom: BorderSide(color: palette.hairline, width: 0.7),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    '0${idx + 1}',
                    style: TextStyle(
                      color: isNext ? palette.carmine : palette.inkSubtle,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    widget.isArabic ? slot.nameAr : slot.nameEn,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 17,
                      fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                if (isNext)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: SanctuaryPill(
                      palette: palette,
                      label: widget.isArabic ? 'القادمة' : 'Next',
                      accentCarmine: true,
                    ),
                  ),
                Text(
                  normalizePrayerTimeDigits(slot.formattedTime),
                  style: TextStyle(
                    color: isNext ? palette.carmine : palette.ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _AstronomicalQiblaPainter extends CustomPainter {
  final double angleDegrees;
  final Color accentColor;
  final Color ringColor;
  final Color tickColor;

  _AstronomicalQiblaPainter({
    required this.angleDegrees,
    required this.accentColor,
    required this.ringColor,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.shortestSide / 2 - 8;

    // درجات الأسطرلاب المحيطية
    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.2;
    for (int deg = 0; deg < 360; deg += 15) {
      final rad = deg * math.pi / 180.0;
      final isCardinal = deg % 90 == 0;
      final inner = outerR - (isCardinal ? 12 : 6);
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(rad), center.dy + inner * math.sin(rad)),
        Offset(center.dx + outerR * math.cos(rad), center.dy + outerR * math.sin(rad)),
        tickPaint,
      );
    }

    // دوائر الأسطرلاب
    canvas.drawCircle(
      center,
      outerR - 14,
      Paint()
        ..color = ringColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      center,
      outerR * 0.45,
      Paint()
        ..color = tickColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // مؤشر الكعبة المتحرك
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleDegrees * math.pi / 180.0);

    final pointer = Path()
      ..moveTo(0, -(outerR - 22))
      ..lineTo(-9, 10)
      ..lineTo(0, 3)
      ..lineTo(9, 10)
      ..close();
    canvas.drawPath(pointer, Paint()..color = accentColor);
    canvas.drawCircle(Offset.zero, 4.5, Paint()..color = ringColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AstronomicalQiblaPainter oldDelegate) =>
      oldDelegate.angleDegrees != angleDegrees ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.ringColor != ringColor;
}
