package com.example.ui.components

import android.os.Build
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.example.ui.theme.DawnViolet
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.SunsetAmber
import java.util.Calendar

enum class CelestialPhase {
    DAWN, DAY, SUNSET, NIGHT;

    companion object {
        fun fromHour(hour: Int = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)): CelestialPhase = when (hour) {
            in 4..6 -> DAWN
            in 7..16 -> DAY
            in 17..19 -> SUNSET
            else -> NIGHT
        }
    }
}

@Composable
fun LiquidGlassBackground(
    modifier: Modifier = Modifier,
    phase: CelestialPhase = CelestialPhase.fromHour(),
    content: @Composable BoxScope.() -> Unit
) {
    val glass = LocalSakeenahGlass.current
    val orbModifier = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        Modifier.blur(76.dp)
    } else {
        Modifier
    }

    val primaryOrb = when {
        glass.isQuietNight -> glass.accentCelestial
        phase == CelestialPhase.DAWN -> DawnViolet
        phase == CelestialPhase.DAY -> glass.accentCelestial
        phase == CelestialPhase.SUNSET -> SunsetAmber
        else -> glass.accentCelestial
    }
    val secondaryOrb = glass.accentGold
    val orbMult = glass.orbOpacityMultiplier

    Box(
        modifier = modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    colors = listOf(
                        glass.backgroundStart,
                        glass.backgroundMid,
                        glass.backgroundEnd
                    )
                )
            )
    ) {
        // Time-aware celestial primary orb (top-start)
        Box(
            modifier = Modifier
                .size(300.dp)
                .offset(x = (-70).dp, y = (-50).dp)
                .then(orbModifier)
                .background(
                    Brush.radialGradient(
                        colors = listOf(
                            primaryOrb.copy(alpha = ((if (glass.isDark) 0.26f else 0.16f) * orbMult).coerceIn(0f, 0.5f)),
                            Color.Transparent
                        )
                    ),
                    shape = CircleShape
                )
        )

        // Warm champagne gold / twilight secondary orb (top-end)
        Box(
            modifier = Modifier
                .size(250.dp)
                .align(Alignment.TopEnd)
                .offset(x = 75.dp, y = 85.dp)
                .then(orbModifier)
                .background(
                    Brush.radialGradient(
                        colors = listOf(
                            secondaryOrb.copy(alpha = ((if (glass.isDark) 0.20f else 0.14f) * orbMult).coerceIn(0f, 0.5f)),
                            Color.Transparent
                        )
                    ),
                    shape = CircleShape
                )
        )

        // Lower celestial aura
        Box(
            modifier = Modifier
                .size(320.dp)
                .align(Alignment.BottomCenter)
                .offset(y = 120.dp)
                .then(orbModifier)
                .background(
                    Brush.radialGradient(
                        colors = listOf(
                            glass.accentCelestial.copy(alpha = ((if (glass.isDark) 0.14f else 0.09f) * orbMult).coerceIn(0f, 0.4f)),
                            Color.Transparent
                        )
                    ),
                    shape = CircleShape
                )
        )

        content()
    }
}

