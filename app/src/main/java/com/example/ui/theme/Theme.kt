package com.example.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

enum class SakeenahPalette(
    val id: String,
    val previewPrimary: Color,
    val previewSecondary: Color
) {
    SAPPHIRE_GOLD("sapphire_gold", SapphireDeep, GoldLuminous),
    TWILIGHT_AMETHYST("twilight_amethyst", AmethystDeep, RoseGoldLuminous),
    OBSIDIAN_BRONZE("obsidian_bronze", ObsidianDeep, BronzeLuminous),
    ARCTIC_SILVER("arctic_silver", ArcticDeep, AzureSky);

    companion object {
        fun fromId(id: String?): SakeenahPalette =
            entries.firstOrNull { it.id == id } ?: SAPPHIRE_GOLD
    }
}

enum class SakeenahDesignStyle(
    val id: String,
    val cornerDp: Dp,
    val borderWidthDp: Dp,
    val specularAlphaDark: Float,
    val specularAlphaLight: Float,
    val orbOpacityMultiplier: Float
) {
    LIQUID_GLASS(
        id = "liquid_glass",
        cornerDp = 24.dp,
        borderWidthDp = 1.dp,
        specularAlphaDark = 0.16f,
        specularAlphaLight = 0.55f,
        orbOpacityMultiplier = 1f
    ),
    MINIMAL_CALM(
        id = "minimal_calm",
        cornerDp = 16.dp,
        borderWidthDp = 0.75.dp,
        specularAlphaDark = 0.06f,
        specularAlphaLight = 0.25f,
        orbOpacityMultiplier = 0.45f
    ),
    ROYAL_ELEVATED(
        id = "royal_elevated",
        cornerDp = 30.dp,
        borderWidthDp = 1.5.dp,
        specularAlphaDark = 0.24f,
        specularAlphaLight = 0.70f,
        orbOpacityMultiplier = 1.2f
    );

    companion object {
        fun fromId(id: String?): SakeenahDesignStyle =
            entries.firstOrNull { it.id == id } ?: LIQUID_GLASS
    }
}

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
    val isQuietNight: Boolean = false,
    val palette: SakeenahPalette = SakeenahPalette.SAPPHIRE_GOLD,
    val designStyle: SakeenahDesignStyle = SakeenahDesignStyle.LIQUID_GLASS,
    val backgroundStart: Color,
    val backgroundMid: Color,
    val backgroundEnd: Color,
    val glassSurface: Color,
    val glassElevated: Color,
    val glassBorder: Color,
    val glassGoldBorder: Color,
    val glassHighlight: Color,
    val accentGold: Color,
    val accentCelestial: Color,
    val textPrimary: Color,
    val textSecondary: Color,
    val textMuted: Color,
    val cardCornerDp: Dp = 24.dp,
    val cardBorderWidthDp: Dp = 1.dp,
    val specularAlpha: Float = 0.16f,
    val orbOpacityMultiplier: Float = 1f
)

val LocalSakeenahGlass = staticCompositionLocalOf {
    SakeenahGlassColors(
        isDark = true,
        isQuietNight = false,
        backgroundStart = SapphireVoid,
        backgroundMid = SapphireMidnight,
        backgroundEnd = SapphireDeep,
        glassSurface = GlassDarkTint,
        glassElevated = SapphireElevated,
        glassBorder = GlassDarkBorder,
        glassGoldBorder = GlassGoldBorder,
        glassHighlight = GlassDarkHighlight,
        accentGold = GoldLuminous,
        accentCelestial = CelestialSky,
        textPrimary = TextPrimaryDark,
        textSecondary = TextSecondaryDark,
        textMuted = TextMutedDark
    )
}

