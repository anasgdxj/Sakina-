import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const String _fontFamily = 'IBMPlexSansArabic';

  static TextStyle _style({
    required double fontSize,
    required Color color,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: fontSize,
      height: height,
      fontWeight: weight,
      color: color,
      fontFamilyFallback: const ['Amiri'],
    );
  }

  static TextTheme textTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = isDark ? AppColors.darkMutedText : AppColors.lightMutedText;

    return TextTheme(
      displayLarge: _style(
        fontSize: 32,
        height: 1.25,
        weight: FontWeight.w800,
        color: textColor,
      ),
      displayMedium: _style(
        fontSize: 28,
        height: 1.3,
        weight: FontWeight.w800,
        color: textColor,
      ),
      headlineMedium: _style(
        fontSize: 24,
        height: 1.35,
        weight: FontWeight.w700,
        color: textColor,
      ),
      titleLarge: _style(
        fontSize: 20,
        height: 1.4,
        weight: FontWeight.w700,
        color: textColor,
      ),
      titleMedium: _style(
        fontSize: 16,
        height: 1.45,
        weight: FontWeight.w700,
        color: textColor,
      ),
      bodyLarge: _style(
        fontSize: 16,
        height: 1.7,
        weight: FontWeight.w500,
        color: textColor,
      ),
      bodyMedium: _style(
        fontSize: 14,
        height: 1.65,
        weight: FontWeight.w500,
        color: textColor,
      ),
      bodySmall: _style(
        fontSize: 12,
        height: 1.6,
        color: mutedColor,
      ),
      labelLarge: _style(
        fontSize: 14,
        weight: FontWeight.w700,
        color: textColor,
      ),
    );
  }

  static TextStyle heading({
    double fontSize = 24,
    Color color = AppColors.navy,
    FontWeight weight = FontWeight.w700,
  }) {
    return _style(
      fontSize: fontSize,
      height: 1.35,
      weight: weight,
      color: color,
    );
  }

  static TextStyle body({
    double fontSize = 14,
    Color color = AppColors.navy,
    double height = 1.65,
  }) {
    return _style(
      fontSize: fontSize,
      height: height,
      color: color,
    );
  }
}
