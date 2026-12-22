/// Converts Arabic-Indic and Persian numerals in prayer-time strings to 0–9.
///
/// Prayer times stay visually consistent across Arabic and non-Arabic UI locales,
/// while surrounding labels and descriptions remain localized.
String normalizePrayerTimeDigits(String value) {
  const western = '0123456789';
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';

  return value.split('').map((character) {
    final arabicIndex = arabicIndic.indexOf(character);
    if (arabicIndex >= 0) return western[arabicIndex];

    final persianIndex = persian.indexOf(character);
    if (persianIndex >= 0) return western[persianIndex];

    return character;
  }).join();
}
