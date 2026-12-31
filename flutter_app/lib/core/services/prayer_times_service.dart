import 'dart:math' as math;

import '../../data/offline_corpus.dart';

class PrayerTimesService {
  static const Map<String, (double, double, int?)> _methods = {
    'UMM_AL_QURA': (18.5, 0, 90),
    'MWL': (18, 17, null),
    'ISNA': (15, 15, null),
    'EGYPT': (19.5, 17.5, null),
    'DIYANET': (18, 17, null),
    'KARACHI': (18, 18, null),
  };

  static List<PrayerTimeSlot> calculate({
    required double latitude,
    required double longitude,
    required DateTime date,
    String methodId = 'UMM_AL_QURA',
  }) {
    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw ArgumentError.value(latitude, 'latitude', 'Must be between -90 and 90.');
    }
    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      throw ArgumentError.value(longitude, 'longitude', 'Must be between -180 and 180.');
    }

    final method = _methods[methodId] ?? _methods['UMM_AL_QURA']!;
    final timezoneHours = date.timeZoneOffset.inMinutes / 60.0;
    final jd = _julianDate(date.year, date.month, date.day) -
        longitude / (15.0 * 24.0);
    final sun = _sunPosition(jd + 0.5);
    final declination = sun.$1;
    final equationOfTime = sun.$2;
    final transit = 12.0 + timezoneHours - longitude / 15.0 - equationOfTime;

    final sunriseDifference = _hourAngle(latitude, declination, 0.8333);
    final sunrise = transit - sunriseDifference;
    final sunset = transit + _hourAngle(latitude, declination, 0.8333);
    final fajr = transit - _hourAngle(latitude, declination, method.$1);

    final asrAltitude = _degrees(
      math.atan(
        1.0 /
            (1.0 +
                math.tan(
                  _radians((latitude - declination).abs()),
                )),
      ),
    );
    final asr = transit + _hourAngle(latitude, declination, -asrAltitude);
    final maghrib = sunset + 2.0 / 60.0;
    final isha = method.$3 != null
        ? maghrib + method.$3! / 60.0
        : transit + _hourAngle(latitude, declination, method.$2);

    final minutes = <String, int>{
      'FAJR': _hoursToMinutes(fajr),
      'SUNRISE': _hoursToMinutes(sunrise),
      'DHUHR': _hoursToMinutes(transit + 2.0 / 60.0),
      'ASR': _hoursToMinutes(asr),
      'MAGHRIB': _hoursToMinutes(maghrib),
      'ISHA': _hoursToMinutes(isha),
    };

    const names = <String, (String, String)>{
      'FAJR': ('الفجر', 'Fajr'),
      'SUNRISE': ('الشروق', 'Sunrise'),
      'DHUHR': ('الظهر', 'Dhuhr'),
      'ASR': ('العصر', 'Asr'),
      'MAGHRIB': ('المغرب', 'Maghrib'),
      'ISHA': ('العشاء', 'Isha'),
    };

    return minutes.entries.map((entry) {
      final label = names[entry.key]!;
      return PrayerTimeSlot(
        id: entry.key,
        nameAr: label.$1,
        nameEn: label.$2,
        formattedTime: formatMinutes(entry.value),
        minutesOfDay: entry.value,
      );
    }).toList(growable: false);
  }

  static PrayerTimeSlot nextPrayerForNow(
    List<PrayerTimeSlot> schedule,
    DateTime now,
  ) {
    final nowMinutes = now.hour * 60 + now.minute;
    for (final prayer in schedule) {
      if (prayer.id != 'SUNRISE' && prayer.minutesOfDay > nowMinutes) {
        return prayer;
      }
    }
    return schedule.firstWhere((prayer) => prayer.id == 'FAJR');
  }

  static int minutesUntilNextPrayer(
    List<PrayerTimeSlot> schedule,
    DateTime now,
  ) {
    final next = nextPrayerForNow(schedule, now);
    final nowMinutes = now.hour * 60 + now.minute;
    return (next.minutesOfDay - nowMinutes + 1440) % 1440;
  }

  static double progressBetweenPrayers(
    List<PrayerTimeSlot> schedule,
    DateTime now,
  ) {
    final prayers = schedule.where((slot) => slot.id != 'SUNRISE').toList();
    if (prayers.length < 2) return 0;

    final nowMinutes = now.hour * 60 + now.minute;
    final nextIndex = prayers.indexWhere((slot) => slot.minutesOfDay > nowMinutes);

    final int previous;
    final int next;
    if (nextIndex == -1) {
      previous = prayers.last.minutesOfDay;
      next = prayers.first.minutesOfDay + 1440;
    } else {
      previous = nextIndex == 0
          ? prayers.last.minutesOfDay - 1440
          : prayers[nextIndex - 1].minutesOfDay;
      next = prayers[nextIndex].minutesOfDay;
    }
    return ((nowMinutes - previous) / (next - previous))
        .clamp(0.0, 1.0)
        .toDouble();
  }

  static String formatMinutes(int minutes) {
    final normalized = ((minutes % 1440) + 1440) % 1440;
    final hour = normalized ~/ 60;
    final minute = normalized % 60;
    return hour.toString().padLeft(2, '0') + ':' + minute.toString().padLeft(2, '0');
  }

  static double _julianDate(int year, int month, int day) {
    var adjustedYear = year;
    var adjustedMonth = month;
    if (adjustedMonth <= 2) {
      adjustedYear -= 1;
      adjustedMonth += 12;
    }
    final a = (adjustedYear / 100).floorToDouble();
    final b = 2 - a + (a / 4).floorToDouble();
    return (365.25 * (adjustedYear + 4716)).floorToDouble() +
        (30.6001 * (adjustedMonth + 1)).floorToDouble() +
        day +
        b -
        1524.5;
  }

  static (double, double) _sunPosition(double julianDate) {
    final days = julianDate - 2451545.0;
    final meanAnomaly = _fixAngle(357.529 + 0.98560028 * days);
    final meanLongitude = _fixAngle(280.459 + 0.98564736 * days);
    final eclipticLongitude = _fixAngle(
      meanLongitude +
          1.915 * math.sin(_radians(meanAnomaly)) +
          0.020 * math.sin(_radians(2 * meanAnomaly)),
    );
    final obliquity = 23.439 - 0.00000036 * days;
    final rightAscension = _degrees(
          math.atan2(
            math.cos(_radians(obliquity)) *
                math.sin(_radians(eclipticLongitude)),
            math.cos(_radians(eclipticLongitude)),
          ),
        ) /
        15.0;
    final declination = _degrees(
      math.asin(
        math.sin(_radians(obliquity)) *
            math.sin(_radians(eclipticLongitude)),
      ),
    );
    final equationOfTime =
        meanLongitude / 15.0 - _fixHour(rightAscension);
    return (declination, equationOfTime);
  }

  static double _hourAngle(double latitude, double declination, double angle) {
    final numerator = -math.sin(_radians(angle)) -
        math.sin(_radians(latitude)) * math.sin(_radians(declination));
    final denominator =
        math.cos(_radians(latitude)) * math.cos(_radians(declination));
    final cosine = (numerator / denominator).clamp(-1.0, 1.0).toDouble();
    return _degrees(math.acos(cosine)) / 15.0;
  }

  static int _hoursToMinutes(double hours) =>
      (_fixHour(hours) * 60.0).round() % 1440;

  static double _fixAngle(double angle) => (angle % 360.0 + 360.0) % 360.0;

  static double _fixHour(double hour) => (hour % 24.0 + 24.0) % 24.0;

  static double _radians(double degrees) => degrees * math.pi / 180.0;

  static double _degrees(double radians) => radians * 180.0 / math.pi;
}
