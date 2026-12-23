import 'package:shared_preferences/shared_preferences.dart';

/// Shared, type-safe readers for [SharedPreferences] values migrated from
/// legacy Android DataStore / Kotlin preference entries.
///
/// Older builds could store numbers as `int` instead of `double`, or booleans
/// as strings. Calling typed getters directly (`getDouble`, `getBool`, etc.)
/// throws a `TypeError` in those cases; these helpers read untyped values via
/// [SharedPreferences.get] and convert them safely.

/// Reads a finite [double] from [prefs] for [key], returning `null` if missing,
/// non-numeric, `NaN`, or infinite.
double? readStoredDouble(SharedPreferences? prefs, String key) {
  if (prefs == null) return null;
  final value = prefs.get(key);
  double? parsed;
  if (value is num) {
    parsed = value.toDouble();
  } else if (value is String) {
    parsed = double.tryParse(value.trim());
  }
  if (parsed == null || !parsed.isFinite) return null;
  return parsed;
}

/// Reads an [int] from [prefs] for [key], accepting `int`, finite `num`, or
/// integer/numeric strings.
int? readStoredInt(SharedPreferences? prefs, String key) {
  if (prefs == null) return null;
  final value = prefs.get(key);
  if (value is int) return value;
  if (value is num) {
    final asDouble = value.toDouble();
    return asDouble.isFinite ? asDouble.toInt() : null;
  }
  if (value is String) {
    final trimmed = value.trim();
    final direct = int.tryParse(trimmed);
    if (direct != null) return direct;
    final asDouble = double.tryParse(trimmed);
    if (asDouble != null && asDouble.isFinite && asDouble == asDouble.truncateToDouble()) {
      return asDouble.toInt();
    }
  }
  return null;
}

/// Reads a non-empty trimmed [String] from [prefs] for [key], returning `null`
/// if missing, not a [String], or blank.
String? readStoredString(SharedPreferences? prefs, String key) {
  if (prefs == null) return null;
  final value = prefs.get(key);
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Reads a [bool] from [prefs] for [key], accepting `bool`, `'true'`/`'false'`
/// (case-insensitive), or `1`/`0`. Returns [defaultValue] when absent or
/// unrecognized.
bool readStoredBool(
  SharedPreferences? prefs,
  String key, {
  bool defaultValue = false,
}) {
  if (prefs == null) return defaultValue;
  final value = prefs.get(key);
  if (value is bool) return value;
  if (value is int) {
    if (value == 1) return true;
    if (value == 0) return false;
  }
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'true':
      case '1':
        return true;
      case 'false':
      case '0':
        return false;
    }
  }
  return defaultValue;
}

/// Returns `true` when [latitude] and [longitude] are both finite and within
/// valid geographic bounds (`[-90, 90]` and `[-180, 180]`).
bool isValidCoordinatePair(double? latitude, double? longitude) {
  if (latitude == null || longitude == null) return false;
  if (!latitude.isFinite || !longitude.isFinite) return false;
  return latitude >= -90 && latitude <= 90 && longitude >= -180 && longitude <= 180;
}