@Composable
fun SakeenahTheme(
    themeMode: String = "dark",
    palette: SakeenahPalette = SakeenahPalette.SAPPHIRE_GOLD,
    designStyle: SakeenahDesignStyle = SakeenahDesignStyle.LIQUID_GLASS,
    content: @Composable () -> Unit
) {
    val isQuietNight = themeMode == "quiet_night"
    val darkTheme = when (themeMode) {
        "light" -> false
        "dark", "quiet_night" -> true
        else -> isSystemInDarkTheme()
    }

    val accentDarkPrimary: Color
    val accentDarkSecondary: Color
    val accentLightPrimary: Color
    val accentLightSecondary: Color
    val bgDarkStart: Color
    val bgDarkMid: Color
    val bgDarkEnd: Color
    val surfaceDark: Color
    val elevatedDark: Color
    val bgLightStart: Color
    val bgLightMid: Color
    val bgLightEnd: Color
    val surfaceLight: Color

    when (palette) {
        SakeenahPalette.SAPPHIRE_GOLD -> {
            accentDarkPrimary = GoldLuminous
            accentDarkSecondary = CelestialSky
            accentLightPrimary = SapphireDeep
            accentLightSecondary = GoldMuted
            bgDarkStart = if (isQuietNight) QuietNightVoid else SapphireVoid
            bgDarkMid = if (isQuietNight) QuietNightDeep else SapphireMidnight
            bgDarkEnd = if (isQuietNight) QuietNightSurface else SapphireDeep
            surfaceDark = if (isQuietNight) QuietNightDeep else SapphireDeep
            elevatedDark = if (isQuietNight) QuietNightElevated else SapphireElevated
            bgLightStart = PearlCanvas
            bgLightMid = Color(0xFFEEF1F9)
            bgLightEnd = Color(0xFFE4E9F5)
            surfaceLight = PearlSurface
        }
        SakeenahPalette.TWILIGHT_AMETHYST -> {
            accentDarkPrimary = RoseGoldLuminous
            accentDarkSecondary = LavenderAccent
            accentLightPrimary = AmethystDeep
            accentLightSecondary = RoseGoldMuted
            bgDarkStart = if (isQuietNight) Color(0xFF040308) else AmethystVoid
            bgDarkMid = if (isQuietNight) Color(0xFF0B0816) else AmethystMidnight
            bgDarkEnd = if (isQuietNight) Color(0xFF120D22) else AmethystDeep
            surfaceDark = if (isQuietNight) Color(0xFF100C1E) else AmethystDeep
            elevatedDark = if (isQuietNight) Color(0xFF19132E) else AmethystSurface
            bgLightStart = AmethystLightCanvas
            bgLightMid = Color(0xFFF0ECF9)
            bgLightEnd = AmethystLightSurface
            surfaceLight = AmethystLightSurface
        }
        SakeenahPalette.OBSIDIAN_BRONZE -> {
            accentDarkPrimary = BronzeLuminous
            accentDarkSecondary = SandAccent
            accentLightPrimary = ObsidianDeep
            accentLightSecondary = BronzeMuted
            bgDarkStart = if (isQuietNight) Color(0xFF050404) else ObsidianVoid
            bgDarkMid = if (isQuietNight) Color(0xFF0D0B09) else ObsidianMidnight
            bgDarkEnd = if (isQuietNight) Color(0xFF14110E) else ObsidianDeep
            surfaceDark = if (isQuietNight) Color(0xFF120F0C) else ObsidianDeep
            elevatedDark = if (isQuietNight) Color(0xFF1C1612) else ObsidianSurface
            bgLightStart = WarmStoneCanvas
            bgLightMid = Color(0xFFF4EFE8)
            bgLightEnd = WarmStoneSurface
            surfaceLight = WarmStoneSurface
        }
        SakeenahPalette.ARCTIC_SILVER -> {
            accentDarkPrimary = AzureSky
            accentDarkSecondary = CelestialIndigo
            accentLightPrimary = ArcticDeep
            accentLightSecondary = SilverMuted
            bgDarkStart = if (isQuietNight) Color(0xFF03070D) else ArcticVoid
            bgDarkMid = if (isQuietNight) Color(0xFF07101C) else ArcticMidnight
            bgDarkEnd = if (isQuietNight) Color(0xFF0C182A) else ArcticDeep
            surfaceDark = if (isQuietNight) Color(0xFF0A1424) else ArcticDeep
            elevatedDark = if (isQuietNight) Color(0xFF112036) else ArcticSurface
            bgLightStart = ArcticLightCanvas
            bgLightMid = Color(0xFFEAF2FB)
            bgLightEnd = ArcticLightSurface
            surfaceLight = ArcticLightSurface
        }
    }

    val effectiveAccentGold = if (isQuietNight) {
        accentDarkPrimary.copy(alpha = 0.86f)
    } else if (darkTheme) {
        accentDarkPrimary
    } else {
        accentLightSecondary
    }

    val colorScheme = if (darkTheme) {
        darkColorScheme(
            primary = effectiveAccentGold,
            onPrimary = bgDarkStart,
            primaryContainer = elevatedDark,
            onPrimaryContainer = effectiveAccentGold,
            secondary = accentDarkSecondary,
            onSecondary = bgDarkStart,
            secondaryContainer = surfaceDark,
            onSecondaryContainer = if (isQuietNight) QuietNightTextPrimary else TextPrimaryDark,
            tertiary = CelestialIndigo,
            onTertiary = bgDarkStart,
            background = bgDarkStart,
            onBackground = if (isQuietNight) QuietNightTextPrimary else TextPrimaryDark,
            surface = bgDarkMid,
            onSurface = if (isQuietNight) QuietNightTextPrimary else TextPrimaryDark,
            surfaceVariant = elevatedDark,
            onSurfaceVariant = if (isQuietNight) QuietNightTextSecondary else TextSecondaryDark,
            outline = GlassDarkBorder,
            error = SemanticError,
            onError = Color.White
        )
    } else {
        lightColorScheme(
            primary = accentLightPrimary,
            onPrimary = Color.White,
            primaryContainer = surfaceLight,
            onPrimaryContainer = accentLightPrimary,
            secondary = accentLightSecondary,
            onSecondary = Color.White,
            secondaryContainer = Color(0xFFF6ECD0),
            onSecondaryContainer = GoldDeep,
            tertiary = CelestialIndigo,
            onTertiary = Color.White,
            background = bgLightStart,
            onBackground = InkSapphire,
            surface = PearlCard,
            onSurface = InkSapphire,
            surfaceVariant = surfaceLight,
            onSurfaceVariant = InkMutedLight,
            outline = PearlBorder,
            error = SemanticError,
            onError = Color.White
        )
    }

    val dynamicShapes = Shapes(
        extraSmall = RoundedCornerShape((designStyle.cornerDp * 0.33f).coerceAtLeast(6.dp)),
        small = RoundedCornerShape((designStyle.cornerDp * 0.58f).coerceAtLeast(10.dp)),
        medium = RoundedCornerShape(designStyle.cornerDp),
        large = RoundedCornerShape((designStyle.cornerDp + 4.dp)),
        extraLarge = RoundedCornerShape((designStyle.cornerDp + 10.dp))
    )

    val glassColors = if (darkTheme) {
        SakeenahGlassColors(
            isDark = true,
            isQuietNight = isQuietNight,
            palette = palette,
            designStyle = designStyle,
            backgroundStart = bgDarkStart,
            backgroundMid = bgDarkMid,
            backgroundEnd = bgDarkEnd,
            glassSurface = surfaceDark,
            glassElevated = elevatedDark,
            glassBorder = if (isQuietNight) Color(0x1CFFFFFF) else GlassDarkBorder,
            glassGoldBorder = effectiveAccentGold.copy(alpha = if (isQuietNight) 0.34f else 0.45f),
            glassHighlight = GlassDarkHighlight,
            accentGold = effectiveAccentGold,
            accentCelestial = if (isQuietNight) accentDarkSecondary.copy(alpha = 0.85f) else accentDarkSecondary,
            textPrimary = if (isQuietNight) QuietNightTextPrimary else TextPrimaryDark,
            textSecondary = if (isQuietNight) QuietNightTextSecondary else TextSecondaryDark,
            textMuted = TextMutedDark,
            cardCornerDp = designStyle.cornerDp,
            cardBorderWidthDp = designStyle.borderWidthDp,
            specularAlpha = if (isQuietNight) designStyle.specularAlphaDark * 0.45f else designStyle.specularAlphaDark,
            orbOpacityMultiplier = if (isQuietNight) designStyle.orbOpacityMultiplier * 0.42f else designStyle.orbOpacityMultiplier
        )
    } else {
        SakeenahGlassColors(
            isDark = false,
            isQuietNight = false,
            palette = palette,
            designStyle = designStyle,
            backgroundStart = bgLightStart,
            backgroundMid = bgLightMid,
            backgroundEnd = bgLightEnd,
            glassSurface = GlassLightTint,
            glassElevated = PearlCard,
            glassBorder = GlassLightBorder,
            glassGoldBorder = accentLightSecondary.copy(alpha = 0.55f),
            glassHighlight = GlassLightHighlight,
            accentGold = accentLightSecondary,
            accentCelestial = when (palette) {
                SakeenahPalette.TWILIGHT_AMETHYST -> Color(0xFF6D28D9)
                SakeenahPalette.OBSIDIAN_BRONZE -> Color(0xFFB45309)
                SakeenahPalette.ARCTIC_SILVER -> Color(0xFF0284C7)
                SakeenahPalette.SAPPHIRE_GOLD -> Color(0xFF3B66D4)
            },
            textPrimary = InkSapphire,
            textSecondary = InkMutedLight,
            textMuted = Color(0xFF64748B),
            cardCornerDp = designStyle.cornerDp,
            cardBorderWidthDp = designStyle.borderWidthDp,
            specularAlpha = designStyle.specularAlphaLight,
            orbOpacityMultiplier = designStyle.orbOpacityMultiplier
        )
    }

    CompositionLocalProvider(LocalSakeenahGlass provides glassColors) {
        MaterialTheme(
            colorScheme = colorScheme,
            typography = SakeenahTypography,
            shapes = dynamicShapes,
            content = content
        )
    }
}
