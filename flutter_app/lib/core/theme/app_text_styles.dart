import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static TextTheme textTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = isDark ? AppColors.darkMutedText : AppColors.lightMutedText;
    final base = GoogleFonts.tajawalTextTheme(
      ThemeData(brightness: brightness).textTheme,
    ).apply(
      bodyColor: textColor,
      displayColor: textColor,
    );

    return base.copyWith(
      displayLarge: GoogleFonts.tajawal(fontSize: 32, height: 1.25, fontWeight: FontWeight.w800, color: textColor),
      displayMedium: GoogleFonts.tajawal(fontSize: 28, height: 1.3, fontWeight: FontWeight.w800, color: textColor),
      headlineMedium: GoogleFonts.tajawal(fontSize: 24, height: 1.35, fontWeight: FontWeight.w700, color: textColor),
      titleLarge: GoogleFonts.tajawal(fontSize: 20, height: 1.4, fontWeight: FontWeight.w700, color: textColor),
      titleMedium: GoogleFonts.tajawal(fontSize: 16, height: 1.45, fontWeight: FontWeight.w700, color: textColor),
      bodyLarge: GoogleFonts.tajawal(fontSize: 16, height: 1.7, fontWeight: FontWeight.w500, color: textColor),
      bodyMedium: GoogleFonts.tajawal(fontSize: 14, height: 1.65, fontWeight: FontWeight.w500, color: textColor),
      bodySmall: GoogleFonts.tajawal(fontSize: 12, height: 1.6, color: mutedColor),
      labelLarge: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w700, color: textColor),
    );
  }

  static TextStyle heading({
    double fontSize = 24,
    Color color = AppColors.navy,
    FontWeight weight = FontWeight.w700,
  }) {
    return GoogleFonts.tajawal(
      fontSize: fontSize,
      height: 1.35,
      fontWeight: weight,
      color: color,
    );
  }

  static TextStyle body({
    double fontSize = 14,
    Color color = AppColors.navy,
    double height = 1.65,
  }) {
    return GoogleFonts.tajawal(
      fontSize: fontSize,
      height: height,
      color: color,
    );
  }
}
