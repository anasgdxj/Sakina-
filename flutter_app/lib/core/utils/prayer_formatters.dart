/// Pure, locale-stable formatting utilities for prayer countdowns and Qibla
/// compass bearings.
///
/// All numeric output uses Western digits (0–9) to match Sakeenah 2.1.7's
/// prayer-time display convention across Arabic and English UI.

/// Computes non-negative minutes from [currentMinutes] to [targetMinutes],
/// wrapping cleanly across midnight into `[0, 1439]`.
int minutesUntilNextPrayer(int currentMinutes, int targetMinutes) {
  final current = ((currentMinutes % 1440) + 1440) % 1440;
  final target = ((targetMinutes % 1440) + 1440) % 1440;
  final delta = target - current;
  return delta >= 0 ? delta : delta + 1440;
}

/// Formats a countdown duration in [totalMinutes] using Western two-digit
/// hours and minutes.
///
/// Negative values are clamped to `0`.
/// Example outputs: `'02 س  15 د'` (Arabic), `'02 h  15 m'` (English).
String formatPrayerCountdown(int totalMinutes, {required bool isArabic}) {
  final safeMinutes = totalMinutes < 0 ? 0 : totalMinutes;
  final hours = (safeMinutes ~/ 60).toString().padLeft(2, '0');
  final minutes = (safeMinutes % 60).toString().padLeft(2, '0');
  if (isArabic) {
    return '$hours س  $minutes د';
  }
  return '$hours h  $minutes m';
}

/// Normalizes any finite bearing angle into `[0.0, 360.0)`.
///
/// Returns `null` when [degrees] is `NaN` or infinite.
double? normalizeCompassBearing(double degrees) {
  if (!degrees.isFinite) return null;
  final normalized = ((degrees % 360.0) + 360.0) % 360.0;
  return normalized >= 360.0 ? 0.0 : normalized;
}

/// Formats a Qibla bearing in [degrees] with its rounded integer angle and
/// 8-point cardinal direction label.
///
/// Returns `null` when [degrees] is `NaN` or infinite.
/// Example outputs: `'136° · جنوب شرق'` (Arabic), `'136° · SE'` (English).
String? formatQiblaBearing(double degrees, {required bool isArabic}) {
  final normalized = normalizeCompassBearing(degrees);
  if (normalized == null) return null;

  final rounded = normalized.round() % 360;
  const arabicDirections = <String>[
    'شمال',
    'شمال شرق',
    'شرق',
    'جنوب شرق',
    'جنوب',
    'جنوب غرب',
    'غرب',
    'شمال غرب',
  ];
  const englishDirections = <String>[
    'N',
    'NE',
    'E',
    'SE',
    'S',
    'SW',
    'W',
    'NW',
  ];
  final index = ((rounded + 22.5) ~/ 45) % 8;
  final direction = isArabic ? arabicDirections[index] : englishDirections[index];
  return '$rounded° · $direction';
}
