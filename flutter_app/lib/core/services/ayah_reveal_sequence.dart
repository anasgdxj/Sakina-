/// Token-preserving reveal helpers for Quran ayah word-by-word reading.
class AyahRevealSequence {
  AyahRevealSequence._();

  /// Returns non-whitespace words while retaining Arabic marks and punctuation.
  static List<String> words(String text) {
    return RegExp(r'\S+')
        .allMatches(text)
        .map((match) => match.group(0)!)
        .toList(growable: false);
  }

  /// Reveals the original text up to [visibleWordCount] words.
  ///
  /// The original substring is returned instead of rebuilding words, so
  /// harakat, Quranic marks, punctuation and spaces are not normalized.
  static String visibleText(String text, int visibleWordCount) {
    if (visibleWordCount <= 0 || text.isEmpty) return '';
    final matches = RegExp(r'\S+').allMatches(text).toList(growable: false);
    if (matches.isEmpty) return '';
    if (visibleWordCount >= matches.length) return text;
    return text.substring(0, matches[visibleWordCount - 1].end);
  }

  static int wordCount(String text) => RegExp(r'\S+').allMatches(text).length;

  static int clampVisibleWords(String text, int visibleWordCount) =>
      visibleWordCount.clamp(0, wordCount(text)).toInt();
}
