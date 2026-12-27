import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../data/quran_reader_store.dart';

class SakeenahPrayerMoment {
  final String id;
  final String nameArabic;
  final String nameEnglish;
  final String formattedTime;
  final int minuteOfDay;

  const SakeenahPrayerMoment({
    required this.id,
    required this.nameArabic,
    required this.nameEnglish,
    required this.formattedTime,
    required this.minuteOfDay,
  });
}

class NowDaySnapshot {
  final List<SakeenahPrayerMoment> prayers;
  final int currentLocalMinutes;
  final int utcOffsetMinutes;
  final String cityName;
  final bool locationIsExplicit;
  final String? hijriDate;
  final int pagesReadToday;
  final int? lastReadSurah;
  final int? lastReadAyah;

  const NowDaySnapshot({
    required this.prayers,
    required this.currentLocalMinutes,
    required this.utcOffsetMinutes,
    required this.cityName,
    required this.locationIsExplicit,
    required this.hijriDate,
    required this.pagesReadToday,
    required this.lastReadSurah,
    required this.lastReadAyah,
  });

  List<SakeenahPrayerMoment> get obligatoryPrayers =>
      prayers.where((prayer) => prayer.id != 'SUNRISE').toList(growable: false);
}

class NowDayRepository {
  static const Map<String, (String, String)> _labels = {
    'FAJR': ('الفجر', 'Fajr'),
    'SUNRISE': ('الشروق', 'Sunrise'),
    'DHUHR': ('الظهر', 'Dhuhr'),
    'ASR': ('العصر', 'Asr'),
    'MAGHRIB': ('المغرب', 'Maghrib'),
    'ISHA': ('العشاء', 'Isha'),
  };

  Future<NowDaySnapshot> load() async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
    } catch (_) {
      preferences = null;
    }

    Map<String, dynamic> nativePreferences = const {};
    try {
      nativePreferences = await AndroidNativeBridge.getPrayerPreferences();
    } catch (_) {
      nativePreferences = const {};
    }

    final latitude = _readCoordinate(
      preferences?.get('prayer_latitude') ?? nativePreferences['latitude'],
      21.4225,
      -90,
      90,
    );
    final longitude = _readCoordinate(
      preferences?.get('prayer_longitude') ?? nativePreferences['longitude'],
      39.8262,
      -180,
      180,
    );

    const supportedMethods = {
      'UMM_AL_QURA',
      'MWL',
      'ISNA',
      'EGYPT',
      'DIYANET',
      'KARACHI',
    };
    final rawMethod =
        preferences?.getString('prayer_method') ??
        nativePreferences['methodId']?.toString() ??
        'UMM_AL_QURA';
    final methodId = supportedMethods.contains(rawMethod) ? rawMethod : 'UMM_AL_QURA';

    final savedTimeZone =
        preferences?.getString('prayer_timezone_id') ??
        nativePreferences['timeZoneId']?.toString() ??
        'UTC';
    final usesDeviceTimeZone =
        preferences?.getBool('prayer_uses_device_timezone') ??
        nativePreferences['usesDeviceTimeZone'] == true;
    final cityName = preferences?.getString('prayer_city_name') ??
        nativePreferences['cityName']?.toString() ??
        'مكة المكرمة';
    final hasExplicitLocation =
        (preferences?.containsKey('prayer_latitude') == true &&
            preferences?.containsKey('prayer_longitude') == true) ||
        nativePreferences['hasExplicitLocation'] == true;

    late final ({
      Map<String, Map<String, dynamic>> prayers,
      int currentLocalMinutes,
      int utcOffsetMinutes,
    }) calculated;

    try {
      calculated = await AndroidNativeBridge.calculatePrayerTimes(
        latitude: latitude,
        longitude: longitude,
        methodId: methodId,
        timeZoneId: savedTimeZone,
        usesDeviceTimeZone: usesDeviceTimeZone,
      );
    } catch (_) {
      calculated = await AndroidNativeBridge.calculatePrayerTimes(
        latitude: latitude,
        longitude: longitude,
        methodId: methodId,
        timeZoneId: 'UTC',
        usesDeviceTimeZone: true,
      );
    }

    final moments = calculated.prayers.entries.map((entry) {
      final label = _labels[entry.key];
      if (label == null) {
        throw FormatException('Unknown prayer identifier: ${entry.key}');
      }
      final values = entry.value;
      final minute = values['minutes'];
      final time = values['time'];
      if (minute is! num || time is! String || minute < 0 || minute >= 1440) {
        throw FormatException('Invalid prayer time payload for ${entry.key}.');
      }
      return SakeenahPrayerMoment(
        id: entry.key,
        nameArabic: label.$1,
        nameEnglish: label.$2,
        formattedTime: time,
        minuteOfDay: minute.toInt(),
      );
    }).toList()
      ..sort((a, b) => a.minuteOfDay.compareTo(b.minuteOfDay));

    if (moments.where((moment) => moment.id != 'SUNRISE').length != 5) {
      throw const FormatException('The calculated prayer schedule is incomplete.');
    }

    String? hijriDate;
    try {
      final snapshot = await AndroidNativeBridge.getHijriSnapshot();
      hijriDate = snapshot['formattedHijriArabic']?.toString();
    } catch (_) {
      hijriDate = null;
    }

    var pagesReadToday = 0;
    try {
      final logs = await AndroidNativeBridge.getHabitLogs();
      final now = DateTime.now();
      final dateKey = '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      Map<String, dynamic>? today;
      for (final log in logs) {
        if (log['dateKey'] == dateKey) {
          today = log;
          break;
        }
      }
      final pages = today?['quranPagesRead'];
      pagesReadToday = pages is num ? pages.toInt().clamp(0, 604) : 0;
    } catch (_) {
      pagesReadToday = 0;
    }

    Map<String, int>? lastRead;
    try {
      lastRead = await QuranReaderStore.loadLastRead();
    } catch (_) {
      lastRead = null;
    }

    return NowDaySnapshot(
      prayers: List<SakeenahPrayerMoment>.unmodifiable(moments),
      currentLocalMinutes: calculated.currentLocalMinutes.clamp(0, 1439).toInt(),
      utcOffsetMinutes: calculated.utcOffsetMinutes,
      cityName: cityName,
      locationIsExplicit: hasExplicitLocation,
      hijriDate: hijriDate,
      pagesReadToday: pagesReadToday,
      lastReadSurah: lastRead?['surah'],
      lastReadAyah: lastRead?['ayah'],
    );
  }

  double _readCoordinate(
    Object? value,
    double fallback,
    double min,
    double max,
  ) {
    final parsed = value is num ? value.toDouble() : double.tryParse('$value');
    if (parsed == null || !parsed.isFinite || parsed < min || parsed > max) {
      return fallback;
    }
    return parsed;
  }
}
