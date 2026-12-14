package com.example.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp

private val SakeenahDarkColorScheme = darkColorScheme(
    primary = GoldLuminous,
    onPrimary = EmeraldVoid,
    primaryContainer = EmeraldElevated,
    onPrimaryContainer = GoldLuminous,
    secondary = EmeraldBright,
    onSecondary = EmeraldVoid,
    secondaryContainer = EmeraldDeep,
    onSecondaryContainer = TextPrimaryDark,
    tertiary = GoldRoyal,
    onTertiary = EmeraldVoid,
    background = EmeraldVoid,
    onBackground = TextPrimaryDark,
    surface = EmeraldMidnight,
    onSurface = TextPrimaryDark,
    surfaceVariant = EmeraldSurface,
    onSurfaceVariant = TextSecondaryDark,
    outline = GlassDarkBorder,
    error = SemanticError,
    onError = Color.White
)

private val SakeenahLightColorScheme = lightColorScheme(
    primary = EmeraldDeep,
    onPrimary = Color.White,
    primaryContainer = Color(0xFFD8EFE5),
    onPrimaryContainer = EmeraldVoid,
    secondary = GoldMuted,
    onSecondary = Color.White,
    secondaryContainer = Color(0xFFF6ECD0),
    onSecondaryContainer = GoldDeep,
    tertiary = EmeraldVibrant,
    onTertiary = Color.White,
    background = AlabasterCanvas,
    onBackground = InkEmerald,
    surface = AlabasterCard,
    onSurface = InkEmerald,
    surfaceVariant = AlabasterSurface,
    onSurfaceVariant = InkMutedLight,
    outline = AlabasterBorder,
    error = SemanticError,
    onError = Color.White
)

val SakeenahShapes = Shapes(
    extraSmall = RoundedCornerShape(8.dp),
    small = RoundedCornerShape(14.dp),
    medium = RoundedCornerShape(22.dp),
    large = RoundedCornerShape(28.dp),
    extraLarge = RoundedCornerShape(34.dp)
)

@Immutable
data class SakeenahGlassColors(
    val isDark: Boolean,
    val backgroundStart: Color,
    val backgroundMid: Color,
    val backgroundEnd: Color,
    val glassSurface: Color,
    val glassElevated: Color,
    val glassBorder: Color,
    val glassGoldBorder: Color,
    val glassHighlight: Color,
    val accentGold: Color,
    val accentEmerald: Color,
    val textPrimary: Color,
    val textSecondary: Color,
    val textMuted: Color
)

val LocalSakeenahGlass = staticCompositionLocalOf {
    SakeenahGlassColors(
        isDark = true,
        backgroundStart = EmeraldVoid,
        backgroundMid = EmeraldMidnight,
        backgroundEnd = EmeraldDeep,
        glassSurface = GlassDarkTint,
        glassElevated = EmeraldElevated,
        glassBorder = GlassDarkBorder,
        glassGoldBorder = GlassGoldBorder,
        glassHighlight = GlassDarkHighlight,
        accentGold = GoldLuminous,
        accentEmerald = EmeraldBright,
        textPrimary = TextPrimaryDark,
        textSecondary = TextSecondaryDark,
        textMuted = TextMutedDark
    )
}

@Composable
fun SakeenahTheme(
    themeMode: String = "dark",
    content: @Composable () -> Unit
) {
    val darkTheme = when (themeMode) {
        "light" -> false
        "dark" -> true
        else -> isSystemInDarkTheme()
    }

    val colorScheme = if (darkTheme) SakeenahDarkColorScheme else SakeenahLightColorScheme
    val glassColors = if (darkTheme) {
        SakeenahGlassColors(
            isDark = true,
            backgroundStart = EmeraldVoid,
            backgroundMid = EmeraldMidnight,
            backgroundEnd = EmeraldDeep,
            glassSurface = GlassDarkTint,
            glassElevated = EmeraldElevated,
            glassBorder = GlassDarkBorder,
            glassGoldBorder = GlassGoldBorder,
            glassHighlight = GlassDarkHighlight,
            accentGold = GoldLuminous,
            accentEmerald = EmeraldBright,
            textPrimary = TextPrimaryDark,
            textSecondary = TextSecondaryDark,
            textMuted = TextMutedDark
        )
    } else {
        SakeenahGlassColors(
            isDark = false,
            backgroundStart = AlabasterCanvas,
            backgroundMid = Color(0xFFEFF5F1),
            backgroundEnd = Color(0xFFE7EFEA),
            glassSurface = GlassLightTint,
            glassElevated = AlabasterCard,
            glassBorder = GlassLightBorder,
            glassGoldBorder = Color(0x88D4AF37),
            glassHighlight = GlassLightHighlight,
            accentGold = GoldMuted,
            accentEmerald = EmeraldDeep,
            textPrimary = InkEmerald,
            textSecondary = InkMutedLight,
            textMuted = Color(0xFF6B8177)
        )
    }

    androidx.compose.runtime.CompositionLocalProvider(LocalSakeenahGlass provides glassColors) {
        MaterialTheme(
            colorScheme = colorScheme,
            typography = SakeenahTypography,
            shapes = SakeenahShapes,
            content = content
        )
    }
}
