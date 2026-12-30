import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const Color _lightCanvas = Color(0xFFFBFBFD);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightInk = Color(0xFF1D1D1F);
  static const Color _lightMuted = Color(0xFF515154);
  static const Color _lightLine = Color(0x14000000);
  static const Color _lightAccent = Color(0xFF7C5E2C);

  static const Color _darkCanvas = Color(0xFF080B14);
  static const Color _darkSurface = Color(0xFF12141A);
  static const Color _darkInk = Color(0xFFF5F5F7);
  static const Color _darkMuted = Color(0xB8EBF0FC);
  static const Color _darkLine = Color(0x17FFFFFF);
  static const Color _darkAccent = Color(0xFFE8CFA0);

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final canvas = isDark ? _darkCanvas : _lightCanvas;
    final surface = isDark ? _darkSurface : _lightSurface;
    final ink = isDark ? _darkInk : _lightInk;
    final muted = isDark ? _darkMuted : _lightMuted;
    final line = isDark ? _darkLine : _lightLine;
    final accent = isDark ? _darkAccent : _lightAccent;
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    ).copyWith(
      primary: accent,
      onPrimary: isDark ? _darkCanvas : Colors.white,
      secondary: accent,
      onSecondary: isDark ? _darkCanvas : Colors.white,
      surface: surface,
      onSurface: ink,
      outline: line,
      outlineVariant: line,
      surfaceTint: Colors.transparent,
    );

    final baseTextTheme = ThemeData(
      brightness: brightness,
      fontFamily: 'IBMPlexSansArabic',
    ).textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'IBMPlexSansArabic',
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: surface,
      dividerColor: line,
      splashFactory: InkSparkle.splashFactory,
      textTheme: baseTextTheme.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          color: ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: line, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: line),
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          color: ink,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          color: muted,
          fontSize: 14,
          height: 1.65,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: isDark ? _darkCanvas : Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted),
        labelStyle: TextStyle(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent, width: 1.4),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: line,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accent : muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent.withValues(alpha: 0.26)
              : line,
        ),
      ),
    );
  }
}
