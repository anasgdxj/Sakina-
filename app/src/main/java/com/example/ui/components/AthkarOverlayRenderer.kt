package com.example.ui.components

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.NightsStay
import androidx.compose.material.icons.rounded.TouchApp
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.domain.model.AthkarOverlayStyle
import com.example.domain.model.OverlayAnimationType
import com.example.domain.model.OverlayCurveType
import com.example.ui.theme.AmiriFontFamily
import com.example.ui.theme.CairoFontFamily
import com.example.ui.theme.NightBackground
import com.example.ui.theme.NightGoldPrimary
import com.example.ui.theme.NightGoldSoft
import com.example.ui.theme.NightTextPrimary
import com.example.ui.theme.NightTextSecondary
import com.example.ui.theme.tabularNumerals
import kotlinx.coroutines.delay
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

@Composable
fun AthkarOverlayRenderer(
    style: AthkarOverlayStyle,
    dhikrText: String,
    dhikrSource: String,
    opacity: Float,
    fontSizeSp: Float,
    expanded: Boolean,
    tasbihCount: Int,
    autoDismissProgress: Float,
    hapticEnabled: Boolean,
    isPreviewMode: Boolean = false,
    onToggleExpand: () -> Unit,
    onIncrementTasbih: () -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier
) {
    val haptic = LocalHapticFeedback.current
    var dragOffsetX by remember(style.id) { mutableFloatStateOf(0f) }
    var ghostTouched by remember(style.id) { mutableStateOf(false) }

    // Entry animation progress (0f -> 1f) replayed whenever style.id changes
    val entryProgress = remember(style.id) { Animatable(0f) }
    LaunchedEffect(style.id) {
        entryProgress.snapTo(0f)
        val spec = when (style.curve) {
            OverlayCurveType.SPRING_BOUNCY -> spring<Float>(dampingRatio = 0.55f, stiffness = 320f)
            OverlayCurveType.SPRING_GENTLE -> spring<Float>(dampingRatio = 0.78f, stiffness = 240f)
            OverlayCurveType.EASE_OUT_BACK -> tween<Float>(style.durationMs, easing = FastOutSlowInEasing)
            OverlayCurveType.EASE_IN_OUT_SINE -> tween<Float>(style.durationMs, easing = FastOutSlowInEasing)
            OverlayCurveType.LINEAR_SMOOTH -> tween<Float>(style.durationMs, easing = LinearEasing)
        }
        entryProgress.animateTo(1f, animationSpec = spec)
    }

    val infinite = rememberInfiniteTransition(label = "overlay_ambient_${style.id}")
    val pulseAlpha by infinite.animateFloat(
        initialValue = 0.35f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(1300, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "pulse_alpha"
    )
    val orbitAngle by infinite.animateFloat(
        initialValue = 0f,
        targetValue = 360f,
        animationSpec = infiniteRepeatable(
            animation = tween(2600, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "orbit_angle"
    )
    val breathScale by infinite.animateFloat(
        initialValue = 0.88f,
        targetValue = 1.12f,
        animationSpec = infiniteRepeatable(
            animation = tween(2000, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "breath_scale"
    )
    val tickerShift by infinite.animateFloat(
        initialValue = 140f,
        targetValue = -140f,
        animationSpec = infiniteRepeatable(
            animation = tween(4200, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "ticker_shift"
    )

    val effectiveAlpha = (opacity * if (ghostTouched && style.animationType == OverlayAnimationType.GHOST_TOUCH_BUBBLE) 0.22f else 1f)
        .coerceIn(0.18f, 1f)
    val animatedAlpha by animateFloatAsState(
        targetValue = effectiveAlpha * entryProgress.value.coerceIn(0f, 1f),
        animationSpec = tween(220),
        label = "effective_alpha"
    )

    val surfaceColor = NightBackground.copy(alpha = if (style.animationType == OverlayAnimationType.FROSTED_GLASS_PILL) 0.72f else 0.94f)
    val borderColor = NightGoldPrimary.copy(alpha = 0.45f)

    // Swipe Left/Right gesture modifier
    val gestureModifier = Modifier
        .offset { IntOffset(dragOffsetX.roundToInt(), 0) }
        .pointerInput(style.id, isPreviewMode) {
            detectHorizontalDragGestures(
                onDragEnd = {
                    if (kotlin.math.abs(dragOffsetX) > 95f) {
                        if (hapticEnabled) haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                        onDismiss()
                    }
                    dragOffsetX = 0f
                },
                onDragCancel = { dragOffsetX = 0f },
                onHorizontalDrag = { _, dragAmount ->
                    dragOffsetX += dragAmount
                }
            )
        }

    fun handleTap() {
        if (hapticEnabled) haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
        if (style.animationType == OverlayAnimationType.GHOST_TOUCH_BUBBLE) {
            ghostTouched = !ghostTouched
        } else if (style.animationType == OverlayAnimationType.QUICK_TASBIH_MINI_BAR && !expanded) {
            onIncrementTasbih()
        } else {
            onToggleExpand()
        }
    }

    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
        Box(
            modifier = modifier
                .then(gestureModifier)
                .alpha(animatedAlpha)
                .testTag("overlay_renderer_${style.id}")
        ) {
            AnimatedContent(
                targetState = expanded,
                transitionSpec = {
                    (fadeIn(tween(240)) + scaleIn(initialScale = 0.92f)) togetherWith
                        (fadeOut(tween(180)) + scaleOut(targetScale = 0.94f))
                },
                label = "overlay_expand_state"
            ) { isExpanded ->
                if (isExpanded) {
                    ExpandedOverlayCard(
                        style = style,
                        dhikrText = dhikrText,
                        dhikrSource = dhikrSource,
                        fontSizeSp = fontSizeSp,
                        tasbihCount = tasbihCount,
                        autoDismissProgress = autoDismissProgress,
                        surfaceColor = surfaceColor,
                        borderColor = borderColor,
                        onIncrementTasbih = {
                            if (hapticEnabled) haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                            onIncrementTasbih()
                        },
                        onCollapse = onToggleExpand,
                        onDismiss = onDismiss
                    )
                } else {
                    CompactStyleBody(
                        style = style,
                        dhikrText = dhikrText,
                        fontSizeSp = fontSizeSp,
                        tasbihCount = tasbihCount,
                        entryValue = entryProgress.value,
                        pulseAlpha = pulseAlpha,
                        orbitAngle = orbitAngle,
                        breathScale = breathScale,
                        tickerShift = tickerShift,
                        autoDismissProgress = autoDismissProgress,
                        surfaceColor = surfaceColor,
                        borderColor = borderColor,
                        onTap = ::handleTap
                    )
                }
            }
        }
    }
}

@Composable
private fun CompactStyleBody(
    style: AthkarOverlayStyle,
    dhikrText: String,
    fontSizeSp: Float,
    tasbihCount: Int,
    entryValue: Float,
    pulseAlpha: Float,
    orbitAngle: Float,
    breathScale: Float,
    tickerShift: Float,
    autoDismissProgress: Float,
    surfaceColor: Color,
    borderColor: Color,
    onTap: () -> Unit
) {
    val p = entryValue.coerceIn(0f, 1.15f)
    val compactFontSizeSp = (
        fontSizeSp * minOf(1f, 18f / dhikrText.length.coerceAtLeast(1))
    ).coerceAtLeast(11f)
    when (style.animationType) {
        // 1 & 7 & 30: Dynamic Island / Liquid Morph / Adaptive Smart
        OverlayAnimationType.DYNAMIC_ISLAND_EXPAND,
        OverlayAnimationType.LIQUID_MORPH,
        OverlayAnimationType.ADAPTIVE_SMART_MODE -> {
            val targetWidth by animateDpAsState(
                targetValue = if (p > 0.35f) 270.dp else 44.dp,
                animationSpec = spring(dampingRatio = 0.58f, stiffness = 320f),
                label = "island_w"
            )
            val cornerRadius = if (style.animationType == OverlayAnimationType.LIQUID_MORPH) {
                (28 - (p * 6)).coerceIn(18f, 28f).dp
            } else {
                26.dp
            }
            Surface(
                shape = RoundedCornerShape(cornerRadius),
                color = surfaceColor,
                border = BorderStroke(1.dp, borderColor),
                shadowElevation = 0.dp,
                modifier = Modifier
                    .widthIn(min = 44.dp, max = targetWidth)
                    .clickable(onClick = onTap)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 14.dp, vertical = 9.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.NightsStay,
                        contentDescription = null,
                        tint = NightGoldPrimary,
                        modifier = Modifier.size(16.dp)
                    )
                    Text(
                        text = dhikrText,
                        fontFamily = AmiriFontFamily,
                        fontSize = compactFontSizeSp.sp,
                        color = NightTextPrimary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }

        // 2 & 4 & 26 & 27 & 28: Frosted / Top Notch / Bottom / Ambient Capsules
        OverlayAnimationType.FROSTED_GLASS_PILL,
        OverlayAnimationType.TOP_NOTCH_DROP,
        OverlayAnimationType.SMART_BOTTOM_PILL,
        OverlayAnimationType.MICRO_BOTTOM_BAR,
        OverlayAnimationType.AMBIENT_CARD -> {
            val slideY = when (style.animationType) {
                OverlayAnimationType.TOP_NOTCH_DROP -> (-28f * (1f - p))
                OverlayAnimationType.MICRO_BOTTOM_BAR -> (28f * (1f - p))
                else -> 0f
            }
            val scale = if (style.animationType == OverlayAnimationType.AMBIENT_CARD) 0.92f + 0.08f * p else 1f
            Surface(
                shape = if (style.animationType == OverlayAnimationType.AMBIENT_CARD) RoundedCornerShape(16.dp) else CircleShape,
                color = surfaceColor,
                border = BorderStroke(1.dp, borderColor),
                shadowElevation = 0.dp,
                modifier = Modifier
                    .widthIn(max = 285.dp)
                    .graphicsLayer {
                        translationY = slideY
                        scaleX = scale
                        scaleY = scale
                    }
                    .clickable(onClick = onTap)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 14.dp, vertical = if (style.animationType == OverlayAnimationType.MICRO_BOTTOM_BAR) 6.dp else 9.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(Icons.Rounded.AutoAwesome, null, tint = NightGoldPrimary, modifier = Modifier.size(15.dp))
                    Text(
                        text = dhikrText,
                        fontFamily = AmiriFontFamily,
                        fontSize = fontSizeSp.sp,
                        color = NightTextPrimary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }

        // 3: Soft Glow Pulse
        OverlayAnimationType.SOFT_GLOW_PULSE -> {
            Box(contentAlignment = Alignment.Center) {
                Canvas(modifier = Modifier.size(width = 270.dp, height = 52.dp)) {
                    drawRoundRect(
                        brush = Brush.radialGradient(
                            listOf(NightGoldPrimary.copy(alpha = 0.35f * pulseAlpha), Color.Transparent)
                        ),
                        cornerRadius = CornerRadius(30.dp.toPx(), 30.dp.toPx())
                    )
                }
                Surface(
                    shape = CircleShape,
                    color = surfaceColor,
                    border = BorderStroke(1.2.dp, NightGoldPrimary.copy(alpha = 0.35f + 0.45f * pulseAlpha)),
                    modifier = Modifier
                        .widthIn(max = 260.dp)
                        .clickable(onClick = onTap)
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 16.dp, vertical = 9.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Icon(Icons.Rounded.NightsStay, null, tint = NightGoldPrimary, modifier = Modifier.size(16.dp))
                        Text(
                            text = dhikrText,
                            fontFamily = AmiriFontFamily,
                            fontSize = fontSizeSp.sp,
                            color = NightTextPrimary,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }
        }

        // 5: Split Island
        OverlayAnimationType.SPLIT_ISLAND -> {
            val gap = (10f * p).dp
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(gap),
                modifier = Modifier.clickable(onClick = onTap)
            ) {
                Surface(
                    shape = CircleShape,
                    color = surfaceColor,
                    border = BorderStroke(1.dp, borderColor),
                    modifier = Modifier.size(38.dp)
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(Icons.Rounded.NightsStay, null, tint = NightGoldPrimary, modifier = Modifier.size(18.dp))
                    }
                }
                Surface(
                    shape = CircleShape,
                    color = surfaceColor,
                    border = BorderStroke(1.dp, borderColor),
                    modifier = Modifier.widthIn(max = 220.dp)
                ) {
                    Text(
                        text = dhikrText,
                        fontFamily = AmiriFontFamily,
                        fontSize = fontSizeSp.sp,
                        color = NightTextPrimary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp)
                    )
                }
            }
        }

        // 6: Progress Pill
        OverlayAnimationType.PROGRESS_PILL -> {
            Box(
                modifier = Modifier
                    .widthIn(max = 270.dp)
                    .clickable(onClick = onTap),
                contentAlignment = Alignment.Center
            ) {
                Surface(
                    shape = CircleShape,
                    color = surfaceColor,
                    border = BorderStroke(1.dp, NightGoldPrimary.copy(alpha = 0.2f))
                ) {
                    Column(modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp)) {
                        Text(
                            text = dhikrText,
                            fontFamily = AmiriFontFamily,
                            fontSize = fontSizeSp.sp,
                            color = NightTextPrimary,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Canvas(modifier = Modifier.fillMaxWidth().height(2.5.dp)) {
                            drawLine(
                                color = NightTextSecondary.copy(alpha = 0.2f),
                                start = Offset.Zero,
                                end = Offset(size.width, 0f),
                                strokeWidth = size.height
                            )
                            drawLine(
                                color = NightGoldPrimary,
                                start = Offset.Zero,
                                end = Offset(size.width * autoDismissProgress.coerceIn(0f, 1f), 0f),
                                strokeWidth = size.height,
                                cap = StrokeCap.Round
                            )
                        }
                    }
                }
            }
        }

        // 8: Quick Tasbih Mini-Bar (shrinks briefly every 3 tasbihat)
        OverlayAnimationType.QUICK_TASBIH_MINI_BAR -> {
            val doneCycle = tasbihCount > 0 && tasbihCount % 3 == 0
            val cycleScale by animateFloatAsState(
                targetValue = if (doneCycle) 0.94f else 1f,
                animationSpec = spring(dampingRatio = 0.55f),
                label = "tasbih_cycle"
            )
            Surface(
                shape = CircleShape,
                color = surfaceColor,
                border = BorderStroke(1.dp, if (doneCycle) NightGoldPrimary else borderColor),
                modifier = Modifier
                    .graphicsLayer {
                        scaleX = cycleScale
                        scaleY = cycleScale
                    }
                    .clickable(onClick = onTap)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Text(
                        text = dhikrText,
                        fontFamily = AmiriFontFamily,
                        fontSize = fontSizeSp.sp,
                        color = NightTextPrimary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.widthIn(max = 175.dp)
                    )
                    Surface(
                        shape = CircleShape,
                        color = NightGoldPrimary.copy(alpha = 0.22f)
                    ) {
                        Text(
                            text = "${tasbihCount % 3}/٣",
                            style = MaterialTheme.typography.labelMedium.tabularNumerals(),
                            fontFamily = CairoFontFamily,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = NightGoldPrimary,
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp)
                        )
                    }
                }
            }
        }

        // 9..14: Side Edge Tabs (Origami 3D, Light Streak, Elastic RTL, Magnetic Tab, Side Dock)
        OverlayAnimationType.EDGE_TAB_SLIDE,
        OverlayAnimationType.SIDE_ORIGAMI_UNFOLD,
        OverlayAnimationType.EDGE_LIGHT_STREAK,
        OverlayAnimationType.MAGNETIC_EDGE_PILL,
        OverlayAnimationType.RTL_ELASTIC_SLIDE,
        OverlayAnimationType.TRANSLUCENT_SIDE_DOCK -> {
            val rotY = if (style.animationType == OverlayAnimationType.SIDE_ORIGAMI_UNFOLD) (75f * (1f - p)) else 0f
            val slideX = if (style.animationType == OverlayAnimationType.RTL_ELASTIC_SLIDE ||
                style.animationType == OverlayAnimationType.EDGE_TAB_SLIDE
            ) {
                (90f * (1f - p))
            } else 0f
            val cardAlpha = if (style.animationType == OverlayAnimationType.TRANSLUCENT_SIDE_DOCK) 0.78f else 0.94f

            Surface(
                shape = RoundedCornerShape(topStart = 20.dp, bottomStart = 20.dp, topEnd = 6.dp, bottomEnd = 6.dp),
                color = surfaceColor.copy(alpha = cardAlpha),
                border = BorderStroke(1.dp, borderColor),
                modifier = Modifier
                    .widthIn(max = 240.dp)
                    .graphicsLayer {
                        rotationY = rotY
                        translationX = slideX
                        cameraDistance = 12 * density
                    }
                    .clickable(onClick = onTap)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 9.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Box(
                        modifier = Modifier
                            .width(3.dp)
                            .height(22.dp)
                            .background(NightGoldPrimary, CircleShape)
                    )
                    Text(
                        text = dhikrText,
                        fontFamily = AmiriFontFamily,
                        fontSize = fontSizeSp.sp,
                        color = NightTextPrimary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }

        // 15..20: Smart Bubbles & Orbit Dot & Tooltip
        OverlayAnimationType.MAGNETIC_CHAT_HEAD,
        OverlayAnimationType.RADIAL_RING_EXPAND,
        OverlayAnimationType.GHOST_TOUCH_BUBBLE,
        OverlayAnimationType.CRESCENT_MICRO_BADGE,
        OverlayAnimationType.ORBIT_DOT,
        OverlayAnimationType.BUBBLE_WITH_TOOLTIP -> {
            var showTooltip by remember(style.id) { mutableStateOf(true) }
            LaunchedEffect(style.id) {
                if (style.animationType == OverlayAnimationType.BUBBLE_WITH_TOOLTIP) {
                    showTooltip = true
                    delay(3000L)
                    showTooltip = false
                }
            }

            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(48.dp)
                        .clickable(onClick = onTap),
                    contentAlignment = Alignment.Center
                ) {
                    Canvas(modifier = Modifier.fillMaxSize()) {
                        val r = size.minDimension * 0.42f
                        drawCircle(
                            color = NightBackground.copy(alpha = 0.92f),
                            radius = r
                        )
                        drawCircle(
                            color = NightGoldPrimary.copy(alpha = 0.7f),
                            radius = r,
                            style = Stroke(width = 1.6.dp.toPx())
                        )
                        if (style.animationType == OverlayAnimationType.ORBIT_DOT) {
                            val rad = orbitAngle * PI / 180.0
                            val dx = center.x + (r + 3.dp.toPx()) * cos(rad).toFloat()
                            val dy = center.y + (r + 3.dp.toPx()) * sin(rad).toFloat()
                            drawCircle(color = NightGoldSoft, radius = 3.dp.toPx(), center = Offset(dx, dy))
                        }
                    }
                    Icon(
                        imageVector = if (style.animationType == OverlayAnimationType.GHOST_TOUCH_BUBBLE) {
                            Icons.Rounded.TouchApp
                        } else {
                            Icons.Rounded.NightsStay
                        },
                        contentDescription = style.nameAr,
                        tint = NightGoldPrimary,
                        modifier = Modifier.size(20.dp)
                    )
                }

                AnimatedVisibility(
                    visible = style.animationType == OverlayAnimationType.RADIAL_RING_EXPAND ||
                        (style.animationType == OverlayAnimationType.BUBBLE_WITH_TOOLTIP && showTooltip)
                ) {
                    Surface(
                        shape = CircleShape,
                        color = surfaceColor,
                        border = BorderStroke(1.dp, borderColor),
                        modifier = Modifier
                            .widthIn(max = 200.dp)
                            .clickable(onClick = onTap)
                    ) {
                        Text(
                            text = dhikrText,
                            fontFamily = AmiriFontFamily,
                            fontSize = fontSizeSp.sp,
                            color = NightTextPrimary,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 7.dp)
                        )
                    }
                }
            }
        }

        // 21..25: Frameless Typography Modes
        OverlayAnimationType.FRAMELESS_SHADOW_TEXT,
        OverlayAnimationType.STAGGERED_WORD_FADE,
        OverlayAnimationType.SUBTLE_TICKER,
        OverlayAnimationType.BREATHING_TYPOGRAPHY,
        OverlayAnimationType.CALLIGRAPHY_REVEAL -> {
            val words = remember(dhikrText) { dhikrText.split(" ") }
            val displayText = when (style.animationType) {
                OverlayAnimationType.STAGGERED_WORD_FADE -> {
                    val count = (words.size * p).roundToInt().coerceIn(1, words.size)
                    words.take(count).joinToString(" ")
                }
                else -> dhikrText
            }
            val textAlpha = if (style.animationType == OverlayAnimationType.BREATHING_TYPOGRAPHY) {
                0.5f + 0.5f * pulseAlpha
            } else 1f

            Box(
                modifier = Modifier
                    .widthIn(max = 285.dp)
                    .clipToBounds()
                    .clickable(onClick = onTap)
                    .padding(horizontal = 12.dp, vertical = 8.dp),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = displayText,
                    fontFamily = AmiriFontFamily,
                    fontSize = (compactFontSizeSp + 1f).sp,
                    fontWeight = FontWeight.Bold,
                    color = NightGoldSoft.copy(alpha = textAlpha),
                    textAlign = TextAlign.Center,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    style = MaterialTheme.typography.titleMedium.copy(
                        shadow = Shadow(
                            color = Color.Black.copy(alpha = 0.85f),
                            offset = Offset(0f, 2f),
                            blurRadius = 8f
                        )
                    ),
                    modifier = Modifier
                        .graphicsLayer {
                            if (style.animationType == OverlayAnimationType.SUBTLE_TICKER) {
                                translationX = tickerShift
                            } else if (style.animationType == OverlayAnimationType.CALLIGRAPHY_REVEAL) {
                                scaleX = p.coerceIn(0.15f, 1f)
                            }
                        }
                )
            }
        }

        // 29: Silent Breath Timer keeps the selected dhikr visible beside its breathing ring.
        OverlayAnimationType.SILENT_BREATH_TIMER -> {
            Surface(
                shape = CircleShape,
                color = surfaceColor,
                border = BorderStroke(1.dp, borderColor),
                modifier = Modifier
                    .widthIn(max = 285.dp)
                    .clickable(onClick = onTap)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 7.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(9.dp)
                ) {
                    Box(
                        modifier = Modifier.size(38.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Canvas(modifier = Modifier.fillMaxSize()) {
                            val r = size.minDimension * 0.36f * breathScale
                            drawCircle(
                                brush = Brush.radialGradient(
                                    listOf(NightGoldPrimary.copy(alpha = 0.4f), Color.Transparent)
                                ),
                                radius = r * 1.25f
                            )
                            drawCircle(
                                color = NightBackground.copy(alpha = 0.9f),
                                radius = r
                            )
                            drawCircle(
                                color = NightGoldPrimary,
                                radius = r,
                                style = Stroke(width = 1.8.dp.toPx())
                            )
                        }
                        Icon(
                            imageVector = Icons.Rounded.NightsStay,
                            contentDescription = null,
                            tint = NightGoldPrimary,
                            modifier = Modifier.size(16.dp)
                        )
                    }
                    Text(
                        text = dhikrText,
                        fontFamily = AmiriFontFamily,
                        fontSize = compactFontSizeSp.sp,
                        color = NightTextPrimary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.widthIn(max = 205.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun ExpandedOverlayCard(
    style: AthkarOverlayStyle,
    dhikrText: String,
    dhikrSource: String,
    fontSizeSp: Float,
    tasbihCount: Int,
    autoDismissProgress: Float,
    surfaceColor: Color,
    borderColor: Color,
    onIncrementTasbih: () -> Unit,
    onCollapse: () -> Unit,
    onDismiss: () -> Unit
) {
    Surface(
        shape = RoundedCornerShape(16.dp),
        color = surfaceColor,
        border = BorderStroke(1.dp, borderColor),
        shadowElevation = 0.dp,
        modifier = Modifier.widthIn(min = 260.dp, max = 320.dp)
    ) {
        Column(modifier = Modifier.padding(16.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(Icons.Rounded.NightsStay, null, tint = NightGoldPrimary, modifier = Modifier.size(16.dp))
                    Text(
                        text = style.nameAr,
                        fontFamily = CairoFontFamily,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = NightGoldPrimary
                    )
                }
                IconButton(
                    onClick = onDismiss,
                    modifier = Modifier.size(28.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = "إخفاء الذكر",
                        tint = NightTextSecondary,
                        modifier = Modifier.size(16.dp)
                    )
                }
            }

            Spacer(modifier = Modifier.height(8.dp))
            Text(
                text = dhikrText,
                fontFamily = AmiriFontFamily,
                fontSize = (fontSizeSp + 3f).sp,
                lineHeight = (fontSizeSp * 1.9f).sp,
                color = NightTextPrimary,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth()
            )
            Spacer(modifier = Modifier.height(6.dp))
            Text(
                text = dhikrSource,
                fontFamily = CairoFontFamily,
                fontSize = 11.sp,
                color = NightTextSecondary,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(modifier = Modifier.height(12.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Surface(
                    shape = RoundedCornerShape(12.dp),
                    color = NightGoldPrimary,
                    modifier = Modifier
                        .clip(RoundedCornerShape(12.dp))
                        .clickable(onClick = onIncrementTasbih)
                        .testTag("overlay_expanded_tasbih_button")
                ) {
                    Text(
                        text = "تسبيح ($tasbihCount) +",
                        style = MaterialTheme.typography.labelMedium.tabularNumerals(),
                        fontFamily = CairoFontFamily,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        color = NightBackground,
                        modifier = Modifier.padding(horizontal = 14.dp, vertical = 7.dp)
                    )
                }
                Text(
                    text = "طي",
                    fontFamily = CairoFontFamily,
                    fontSize = 12.sp,
                    color = NightTextSecondary,
                    modifier = Modifier
                        .clip(CircleShape)
                        .clickable(onClick = onCollapse)
                        .padding(horizontal = 10.dp, vertical = 6.dp)
                )
            }

            Spacer(modifier = Modifier.height(8.dp))
            Canvas(modifier = Modifier.fillMaxWidth().height(2.5.dp)) {
                drawLine(
                    color = NightGoldPrimary.copy(alpha = 0.25f),
                    start = Offset.Zero,
                    end = Offset(size.width, 0f),
                    strokeWidth = size.height
                )
                drawLine(
                    color = NightGoldPrimary,
                    start = Offset.Zero,
                    end = Offset(size.width * autoDismissProgress.coerceIn(0f, 1f), 0f),
                    strokeWidth = size.height
                )
            }
        }
    }
}
