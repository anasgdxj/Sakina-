import 'package:timezone/timezone.dart' as tz;

enum PrayerCalculationMethod {
  ummAlQura('UMM_AL_QURA'),
  muslimWorldLeague('MWL'),
  egyptian('EGYPT'),
  turkiye('DIYANET'),
  karachi('KARACHI'),
  isna('ISNA');

  const PrayerCalculationMethod(this.id);
  final String id;

  String label(bool isArabic) => switch (this) {
        PrayerCalculationMethod.ummAlQura => isArabic ? 'أم القرى' : 'Umm al-Qura',
        PrayerCalculationMethod.muslimWorldLeague =>
          isArabic ? 'رابطة العالم الإسلامي' : 'Muslim World League',
        PrayerCalculationMethod.egyptian =>
          isArabic ? 'الهيئة المصرية العامة للمساحة' : 'Egyptian General Authority',
        PrayerCalculationMethod.turkiye =>
          isArabic ? 'ديانت التركية (تقريبي)' : 'Diyanet (approximation)',
        PrayerCalculationMethod.karachi =>
          isArabic ? 'جامعة كراتشي' : 'University of Karachi',
        PrayerCalculationMethod.isna =>
          isArabic ? 'أمريكا الشمالية (ISNA)' : 'ISNA (North America)',
      };

  static PrayerCalculationMethod fromId(String? id) {
    return switch (id?.toUpperCase()) {
      'MWL' => PrayerCalculationMethod.muslimWorldLeague,
      'EGYPT' => PrayerCalculationMethod.egyptian,
      'DIYANET' || 'TURKIYE' => PrayerCalculationMethod.turkiye,
      'KARACHI' => PrayerCalculationMethod.karachi,
      'ISNA' => PrayerCalculationMethod.isna,
      _ => PrayerCalculationMethod.ummAlQura,
    };
  }
}

enum PrayerMadhab {
  hanafi,
  shafi;

  String label(bool isArabic) => switch (this) {
        PrayerMadhab.hanafi => isArabic ? 'حنفي' : 'Hanafi',
        PrayerMadhab.shafi => isArabic ? 'شافعي' : 'Shafi',
      };

  static PrayerMadhab fromId(String? value) =>
      value?.toLowerCase() == 'shafi' ? PrayerMadhab.shafi : PrayerMadhab.hanafi;
}

class PrayerCityPreset {
  final String id;
  final String nameArabic;
  final String nameEnglish;
  final double latitude;
  final double longitude;
  final String timeZoneId;
  final PrayerCalculationMethod calculationMethod;

  const PrayerCityPreset({
    required this.id,
    required this.nameArabic,
    required this.nameEnglish,
    required this.latitude,
    required this.longitude,
    required this.timeZoneId,
    required this.calculationMethod,
  });

  String label(bool isArabic) => isArabic ? nameArabic : nameEnglish;

  static const List<PrayerCityPreset> all = [
    PrayerCityPreset(
      id: 'istanbul',
      nameArabic: 'إسطنبول',
      nameEnglish: 'Istanbul',
      latitude: 41.0082,
      longitude: 28.9784,
      timeZoneId: 'Europe/Istanbul',
      calculationMethod: PrayerCalculationMethod.turkiye,
    ),
    PrayerCityPreset(
      id: 'ankara',
      nameArabic: 'أنقرة',
      nameEnglish: 'Ankara',
      latitude: 39.9334,
      longitude: 32.8597,
      timeZoneId: 'Europe/Istanbul',
      calculationMethod: PrayerCalculationMethod.turkiye,
    ),
    PrayerCityPreset(
      id: 'damascus',
      nameArabic: 'دمشق',
      nameEnglish: 'Damascus',
      latitude: 33.5138,
      longitude: 36.2765,
      timeZoneId: 'Asia/Damascus',
      calculationMethod: PrayerCalculationMethod.muslimWorldLeague,
    ),
    PrayerCityPreset(
      id: 'aleppo',
      nameArabic: 'حلب',
      nameEnglish: 'Aleppo',
      latitude: 36.2021,
      longitude: 37.1343,
      timeZoneId: 'Asia/Damascus',
      calculationMethod: PrayerCalculationMethod.muslimWorldLeague,
    ),
    PrayerCityPreset(
      id: 'makkah',
      nameArabic: 'مكة المكرمة',
      nameEnglish: 'Makkah',
      latitude: 21.4225,
      longitude: 39.8262,
      timeZoneId: 'Asia/Riyadh',
      calculationMethod: PrayerCalculationMethod.ummAlQura,
    ),
    PrayerCityPreset(
      id: 'madinah',
      nameArabic: 'المدينة المنورة',
      nameEnglish: 'Madinah',
      latitude: 24.4672,
      longitude: 39.6111,
      timeZoneId: 'Asia/Riyadh',
      calculationMethod: PrayerCalculationMethod.ummAlQura,
    ),
    PrayerCityPreset(
      id: 'riyadh',
      nameArabic: 'الرياض',
      nameEnglish: 'Riyadh',
      latitude: 24.7136,
      longitude: 46.6753,
      timeZoneId: 'Asia/Riyadh',
      calculationMethod: PrayerCalculationMethod.ummAlQura,
    ),
    PrayerCityPreset(
      id: 'cairo',
      nameArabic: 'القاهرة',
      nameEnglish: 'Cairo',
      latitude: 30.0444,
      longitude: 31.2357,
      timeZoneId: 'Africa/Cairo',
      calculationMethod: PrayerCalculationMethod.egyptian,
    ),
    PrayerCityPreset(
      id: 'amman',
      nameArabic: 'عمّان',
      nameEnglish: 'Amman',
      latitude: 31.9454,
      longitude: 35.9284,
      timeZoneId: 'Asia/Amman',
      calculationMethod: PrayerCalculationMethod.muslimWorldLeague,
    ),
    PrayerCityPreset(
      id: 'dubai',
      nameArabic: 'دبي',
      nameEnglish: 'Dubai',
      latitude: 25.2048,
      longitude: 55.2708,
      timeZoneId: 'Asia/Dubai',
      calculationMethod: PrayerCalculationMethod.ummAlQura,
    ),
    PrayerCityPreset(
      id: 'bucharest',
      nameArabic: 'بوخارست',
      nameEnglish: 'Bucharest',
      latitude: 44.4268,
      longitude: 26.1025,
      timeZoneId: 'Europe/Bucharest',
      calculationMethod: PrayerCalculationMethod.muslimWorldLeague,
    ),
    PrayerCityPreset(
      id: 'london',
      nameArabic: 'لندن',
      nameEnglish: 'London',
      latitude: 51.5072,
      longitude: -0.1276,
      timeZoneId: 'Europe/London',
      calculationMethod: PrayerCalculationMethod.muslimWorldLeague,
    ),
  ];

