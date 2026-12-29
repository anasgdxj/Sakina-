import 'package:adhan_dart/adhan_dart.dart' as adhan;
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as timezone_data;

import 'prayer_models.dart';

class PrayerCalculationService {
  PrayerCalculationService({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  static bool _timeZonesInitialized = false;

  static void initializeTimeZones() {
    if (_timeZonesInitialized) return;
    timezone_data.initializeTimeZones();
    _timeZonesInitialized = true;
  }

  tz.Location locationFor(String identifier) {
    initializeTimeZones();
    try {
      return tz.getLocation(identifier);
    } catch (_) {
      throw FormatException('Unknown IANA time zone: $identifier');
    }
  }

  Future<PrayerDaySchedule> calculateForDate(
    PrayerSettings settings, {
    DateTime? date,
  }) async {
    final location = locationFor(settings.timeZoneId);
    // Resolve today's date in the selected city, not the phone's timezone.
    final requestedDay = date ?? tz.TZDateTime.from(_clock(), location);
    final localDate = tz.TZDateTime(
      location,
      requestedDay.year,
      requestedDay.month,
      requestedDay.day,
    );
    final coordinates = adhan.Coordinates(
      settings.latitude,
      settings.longitude,
    );
    final parameters = _calculationParameters(settings)
      ..madhab = settings.madhab == PrayerMadhab.hanafi
          ? adhan.Madhab.hanafi
          : adhan.Madhab.shafi
      ..highLatitudeRule = adhan.HighLatitudeRule.recommended(coordinates)
      ..rounding = adhan.Rounding.nearest;

    final times = adhan.PrayerTimes(
      coordinates: coordinates,
      date: localDate,
      calculationParameters: parameters,
      precision: false,
    );

    tz.TZDateTime toLocal(DateTime utcTime) =>
        tz.TZDateTime.from(utcTime, location);

    return PrayerDaySchedule(
      settings: settings,
      timeZone: location,
      date: localDate,
      fajr: PrayerMoment(
        id: 'FAJR',
        nameArabic: 'الفجر',
        nameEnglish: 'Fajr',
        time: toLocal(times.fajr),
      ),
      sunrise: PrayerMoment(
        id: 'SUNRISE',
        nameArabic: 'الشروق',
        nameEnglish: 'Sunrise',
        time: toLocal(times.sunrise),
      ),
      dhuhr: PrayerMoment(
        id: 'DHUHR',
        nameArabic: 'الظهر',
        nameEnglish: 'Dhuhr',
        time: toLocal(times.dhuhr),
      ),
      asr: PrayerMoment(
        id: 'ASR',
        nameArabic: 'العصر',
        nameEnglish: 'Asr',
        time: toLocal(times.asr),
      ),
      maghrib: PrayerMoment(
        id: 'MAGHRIB',
        nameArabic: 'المغرب',
        nameEnglish: 'Maghrib',
        time: toLocal(times.maghrib),
      ),
      isha: PrayerMoment(
        id: 'ISHA',
        nameArabic: 'العشاء',
        nameEnglish: 'Isha',
        time: toLocal(times.isha),
      ),
    );
  }

  Future<NextPrayerEvent> nextPrayer(
    PrayerSettings settings, {
    DateTime? now,
  }) async {
    final location = locationFor(settings.timeZoneId);
    final localNow = tz.TZDateTime.from(now ?? _clock(), location);
    final today = await calculateForDate(settings, date: localNow);
    for (final prayer in today.prayers) {
      if (prayer.time.isAfter(localNow)) {
        return NextPrayerEvent(
          prayer: prayer,
          time: prayer.time,
          remaining: prayer.time.difference(localNow),
        );
      }
    }

    final tomorrow = await calculateForDate(
      settings,
      date: DateTime.utc(localNow.year, localNow.month, localNow.day + 1),
    );
    return NextPrayerEvent(
      prayer: tomorrow.fajr,
      time: tomorrow.fajr.time,
      remaining: tomorrow.fajr.time.difference(localNow),
    );
  }

  adhan.CalculationParameters _calculationParameters(
    PrayerSettings settings,
  ) {
    return switch (settings.calculationMethod) {
      PrayerCalculationMethod.ummAlQura =>
        adhan.CalculationMethodParameters.ummAlQura(),
      PrayerCalculationMethod.muslimWorldLeague =>
        adhan.CalculationMethodParameters.muslimWorldLeague(),
      PrayerCalculationMethod.egyptian =>
        adhan.CalculationMethodParameters.egyptian(),
      PrayerCalculationMethod.turkiye =>
        adhan.CalculationMethodParameters.turkiye(),
      PrayerCalculationMethod.karachi =>
        adhan.CalculationMethodParameters.karachi(),
      PrayerCalculationMethod.isna =>
        adhan.CalculationMethodParameters.northAmerica(),
    };
  }
}
