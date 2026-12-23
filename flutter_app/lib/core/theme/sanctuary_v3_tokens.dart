import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Design System v3 tokens for Sakeenah (هوية «ضوء المحراب» المطوّرة).
///
/// Palette direction:
/// - Warm ivory canvas, soft parchment containers, calm terracotta/clay accents,
///   deep sanctuary emerald, and muted antique gold.
/// - Higher WCAG contrast across both light and dark modes (including selected
///   chips and checkmarks) and softer rounded corners.
/// - Designed to pair with the fixed classic [SanctuaryBottomNavBar] to avoid
///   floating-dock overlap across all screens.
@immutable
class SanctuaryV3Palette {
  const SanctuaryV3Palette({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.hairline,
    required this.ink,
    required this.mutedInk,
    required this.emerald,
    required this.onEmerald,
    required this.emeraldTint,
    required this.clay,
    required this.onClay,
    required this.gold,
    required this.goldTint,
    required this.navBackground,
    required this.navBorder,
    required this.danger,
  });

  final Brightness brightness;
  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color hairline;
  final Color ink;
  final Color mutedInk;
  final Color emerald;
  final Color onEmerald;
  final Color emeraldTint;
  final Color clay;
  final Color onClay;
  final Color gold;
  final Color goldTint;
  final Color navBackground;
  final Color navBorder;
  final Color danger;

  bool get isDark => brightness == Brightness.dark;

  /// Light Sanctuary palette (ضوء المحراب — النهار).
  static const SanctuaryV3Palette light = SanctuaryV3Palette(
    brightness: Brightness.light,
    canvas: Color(0xFFFAF7F2),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF2ECE2),
    hairline: Color(0xFFE5DDD0),
    ink: Color(0xFF1E2623),
    mutedInk: Color(0xFF54605B),
    emerald: Color(0xFF1C594B),
    onEmerald: Color(0xFFFFFFFF),
    emeraldTint: Color(0xFFE4EFEA),
    clay: Color(0xFF8C4E38),
    onClay: Color(0xFFFFFFFF),
    gold: Color(0xFFB5924C),
    goldTint: Color(0xFFF4ECDA),
    navBackground: Color(0xFFFCF9F4),
    navBorder: Color(0xFFE5DDD0),
    danger: Color(0xFF9F2F2F),
  );

  /// Dark Sanctuary palette (ضوء المحراب — الليل).
  static const SanctuaryV3Palette dark = SanctuaryV3Palette(
    brightness: Brightness.dark,
    canvas: Color(0xFF0F1714),
    surface: Color(0xFF16211D),
    surfaceSubtle: Color(0xFF1D2B26),
    hairline: Color(0xFF2B3D36),
    ink: Color(0xFFF2EDE4),
    mutedInk: Color(0xFFB2BEB8),
    emerald: Color(0xFF266B5B),
    onEmerald: Color(0xFFFFFFFF),
    emeraldTint: Color(0xFF1F3B34),
    clay: Color(0xFFC27A61),
    onClay: Color(0xFF16100E),
    gold: Color(0xFFD6B56E),
    goldTint: Color(0xFF2F281A),
    navBackground: Color(0xFF131D19),
    navBorder: Color(0xFF2B3D36),
    danger: Color(0xFFE07A7A),
  );

  static SanctuaryV3Palette ofBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// Accessible chip theme ensuring selected labels and checkmarks always meet
  /// WCAG AA contrast against the selected fill in both light and dark modes.
  ChipThemeData chipTheme() {
    return ChipThemeData(
      backgroundColor: surfaceSubtle,
      selectedColor: emerald,
      disabledColor: surfaceSubtle.withValues(alpha: 0.5),
      checkmarkColor: onEmerald,
      labelStyle: TextStyle(
        color: ink,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: TextStyle(
        color: onEmerald,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: hairline, width: 1),
      shape: const RoundedRectangleBorder(
        borderRadius: SanctuaryV3Radii.pillBorder,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      showCheckmark: true,
    );
  }

  /// Builds a baseline [ThemeData] aligned with Sanctuary Light v3.
  ThemeData toThemeData({String? fontFamily}) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: emerald,
      onPrimary: onEmerald,
      primaryContainer: emeraldTint,
      onPrimaryContainer: ink,
      secondary: clay,
      onSecondary: onClay,
      secondaryContainer: goldTint,
      onSecondaryContainer: ink,
      tertiary: gold,
      onTertiary: isDark ? const Color(0xFF1C160C) : const Color(0xFF1E2623),
      error: danger,
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
      surfaceContainerHighest: surfaceSubtle,
      onSurfaceVariant: mutedInk,
      outline: hairline,
      outlineVariant: hairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      fontFamily: fontFamily,
      dividerColor: hairline,
      chipTheme: chipTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: SanctuaryV3Radii.cardBorder,
          side: BorderSide(color: hairline, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: emerald,
          foregroundColor: onEmerald,
          minimumSize: const Size(0, 48),
          shape: const RoundedRectangleBorder(
            borderRadius: SanctuaryV3Radii.buttonBorder,
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(0, 48),
          side: BorderSide(color: hairline, width: 1.2),
          shape: const RoundedRectangleBorder(
            borderRadius: SanctuaryV3Radii.buttonBorder,
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? surfaceSubtle : ink,
        contentTextStyle: TextStyle(color: isDark ? ink : Colors.white),
        shape: const RoundedRectangleBorder(
          borderRadius: SanctuaryV3Radii.controlBorder,
        ),
      ),
    );
  }
}

/// Consistent 4pt spacing scale for Sanctuary Light v3.
abstract final class SanctuaryV3Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 16);
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
}

/// Soft corner-radius tokens for Sanctuary Light v3.
abstract final class SanctuaryV3Radii {
  static const double control = 14;
  static const double button = 16;
  static const double card = 22;
  static const double sheet = 28;
  static const double pill = 999;

  static const BorderRadius controlBorder = BorderRadius.all(Radius.circular(control));
  static const BorderRadius buttonBorder = BorderRadius.all(Radius.circular(button));
  static const BorderRadius cardBorder = BorderRadius.all(Radius.circular(card));
  static const BorderRadius sheetBorder = BorderRadius.vertical(top: Radius.circular(sheet));
  static const BorderRadius pillBorder = BorderRadius.all(Radius.circular(pill));
}

/// Calm, consistent motion curves for Sanctuary Light v3.
abstract final class SanctuaryV3Motion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 240);
  static const Curve ease = Curves.easeOutCubic;
}

/// Computes WCAG 2.1 contrast ratio between [foreground] and [background].
double sanctuaryContrastRatio(Color foreground, Color background) {
  final l1 = foreground.computeLuminance();
  final l2 = background.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}