@Composable
fun LiquidGlassCard(
    modifier: Modifier = Modifier,
    shape: Shape? = null,
    isGoldAccented: Boolean = false,
    onClick: (() -> Unit)? = null,
    contentPadding: Dp = 18.dp,
    content: @Composable ColumnScope.() -> Unit
) {
    val glass = LocalSakeenahGlass.current
    val resolvedShape = shape ?: RoundedCornerShape(glass.cardCornerDp)

    val fillAlphaStart = when {
        glass.isQuietNight -> 0.86f
        glass.isDark -> 0.74f
        else -> 0.90f
    }
    val fillAlphaEnd = when {
        glass.isQuietNight -> 0.74f
        glass.isDark -> 0.58f
        else -> 0.78f
    }

    val fillBrush = Brush.linearGradient(
        colors = listOf(
            glass.glassSurface.copy(alpha = fillAlphaStart),
            glass.glassElevated.copy(alpha = fillAlphaEnd)
        ),
        start = Offset.Zero,
        end = Offset(600f, 600f)
    )
    val specularBrush = Brush.linearGradient(
        colors = listOf(
            glass.glassHighlight.copy(alpha = glass.specularAlpha),
            Color.Transparent
        ),
        start = Offset.Zero,
        end = Offset(300f, 260f)
    )
    val borderBrush = Brush.linearGradient(
        colors = if (isGoldAccented) {
            listOf(
                glass.accentGold.copy(alpha = if (glass.isQuietNight) 0.52f else 0.78f),
                glass.glassBorder,
                glass.accentGold.copy(alpha = if (glass.isQuietNight) 0.25f else 0.38f)
            )
        } else {
            listOf(
                glass.glassHighlight.copy(alpha = if (glass.isDark) (if (glass.isQuietNight) 0.14f else 0.36f) else 0.86f),
                glass.glassBorder
            )
        }
    )

    val interactiveModifier = if (onClick != null) {
        Modifier
            .minimumInteractiveComponentSize()
            .clickable(onClick = onClick)
    } else {
        Modifier
    }

    Box(
        modifier = modifier
            .clip(resolvedShape)
            .background(fillBrush)
            .background(specularBrush)
            .border(BorderStroke(glass.cardBorderWidthDp, borderBrush), resolvedShape)
            .then(interactiveModifier)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(contentPadding),
            content = content
        )
    }
}

@Composable
fun LiquidGlassPill(
    text: String,
    icon: ImageVector? = null,
    selected: Boolean = false,
    onClick: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val glass = LocalSakeenahGlass.current
    val bgColor = when {
        selected -> glass.accentGold.copy(alpha = if (glass.isDark) 0.22f else 0.18f)
        else -> glass.glassSurface.copy(alpha = if (glass.isDark) 0.58f else 0.74f)
    }
    val borderColor = if (selected) glass.accentGold else glass.glassBorder
    val contentColor = if (selected) glass.accentGold else glass.textSecondary

    Surface(
        modifier = modifier
            .clip(RoundedCornerShape(50))
            .then(
                if (onClick != null) {
                    Modifier
                        .minimumInteractiveComponentSize()
                        .clickable(onClick = onClick)
                } else Modifier
            ),
        shape = RoundedCornerShape(50),
        color = bgColor,
        border = BorderStroke(glass.cardBorderWidthDp, borderColor)
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 14.dp, vertical = 9.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            if (icon != null) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = contentColor,
                    modifier = Modifier.size(16.dp)
                )
                Spacer(Modifier.width(6.dp))
            }
            Text(
                text = text,
                style = MaterialTheme.typography.labelLarge,
                color = contentColor,
                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
            )
        }
    }
}

@Composable
fun BentoSectionHeader(
    title: String,
    subtitle: String? = null,
    trailing: (@Composable () -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val glass = LocalSakeenahGlass.current
    Row(
        modifier = modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = title,
                style = MaterialTheme.typography.titleLarge,
                color = glass.textPrimary,
                fontWeight = FontWeight.Bold
            )
            if (!subtitle.isNullOrBlank()) {
                Text(
                    text = subtitle,
                    style = MaterialTheme.typography.bodyMedium,
                    color = glass.textSecondary
                )
            }
        }
        if (trailing != null) {
            trailing()
        }
    }
}

@Composable
fun StatusBadge(
    label: String,
    accentColor: Color,
    modifier: Modifier = Modifier
) {
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(50),
        color = accentColor.copy(alpha = 0.16f),
        border = BorderStroke(1.dp, accentColor.copy(alpha = 0.45f))
    ) {
        Text(
            text = label,
            style = MaterialTheme.typography.labelMedium,
            color = accentColor,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
        )
    }
}
