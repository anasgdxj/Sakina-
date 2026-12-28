import 'package:flutter/material.dart';

import '../core/theme/sakeenah_theme.dart';

/// Design primitives for the independent Sakeenah V4 experience.
///
/// This system intentionally avoids the legacy green/gold Islamic-app template:
/// a quiet ink/limestone foundation, oxidised copper for emphasis, and a cool
/// mineral accent reserved for navigation and time-based information.
@immutable
class SakeenahV4Palette {
  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceRaised;
  final Color ink;
  final Color inkMuted;
  final Color inkFaint;
  final Color line;
  final Color copper;
  final Color copperSoft;
  final Color mineral;
  final Color mineralSoft;
  final Color positive;
  final Color negative;

  const SakeenahV4Palette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.line,
    required this.copper,
    required this.copperSoft,
    required this.mineral,
    required this.mineralSoft,
    required this.positive,
    required this.negative,
  });

  static const light = SakeenahV4Palette(
    isDark: false,
    canvas: Color(0xFFF2F0EA),
    surface: Color(0xFFE9E6DE),
    surfaceRaised: Color(0xFFFAF8F3),
    ink: Color(0xFF20282B),
    inkMuted: Color(0xFF697276),
    inkFaint: Color(0xFF969C9B),
    line: Color(0xFFD8D5CC),
    copper: Color(0xFF9C5C40),
    copperSoft: Color(0xFFE8D6CA),
    mineral: Color(0xFF617D85),
    mineralSoft: Color(0xFFD7E1E0),
    positive: Color(0xFF54796C),
    negative: Color(0xFF9D514A),
  );

  static const dark = SakeenahV4Palette(
    isDark: true,
    canvas: Color(0xFF11191E),
    surface: Color(0xFF1A252B),
    surfaceRaised: Color(0xFF202D33),
    ink: Color(0xFFECEBE5),
    inkMuted: Color(0xFFADB8B8),
    inkFaint: Color(0xFF7C8B8E),
    line: Color(0xFF34434A),
    copper: Color(0xFFD19A78),
    copperSoft: Color(0xFF49382F),
    mineral: Color(0xFF9DB9BC),
    mineralSoft: Color(0xFF2A3D42),
    positive: Color(0xFF91B7A2),
    negative: Color(0xFFE1958D),
  );

  factory SakeenahV4Palette.fromBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  factory SakeenahV4Palette.fromChrono({
    required SakeenahThemeMode mode,
    DateTime? now,
  }) {
    final moment = now ?? DateTime.now();
    final chrono = SakeenahSanctuaryPalette.resolve(
      mode: mode,
      platformBrightness: mode == SakeenahThemeMode.obsidianNight
          ? Brightness.dark
          : Brightness.light,
      now: moment,
    );
    final base = chrono.isDark ? dark : light;
    return SakeenahV4Palette(
      isDark: chrono.isDark,
      canvas: chrono.canvas,
      surface: Color.lerp(chrono.canvas, chrono.surface, 0.46)!,
      surfaceRaised: chrono.surface,
      ink: chrono.ink,
      inkMuted: chrono.inkMuted,
      inkFaint: chrono.inkSubtle,
      line: chrono.hairline,
      copper: chrono.isDark
          ? chrono.terracotta
          : Color.lerp(chrono.terracotta, chrono.ink, 0.55)!,
      copperSoft: chrono.terracottaSoft,
      mineral: chrono.celestial,
      mineralSoft: chrono.celestialSoft,
      positive: base.positive,
      negative: base.negative,
    );
  }
}

abstract final class SakeenahV4Type {
  static const String arabic = 'IBMPlexSansArabic';
  static const String quran = 'Amiri';

  static TextStyle display(SakeenahV4Palette palette) => TextStyle(
        fontFamily: arabic,
        color: palette.ink,
        fontSize: 34,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle section(SakeenahV4Palette palette) => TextStyle(
        fontFamily: arabic,
        color: palette.ink,
        fontSize: 20,
        height: 1.35,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle body(SakeenahV4Palette palette) => TextStyle(
        fontFamily: arabic,
        color: palette.ink,
        fontSize: 14,
        height: 1.75,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle meta(SakeenahV4Palette palette) => TextStyle(
        fontFamily: arabic,
        color: palette.inkMuted,
        fontSize: 11,
        height: 1.6,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle quranText(SakeenahV4Palette palette) => TextStyle(
        fontFamily: quran,
        color: palette.ink,
        fontSize: 28,
        height: 2.15,
        fontWeight: FontWeight.w600,
      );
}
