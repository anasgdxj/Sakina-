package com.example.ui.theme

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import com.example.R
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

val CairoFontFamily = FontFamily(
    Font(R.font.cairo, FontWeight.Normal),
    Font(R.font.cairo, FontWeight.Medium),
    Font(R.font.cairo, FontWeight.SemiBold),
    Font(R.font.cairo, FontWeight.Bold)
)

// Exact sacred-night tokens from Noor Al-Abad's original overlay theme.
val NightBackground = Color(0xFF0B0C0E)
val NightSkyHorizon = Color(0xFF0B0C0E)
val NightSurface = Color(0xFF14161A)
val NightSurfaceVariant = Color(0xFF1B1E24)
val NightSurfaceContainer = Color(0xFF14161A)
val NightTextPrimary = Color(0xFFF5F6F8)
val NightTextSecondary = Color(0xFF8E929B)
val NightGoldPrimary = Color(0xFFD9A05B)
val NightGoldSoft = Color(0xFFE7BC84)
val NightEmerald = Color(0xFFC29B6B)
val NightEmeraldContainer = Color(0xFF1D1B18)
val NightGlassSurface = Color(0xFF14161A)
val NightGlassBorder = Color(0x14FFFFFF)
val NightHaloGlow = Color(0x1FD9A05B)
val NightDivider = Color(0x14FFFFFF)
val NightError = Color(0xFFE57373)

private val NoorOverlayTypography = Typography(
    displayLarge = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 38.sp,
        lineHeight = 50.sp
    ),
    displayMedium = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 30.sp,
        lineHeight = 40.sp
    ),
    displaySmall = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 26.sp,
        lineHeight = 34.sp,
        fontFeatureSettings = "tnum"
    ),
    headlineLarge = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 24.sp,
        lineHeight = 34.sp
    ),
    headlineMedium = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 20.sp,
        lineHeight = 28.sp
    ),
    headlineSmall = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.SemiBold,
        fontSize = 18.sp,
        lineHeight = 26.sp
    ),
    titleLarge = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 17.sp,
        lineHeight = 24.sp
    ),
    titleMedium = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.SemiBold,
        fontSize = 15.5.sp,
        lineHeight = 22.sp
    ),
    titleSmall = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.SemiBold,
        fontSize = 14.sp,
        lineHeight = 20.sp
    ),
    bodyLarge = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Normal,
        fontSize = 15.5.sp,
        lineHeight = 24.sp
    ),
    bodyMedium = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Normal,
        fontSize = 14.sp,
        lineHeight = 20.sp
    ),
    bodySmall = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Normal,
        fontSize = 12.5.sp,
        lineHeight = 18.sp
    ),
    labelLarge = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.SemiBold,
        fontSize = 13.5.sp,
        lineHeight = 18.sp
    ),
    labelMedium = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Medium,
        fontSize = 12.sp,
        lineHeight = 16.sp
    ),
    labelSmall = TextStyle(
        fontFamily = IbmPlexArabicFontFamily,
        fontWeight = FontWeight.Medium,
        fontSize = 11.sp,
        lineHeight = 14.sp
    )
)

private val NoorOverlayShapes = Shapes(
    small = RoundedCornerShape(12.dp),
    medium = RoundedCornerShape(16.dp),
    large = RoundedCornerShape(16.dp),
    extraLarge = RoundedCornerShape(22.dp)
)

fun TextStyle.tabularNumerals(): TextStyle =
    copy(fontFeatureSettings = "tnum")

@Composable
fun NoorOverlayTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = NightGoldPrimary,
            onPrimary = Color(0xFF14110B),
            primaryContainer = Color(0xFF282117),
            onPrimaryContainer = NightGoldSoft,
            secondary = NightEmerald,
            onSecondary = NightBackground,
            secondaryContainer = NightEmeraldContainer,
            onSecondaryContainer = NightGoldSoft,
            tertiary = NightGoldSoft,
            onTertiary = NightBackground,
            background = NightBackground,
            onBackground = NightTextPrimary,
            surface = NightSurface,
            onSurface = NightTextPrimary,
            surfaceVariant = NightSurfaceVariant,
            onSurfaceVariant = NightTextSecondary,
            surfaceContainer = NightSurfaceContainer,
            outline = NightGlassBorder,
            outlineVariant = NightDivider,
            error = NightError,
            onError = NightBackground
        ),
        typography = NoorOverlayTypography,
        shapes = NoorOverlayShapes,
        content = content
    )
}
