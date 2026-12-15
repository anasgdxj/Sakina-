package com.example.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import com.example.R

// The island uses Noor Al-Abad's original dark glass-and-gold palette,
// independently of Sakeenah's selectable application palettes.
val NightBackground = Color(0xFF0B0C0E)
val NightTextPrimary = Color(0xFFF5F6F8)
val NightTextSecondary = Color(0xFF8E929B)
val NightGoldPrimary = Color(0xFFD9A05B)
val NightGoldSoft = Color(0xFFE7BC84)

val CairoFontFamily = FontFamily(
    Font(R.font.cairo, FontWeight.Normal),
    Font(R.font.cairo, FontWeight.Medium),
    Font(R.font.cairo, FontWeight.SemiBold),
    Font(R.font.cairo, FontWeight.Bold)
)

fun TextStyle.tabularNumerals(): TextStyle =
    copy(fontFeatureSettings = "tnum")

@Composable
fun NoorOverlayTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = NightGoldPrimary,
            onPrimary = NightBackground,
            secondary = NightGoldSoft,
            onSecondary = NightBackground,
            background = NightBackground,
            onBackground = NightTextPrimary,
            surface = NightBackground,
            onSurface = NightTextPrimary,
            surfaceVariant = Color(0xFF14161A),
            onSurfaceVariant = NightTextSecondary
        ),
        typography = SakeenahTypography,
        content = content
    )
}
