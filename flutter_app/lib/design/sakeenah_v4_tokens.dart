import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/sakeenah_theme.dart';

/// Sakeenah's three-mode visual system. Light and dark are always opaque;
/// only glass mode intentionally uses translucent surfaces and backdrop blur.
@immutable
class SakeenahV4Palette {
  final bool isDark;
  final bool isGlass;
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
    required this.isGlass,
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
    isGlass: false,
    canvas: Color(0xFFF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    ink: Color(0xFF1D1D1F),
    inkMuted: Color(0xFF515154),
    inkFaint: Color(0xFF77777B),
    line: Color.fromRGBO(0, 0, 0, 0.045),
    copper: Color(0xFF7C5E2C),
    copperSoft: Color(0x147C5E2C),
    mineral: Color(0xFF7C5E2C),
    mineralSoft: Color(0x107C5E2C),
    positive: Color(0xFF3B7655),
    negative: Color(0xFFB6473E),
  );

  static const dark = SakeenahV4Palette(
    isDark: true,
    isGlass: false,
    canvas: Color(0xFF0C0D10),
    surface: Color(0xFF16181D),
    surfaceRaised: Color(0xFF16181D),
    ink: Color(0xFFF5F5F7),
    inkMuted: Color(0xB8EBF0FC),
    inkFaint: Color(0x8FEBF0FC),
    line: Color.fromRGBO(255, 255, 255, 0.06),
    copper: Color(0xFFE8CFA0),
    copperSoft: Color(0x1FE8CFA0),
    mineral: Color(0xFFE8CFA0),
    mineralSoft: Color(0x19E8CFA0),
    positive: Color(0xFF91C6A3),
    negative: Color(0xFFFF9B91),
  );

  static const glass = SakeenahV4Palette(
    isDark: false,
    isGlass: true,
    canvas: Color(0xFFEAF1F5),
    surface: Color(0xC9FFFFFF),
    surfaceRaised: Color(0xDFFFFFFF),
    ink: Color(0xFF1D252A),
    inkMuted: Color(0xFF52636B),
    inkFaint: Color(0xFF7E9098),
    line: Color(0xAFFFFFFF),
    copper: Color(0xFF7C5E2C),
    copperSoft: Color(0x267C5E2C),
    mineral: Color(0xFF527985),
    mineralSoft: Color(0x24527985),
    positive: Color(0xFF3B7655),
    negative: Color(0xFFB6473E),
  );

  factory SakeenahV4Palette.fromBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  factory SakeenahV4Palette.fromChrono({
    required SakeenahThemeMode mode,
    DateTime? now,
  }) {
    return switch (mode) {
      SakeenahThemeMode.obsidianNight => dark,
      SakeenahThemeMode.glass || SakeenahThemeMode.system => glass,
      SakeenahThemeMode.clayLight => light,
    };
  }
}

/// Provides the pearl, sky, sand and mint background only in Glass mode.
/// Light and Dark receive their exact solid canvas color.
class SakeenahV4Backdrop extends StatelessWidget {
  final SakeenahV4Palette palette;
  final Widget child;

  const SakeenahV4Backdrop({
    super.key,
    required this.palette,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.isGlass ? null : palette.canvas,
        gradient: palette.isGlass
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE8F1F7),
                  Color(0xFFF3EDE2),
                  Color(0xFFE8F1E9),
                ],
                stops: [0, 0.52, 1],
              )
            : null,
      ),
      child: Material(
        color: palette.isGlass ? Colors.transparent : palette.canvas,
        child: child,
      ),
    );
  }
}

/// Applies real backdrop blur only to Glass surfaces. Flat Light and Dark
/// return the original child without creating an ImageFilter or Clip layer.
class SakeenahGlassBlur extends StatelessWidget {
  final bool enabled;
  final BorderRadius borderRadius;
  final Widget child;

  const SakeenahGlassBlur({
    super.key,
    required this.enabled,
    required this.borderRadius,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: child,
      ),
    );
  }
}

abstract final class SakeenahV4Type {
  static const String arabic = 'IBMPlexSansArabic';
  // The current repository ships Amiri. Switch this family only after the
  // licensed KFGQPC Hafs V30 font asset is added to the Flutter bundle.
  static const String quran = 'KFGQPC Hafs V3';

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