  static PrayerCityPreset? byId(String? id) {
    for (final city in all) {
      if (city.id == id) return city;
    }
    return null;
  }
}

class PrayerSettings {
  final String cityName;
  final double latitude;
  final double longitude;
  final String timeZoneId;
  final PrayerCalculationMethod calculationMethod;
  final PrayerMadhab madhab;
  final bool isConfigured;
  final bool usesDeviceLocation;
  final bool remindersEnabled;
  final int reminderMinutesBefore;

  const PrayerSettings({
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.timeZoneId,
    required this.calculationMethod,
    required this.madhab,
    required this.isConfigured,
    required this.usesDeviceLocation,
    required this.remindersEnabled,
    required this.reminderMinutesBefore,
  });

  static PrayerSettings get initial {
    final city = PrayerCityPreset.byId('istanbul')!;
    return PrayerSettings(
      cityName: city.nameArabic,
      latitude: city.latitude,
      longitude: city.longitude,
      timeZoneId: city.timeZoneId,
      calculationMethod: city.calculationMethod,
      madhab: PrayerMadhab.hanafi,
      isConfigured: false,
      usesDeviceLocation: false,
      remindersEnabled: false,
      reminderMinutesBefore: 10,
    );
  }

  PrayerSettings copyWith({
    String? cityName,
    double? latitude,
    double? longitude,
    String? timeZoneId,
    PrayerCalculationMethod? calculationMethod,
    PrayerMadhab? madhab,
    bool? isConfigured,
    bool? usesDeviceLocation,
    bool? remindersEnabled,
    int? reminderMinutesBefore,
  }) {
    return PrayerSettings(
      cityName: cityName ?? this.cityName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timeZoneId: timeZoneId ?? this.timeZoneId,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      madhab: madhab ?? this.madhab,
      isConfigured: isConfigured ?? this.isConfigured,
      usesDeviceLocation: usesDeviceLocation ?? this.usesDeviceLocation,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderMinutesBefore: reminderMinutesBefore ?? this.reminderMinutesBefore,
    );
  }
}

class PrayerMoment {
  final String id;
  final String nameArabic;
  final String nameEnglish;
  final tz.TZDateTime time;

  const PrayerMoment({
    required this.id,
    required this.nameArabic,
    required this.nameEnglish,
    required this.time,
  });

  String name(bool isArabic) => isArabic ? nameArabic : nameEnglish;

  int get minuteOfDay => time.hour * 60 + time.minute;
}

class PrayerDaySchedule {
  final PrayerSettings settings;
  final tz.Location timeZone;
  final tz.TZDateTime date;
  final PrayerMoment fajr;
  final PrayerMoment sunrise;
  final PrayerMoment dhuhr;
  final PrayerMoment asr;
  final PrayerMoment maghrib;
  final PrayerMoment isha;

  const PrayerDaySchedule({
    required this.settings,
    required this.timeZone,
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  List<PrayerMoment> get prayers => [fajr, dhuhr, asr, maghrib, isha];

  tz.TZDateTime get imsak => fajr.time.subtract(const Duration(minutes: 10));
  tz.TZDateTime get iftar => maghrib.time;

  int get currentLocalMinutes {
    final now = tz.TZDateTime.now(timeZone);
    return now.hour * 60 + now.minute;
  }

  int get utcOffsetMinutes =>
      tz.TZDateTime.now(timeZone).timeZoneOffset.inMinutes;
}

class NextPrayerEvent {
  final PrayerMoment prayer;
  final tz.TZDateTime time;
  final Duration remaining;

  const NextPrayerEvent({
    required this.prayer,
    required this.time,
    required this.remaining,
  });
}
