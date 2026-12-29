import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';

import 'prayer_models.dart';

class PrayerLocationException implements Exception {
  final String code;
  final String message;

  const PrayerLocationException(this.code, this.message);

  @override
  String toString() => message;
}

class PrayerLocationService {
  Future<PrayerSettings> currentLocationSettings(
    PrayerSettings previous, {
    required bool isArabic,
  }) async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw PrayerLocationException(
        'LOCATION_SERVICES_DISABLED',
        isArabic
            ? 'فعّل خدمة الموقع في الجهاز ثم أعد المحاولة.'
            : 'Enable device location services and try again.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw PrayerLocationException(
        permission == LocationPermission.deniedForever
            ? 'LOCATION_PERMISSION_PERMANENTLY_DENIED'
            : 'LOCATION_PERMISSION_DENIED',
        isArabic
            ? 'لم يُمنح إذن الموقع. يمكنك اختيار المدينة يدويًا.'
            : 'Location permission was not granted. You can choose a city manually.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 20),
      ),
    );
    if (!position.latitude.isFinite ||
        !position.longitude.isFinite ||
        position.latitude < -90 ||
        position.latitude > 90 ||
        position.longitude < -180 ||
        position.longitude > 180) {
      throw const PrayerLocationException(
        'INVALID_LOCATION',
        'The device returned invalid coordinates.',
      );
    }

    String timeZoneId;
    try {
      timeZoneId = (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {
      timeZoneId = previous.timeZoneId;
    }

    return previous.copyWith(
      cityName: isArabic ? 'موقعي الحالي' : 'Current location',
      latitude: position.latitude,
      longitude: position.longitude,
      timeZoneId: timeZoneId,
      isConfigured: true,
      usesDeviceLocation: true,
    );
  }
}
