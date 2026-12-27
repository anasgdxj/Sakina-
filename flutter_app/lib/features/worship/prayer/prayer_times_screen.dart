import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/bridge/android_native_bridge.dart';
import '../../../design/sakeenah_v4_tokens.dart';
import '../../now/now_day_repository.dart';
import 'qibla_compass_screen.dart';

typedef _PrayerCity = ({
  String nameArabic,
  String nameEnglish,
  double latitude,
  double longitude,
  String timeZoneId,
  String calculationMethod,
});

const List<_PrayerCity> _prayerCities = [
  (
    nameArabic: 'بوخارست',
    nameEnglish: 'Bucharest',
    latitude: 44.4268,
    longitude: 26.1025,
    timeZoneId: 'Europe/Bucharest',
    calculationMethod: 'MWL',
  ),
  (
    nameArabic: 'دمشق',
    nameEnglish: 'Damascus',
    latitude: 33.5138,
    longitude: 36.2765,
    timeZoneId: 'Asia/Damascus',
    calculationMethod: 'MWL',
  ),
  (
    nameArabic: 'إسطنبول',
    nameEnglish: 'Istanbul',
    latitude: 41.0082,
    longitude: 28.9784,
    timeZoneId: 'Europe/Istanbul',
    calculationMethod: 'DIYANET',
  ),
  (
    nameArabic: 'مكة المكرمة',
    nameEnglish: 'Makkah',
    latitude: 21.4225,
    longitude: 39.8262,
    timeZoneId: 'Asia/Riyadh',
    calculationMethod: 'UMM_AL_QURA',
  ),
  (
    nameArabic: 'الرياض',
    nameEnglish: 'Riyadh',
    latitude: 24.7136,
    longitude: 46.6753,
    timeZoneId: 'Asia/Riyadh',
    calculationMethod: 'UMM_AL_QURA',
  ),
  (
    nameArabic: 'القاهرة',
    nameEnglish: 'Cairo',
    latitude: 30.0444,
    longitude: 31.2357,
    timeZoneId: 'Africa/Cairo',
    calculationMethod: 'EGYPT',
  ),
];

class PrayerTimesScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;

  const PrayerTimesScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  final NowDayRepository _repository = NowDayRepository();
  NowDaySnapshot? _snapshot;
  bool _loading = true;
  bool _locating = false;
  String? _error;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _repository.load();
      if (!mounted) return;
      setState(() {
        _snapshot = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _saveCity(_PrayerCity city) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('prayer_city_name', _isArabic ? city.nameArabic : city.nameEnglish);
      await prefs.setDouble('prayer_latitude', city.latitude);
      await prefs.setDouble('prayer_longitude', city.longitude);
      await prefs.setString('prayer_method', city.calculationMethod);
      await prefs.setString('prayer_timezone_id', city.timeZoneId);
      await prefs.setBool('prayer_uses_device_timezone', false);
      await prefs.setBool('prayer_uses_device_location', false);
      await AndroidNativeBridge.savePrayerPreferences(
        cityName: _isArabic ? city.nameArabic : city.nameEnglish,
        latitude: city.latitude,
        longitude: city.longitude,
        methodId: city.calculationMethod,
        timeZoneId: city.timeZoneId,
        usesDeviceTimeZone: false,
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final permissions = await AndroidNativeBridge.checkAndRequestPermissions(
        requestNotifications: false,
        requestLocation: true,
      );
      if (permissions['location'] != true) {
        throw PlatformException(
          code: 'LOCATION_PERMISSION_DENIED',
          message: _isArabic
              ? 'لم يُمنح إذن الموقع. يمكنك اختيار المدينة يدوياً.'
              : 'Location permission was not granted. You can choose a city manually.',
        );
      }
      final location = await AndroidNativeBridge.getCurrentLocation();
      final latitude = (location['latitude'] as num).toDouble();
      final longitude = (location['longitude'] as num).toDouble();
      final timeZoneId = location['timeZoneId']?.toString() ?? 'UTC';
      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        throw const FormatException('Device location coordinates are invalid.');
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('prayer_city_name', _isArabic ? 'موقعي الحالي' : 'Current location');
      await prefs.setDouble('prayer_latitude', latitude);
      await prefs.setDouble('prayer_longitude', longitude);
      await prefs.setString('prayer_method', 'MWL');
      await prefs.setString('prayer_timezone_id', timeZoneId);
      await prefs.setBool('prayer_uses_device_timezone', true);
      await prefs.setBool('prayer_uses_device_location', true);
      await AndroidNativeBridge.savePrayerPreferences(
        cityName: _isArabic ? 'موقعي الحالي' : 'Current location',
        latitude: latitude,
        longitude: longitude,
        methodId: 'MWL',
        timeZoneId: timeZoneId,
        usesDeviceTimeZone: true,
      );
      await _load();
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _error = error.message ??
            (_isArabic ? 'تعذّر استخدام الموقع الحالي.' : 'Current location is unavailable.');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _error = error.toString();
      });
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _chooseCity() async {
    final selected = await showModalBottomSheet<_PrayerCity>(
      context: context,
      backgroundColor: _palette.surfaceRaised,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsetsDirectional.fromSTEB(22, 8, 22, 24),
          children: [
            Text(
              _isArabic ? 'اختر مدينتك' : 'Choose your city',
              style: SakeenahV4Type.section(_palette),
            ),
            const SizedBox(height: 12),
            ..._prayerCities.map((city) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_isArabic ? city.nameArabic : city.nameEnglish),
                  subtitle: Text(city.timeZoneId, style: SakeenahV4Type.meta(_palette)),
                  trailing: Icon(
                    _isArabic ? Icons.arrow_back_ios_new_rounded : Icons.arrow_forward_ios_rounded,
                    size: 15,
                    color: _palette.inkFaint,
                  ),
                  onTap: () => Navigator.pop(context, city),
                )),
          ],
        ),
      ),
    );
    if (selected != null) await _saveCity(selected);
  }

  Future<void> _openQibla() async {
    final prefs = await AndroidNativeBridge.getPrayerPreferences();
    final latitude = (prefs['latitude'] as num?)?.toDouble() ?? 21.4225;
    final longitude = (prefs['longitude'] as num?)?.toDouble() ?? 39.8262;
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => QiblaCompassScreen(
        palette: _palette,
        isArabic: _isArabic,
        latitude: latitude,
        longitude: longitude,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    if (_loading && _snapshot == null) return _loadingView();
    if (_snapshot == null) return _errorView();

    final snapshot = _snapshot!;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 22, 22, 35),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isArabic ? 'الصلاة' : 'Prayer',
                      style: SakeenahV4Type.display(palette),
                    ),
                  ),
                  IconButton(
                    tooltip: _isArabic ? 'القبلة' : 'Qibla',
                    onPressed: _openQibla,
                    icon: Icon(Icons.explore_outlined, color: palette.mineral),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                snapshot.cityName,
                style: SakeenahV4Type.body(palette).copyWith(color: palette.copper),
              ),
              const SizedBox(height: 5),
              Text(
                _isArabic
                    ? 'المواقيت تُحسب محلياً من إحداثياتك وطريقة الحساب المختارة.'
                    : 'Times are calculated on-device from your saved coordinates and calculation method.',
                style: SakeenahV4Type.meta(palette),
              ),
              const SizedBox(height: 25),
              ...snapshot.prayers.map((prayer) => _prayerLine(prayer)),
              const SizedBox(height: 18),
              _divider(),
              const SizedBox(height: 18),
              _action(
                icon: Icons.location_on_outlined,
                title: _isArabic ? 'استخدام موقعي الحالي' : 'Use current location',
                subtitle: _isArabic ? 'بعد منح إذن الموقع التقريبي' : 'After granting approximate location permission',
                onTap: _locating ? null : _useCurrentLocation,
              ),
              _action(
                icon: Icons.location_city_outlined,
                title: _isArabic ? 'اختيار مدينة' : 'Choose a city',
                subtitle: _isArabic ? 'تحديد يدوي دون إذن الموقع' : 'Manual selection, no location permission needed',
                onTap: _chooseCity,
              ),
              if (!snapshot.locationIsExplicit) ...[
                const SizedBox(height: 12),
                Text(
                  _isArabic
                      ? 'المواقيت الحالية مرجعية لمكة المكرمة حتى تختار مدينتك.'
                      : 'Current times are a Makkah reference until you choose your city.',
                  style: SakeenahV4Type.meta(palette).copyWith(color: palette.copper),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: SakeenahV4Type.meta(palette).copyWith(color: palette.negative)),
              ],
            ]),
          ),
        ),
      ],
    );
  }

  Widget _prayerLine(SakeenahPrayerMoment prayer) {
    final palette = _palette;
    final isSunrise = prayer.id == 'SUNRISE';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isArabic ? prayer.nameArabic : prayer.nameEnglish,
                  style: SakeenahV4Type.section(palette).copyWith(
                    fontSize: isSunrise ? 16 : 19,
                    color: isSunrise ? palette.inkMuted : palette.ink,
                  ),
                ),
                if (isSunrise)
                  Text(_isArabic ? 'علامة زمنية بين الفجر والظهر' : 'A daylight marker between Fajr and Dhuhr',
                      style: SakeenahV4Type.meta(palette)),
              ],
            ),
          ),
          Text(
            prayer.formattedTime,
            style: TextStyle(
              color: isSunrise ? palette.inkMuted : palette.copper,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    final palette = _palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: palette.mineral),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SakeenahV4Type.body(palette).copyWith(fontWeight: FontWeight.w700)),
                  Text(subtitle, style: SakeenahV4Type.meta(palette)),
                ],
              ),
            ),
            if (_locating && icon == Icons.location_on_outlined)
              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: palette.copper))
            else
              Icon(_isArabic ? Icons.arrow_back_ios_new_rounded : Icons.arrow_forward_ios_rounded,
                  size: 14, color: palette.inkFaint),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Divider(height: 1, color: _palette.line);

  Widget _loadingView() => Center(
        child: SizedBox(
          width: 40,
          child: LinearProgressIndicator(minHeight: 2, backgroundColor: _palette.line, color: _palette.copper),
        ),
      );

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_isArabic ? 'تعذّر حساب المواقيت' : 'Prayer times are unavailable',
                  style: SakeenahV4Type.section(_palette)),
              const SizedBox(height: 8),
              Text(_error ?? '', textAlign: TextAlign.center, style: SakeenahV4Type.meta(_palette)),
              TextButton(onPressed: _load, child: Text(_isArabic ? 'إعادة المحاولة' : 'Retry')),
            ],
          ),
        ),
      );
}
