/// Safely formats a membership/plan feature entry that may come from a raw
/// platform/JSON Map or a plain String.
///
/// Prevents raw Dart map dumps such as `{key: ..., titleAr: ..., titleEn: ...}`
/// from ever being rendered directly in the UI (observed on the ANASQOR Plus
/// cards in the Advanced Features screen).
String formatSanctuaryFeatureLabel(
  Object? rawFeature, {
  required bool isArabic,
}) {
  if (rawFeature == null) return '';
  if (rawFeature is String) return rawFeature.trim();
  if (rawFeature is Map) {
    final preferredKey = isArabic ? 'titleAr' : 'titleEn';
    final fallbackKey = isArabic ? 'titleEn' : 'titleAr';
    final preferred = rawFeature[preferredKey]?.toString().trim();
    if (preferred != null && preferred.isNotEmpty) return preferred;
    final fallback = rawFeature[fallbackKey]?.toString().trim();
    if (fallback != null && fallback.isNotEmpty) return fallback;
    final title = rawFeature['title']?.toString().trim();
    if (title != null && title.isNotEmpty) return title;
    final key = rawFeature['key']?.toString().trim();
    if (key != null && key.isNotEmpty) return key;
  }
  return rawFeature.toString().trim();
}

/// Filters a list of raw plan features for the given membership tier while
/// returning clean localized display strings.
List<String> extractPlanFeatureLabels(
  Iterable<dynamic> rawFeatures, {
  required bool isArabic,
  required bool isPlusPlan,
}) {
  final flagKey = isPlusPlan ? 'plusIncluded' : 'freeIncluded';
  final labels = <String>[];
  for (final item in rawFeatures) {
    if (item is Map) {
      final included = item[flagKey];
      if (included is bool && !included) continue;
    }
    final label = formatSanctuaryFeatureLabel(item, isArabic: isArabic);
    if (label.isNotEmpty) labels.add(label);
  }
  return labels;
}
