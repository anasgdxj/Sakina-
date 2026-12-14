package com.example.ui.screens

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.BookmarkAdd
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Verified
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.model.UserProfile
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.AmiriFontFamily
import com.example.ui.theme.CelestialIndigo
import com.example.ui.theme.CelestialSky
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import kotlinx.coroutines.delay

@Composable
fun AdhkarTasbihScreen(
    viewModel: SakeenahViewModel
) {
    val context = LocalContext.current
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current

    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val adhkar by viewModel.adhkarState.collectAsStateWithLifecycle()
    val customDhikrsState by viewModel.customDhikrsState.collectAsStateWithLifecycle()
    val sessionCount by viewModel.tasbihSessionCount.collectAsStateWithLifecycle()
    val targetCount by viewModel.tasbihTarget.collectAsStateWithLifecycle()

    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val language = AppLanguage.fromCode(profile.language)

    var selectedCategory by remember { mutableStateOf("ALL") }
    var showAddDhikrDialog by remember { mutableStateOf(false) }
    var pulseTrigger by remember { mutableStateOf(false) }

    LaunchedEffect(pulseTrigger) {
        if (pulseTrigger) {
            delay(130L)
            pulseTrigger = false
        }
    }

    val scaleAnim by animateFloatAsState(
        targetValue = if (pulseTrigger) 0.95f else 1f,
        animationSpec = spring(stiffness = 480f),
        label = "orbital_tasbih_pulse"
    )

    val categories = remember(language) {
        listOf(
            "ALL" to when (language) {
                AppLanguage.ARABIC -> "الكل"
                AppLanguage.ENGLISH -> "All"
                AppLanguage.TURKISH -> "Tümü"
            },
            "MORNING" to when (language) {
                AppLanguage.ARABIC -> "الصباح"
                AppLanguage.ENGLISH -> "Morning"
                AppLanguage.TURKISH -> "Sabah"
            },
            "EVENING" to when (language) {
                AppLanguage.ARABIC -> "المساء"
                AppLanguage.ENGLISH -> "Evening"
                AppLanguage.TURKISH -> "Akşam"
            },
            "POST_PRAYER" to when (language) {
                AppLanguage.ARABIC -> "بعد الصلاة"
                AppLanguage.ENGLISH -> "Post-Prayer"
                AppLanguage.TURKISH -> "Namaz Sonrası"
            },
            "SLEEP" to when (language) {
                AppLanguage.ARABIC -> "النوم"
                AppLanguage.ENGLISH -> "Sleep"
                AppLanguage.TURKISH -> "Uyku"
            },
            "WAKEUP" to when (language) {
                AppLanguage.ARABIC -> "الاستيقاظ"
                AppLanguage.ENGLISH -> "Wake Up"
                AppLanguage.TURKISH -> "Uyanma"
            },
            "TRAVEL" to when (language) {
                AppLanguage.ARABIC -> "السفر"
                AppLanguage.ENGLISH -> "Travel"
                AppLanguage.TURKISH -> "Yolculuk"
            },
            "QURANIC_DUA" to when (language) {
                AppLanguage.ARABIC -> "أدعية القرآن"
                AppLanguage.ENGLISH -> "Quranic Duas"
                AppLanguage.TURKISH -> "Kur'an Duaları"
            },
            "PROPHETIC_DUA" to when (language) {
                AppLanguage.ARABIC -> "أدعية نبوية"
                AppLanguage.ENGLISH -> "Prophetic Duas"
                AppLanguage.TURKISH -> "Nebevî Dualar"
            }
        )
    }

    if (showAddDhikrDialog) {
        AddCustomDhikrDialog(
            onDismiss = { showAddDhikrDialog = false },
            onAdd = { text, note, target ->
                viewModel.addCustomDhikr(text, note, target)
                showAddDhikrDialog = false
            }
        )
    }

    val filteredAdhkar = remember(adhkar, selectedCategory) {
        if (selectedCategory == "ALL") adhkar else adhkar.filter { it.category == selectedCategory }
    }
    val customDhikrs = (customDhikrsState as? ResourceState.Success)?.data.orEmpty()

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        // 1. Orbital Haptic Tasbih Hero Card
        item {
            LiquidGlassCard(isGoldAccented = true) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text(
                            text = strings.tasbihTitle,
                            style = MaterialTheme.typography.titleLarge,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            text = "${
                                when (language) {
                                    AppLanguage.ARABIC -> "المجموع"
                                    AppLanguage.ENGLISH -> "Total"
                                    AppLanguage.TURKISH -> "Toplam"
                                }
                            }: ${profile.tasbihTotalCount}",
                            style = MaterialTheme.typography.labelMedium,
                            color = glass.accentGold
                        )
                    }
                    IconButton(
                        onClick = { viewModel.resetTasbihSession() },
                        modifier = Modifier.minimumInteractiveComponentSize()
                    ) {
                        Icon(Icons.Rounded.Refresh, contentDescription = strings.resetCounter, tint = glass.textSecondary)
                    }
                }
                Spacer(Modifier.height(12.dp))
                Box(
                    modifier = Modifier.fillMaxWidth(),
                    contentAlignment = Alignment.Center
                ) {
                    val outerProgress = ((sessionCount % targetCount).toFloat() / targetCount.toFloat())
                        .let { if (sessionCount > 0 && sessionCount % targetCount == 0) 1f else it }
                    val middleProgress = ((sessionCount % 33).toFloat() / 33f)
                        .let { if (sessionCount > 0 && sessionCount % 33 == 0) 1f else it }
                    val animatedOuter by animateFloatAsState(targetValue = outerProgress, label = "outer_orbit")
                    val animatedMiddle by animateFloatAsState(targetValue = middleProgress, label = "middle_orbit")

                    Box(
                        modifier = Modifier
                            .size(196.dp)
                            .scale(scaleAnim)
                            .clip(CircleShape)
                            .clickable {
                                pulseTrigger = true
                                val nextVal = sessionCount + 1
                                triggerOrbitalHaptic(context, isMilestone = (nextVal % 33 == 0 || nextVal % targetCount == 0))
                                viewModel.incrementTasbih()
                            }
                            .testTag("tasbih_tap_button"),
                        contentAlignment = Alignment.Center
                    ) {
                        val gold = glass.accentGold
                        val sky = CelestialSky
                        val indigo = CelestialIndigo
                        val track = glass.glassBorder
                        Canvas(modifier = Modifier.fillMaxSize()) {
                            val padOuter = 10f
                            val padMid = 28f
                            val padInner = 46f

                            // Outer orbital track + Champagne Gold arc (session target)
                            drawArc(
                                color = track,
                                startAngle = 0f,
                                sweepAngle = 360f,
                                useCenter = false,
                                topLeft = Offset(padOuter, padOuter),
                                size = Size(size.width - padOuter * 2, size.height - padOuter * 2),
                                style = Stroke(width = 11f)
                            )
                            drawArc(
                                color = gold,
                                startAngle = -90f,
                                sweepAngle = 360f * animatedOuter,
                                useCenter = false,
                                topLeft = Offset(padOuter, padOuter),
                                size = Size(size.width - padOuter * 2, size.height - padOuter * 2),
                                style = Stroke(width = 11f, cap = StrokeCap.Round)
                            )

                            // Middle orbital track + Celestial Sky arc (33-bead sub-cycle)
                            drawArc(
                                color = track.copy(alpha = 0.65f),
                                startAngle = 0f,
                                sweepAngle = 360f,
                                useCenter = false,
                                topLeft = Offset(padMid, padMid),
                                size = Size(size.width - padMid * 2, size.height - padMid * 2),
                                style = Stroke(width = 7f)
                            )
                            drawArc(
                                color = sky,
                                startAngle = -90f,
                                sweepAngle = 360f * animatedMiddle,
                                useCenter = false,
                                topLeft = Offset(padMid, padMid),
                                size = Size(size.width - padMid * 2, size.height - padMid * 2),
                                style = Stroke(width = 7f, cap = StrokeCap.Round)
                            )

                            // Inner luminous indigo halo
                            drawCircle(
                                color = indigo.copy(alpha = if (pulseTrigger) 0.34f else 0.14f),
                                radius = (size.minDimension / 2f) - padInner
                            )
                            drawCircle(
                                color = indigo.copy(alpha = 0.45f),
                                radius = (size.minDimension / 2f) - padInner,
                                style = Stroke(width = 2f)
                            )
                        }
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text(
                                text = sessionCount.toString(),
                                style = MaterialTheme.typography.displayMedium,
                                color = glass.textPrimary,
                                fontWeight = FontWeight.Bold
                            )
                            Text(
                                text = strings.tapToCount,
                                style = MaterialTheme.typography.labelMedium,
                                color = glass.accentGold
                            )
                        }
                    }
                }
                Spacer(Modifier.height(12.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.Center
                ) {
                    listOf(33, 99, 100).forEach { target ->
                        LiquidGlassPill(
                            text = target.toString(),
                            selected = targetCount == target,
                            onClick = { viewModel.setTasbihTarget(target) },
                            modifier = Modifier.padding(horizontal = 4.dp)
                        )
                    }
                }
            }
        }

        // 2. Personal Custom Dhikrs
        item {
            BentoSectionHeader(
                title = strings.addCustomDhikr,
                trailing = {
                    LiquidGlassPill(
                        text = "+",
                        icon = Icons.Rounded.Add,
                        selected = true,
                        onClick = { showAddDhikrDialog = true },
                        modifier = Modifier.testTag("add_custom_dhikr_button")
                    )
                }
            )
        }
        items(customDhikrs, key = { it.id }) { cd ->
            LiquidGlassCard(
                onClick = {
                    triggerOrbitalHaptic(context, isMilestone = ((cd.currentCount + 1) % cd.targetCount == 0L))
                    viewModel.incrementCustomDhikr(cd)
                }
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = cd.arabicText,
                            fontFamily = AmiriFontFamily,
                            fontSize = 20.sp,
                            color = glass.textPrimary
                        )
                        if (cd.sourceNote.isNotBlank()) {
                            Text(
                                text = cd.sourceNote,
                                style = MaterialTheme.typography.labelMedium,
                                color = glass.textSecondary
                            )
                        }
                    }
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        StatusBadge("${cd.currentCount}/${cd.targetCount}", glass.accentGold)
                        IconButton(onClick = { viewModel.deleteCustomDhikr(cd.id) }) {
                            Icon(Icons.Rounded.Delete, contentDescription = "Delete", tint = glass.textMuted)
                        }
                    }
                }
            }
        }

        // 3. Verified Adhkar Library Filter + Cards
        item {
            BentoSectionHeader(title = strings.adhkarTitle)
            Spacer(Modifier.height(8.dp))
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(categories) { (key, label) ->
                    LiquidGlassPill(
                        text = label,
                        selected = selectedCategory == key,
                        onClick = { selectedCategory = key }
                    )
                }
            }
        }

        items(filteredAdhkar, key = { it.id }) { item ->
            LiquidGlassCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = when (language) {
                            AppLanguage.ARABIC -> item.titleAr
                            AppLanguage.ENGLISH -> item.titleEn
                            AppLanguage.TURKISH -> item.titleTr
                        },
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.accentGold,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.weight(1f)
                    )
                    IconButton(
                        onClick = {
                            viewModel.addBookmark(
                                itemType = "DHIKR",
                                title = item.titleAr,
                                subtitle = item.arabicText.take(100),
                                referenceId = item.id
                            )
                        }
                    ) {
                        Icon(Icons.Rounded.BookmarkAdd, contentDescription = "Bookmark", tint = glass.textSecondary)
                    }
                }
                Spacer(Modifier.height(6.dp))
                Text(
                    text = item.arabicText,
                    fontFamily = AmiriFontFamily,
                    fontSize = 21.sp,
                    lineHeight = 36.sp,
                    color = glass.textPrimary
                )
                Spacer(Modifier.height(6.dp))
                Text(
                    text = if (language == AppLanguage.TURKISH) item.translationTr else item.translationEn,
                    style = MaterialTheme.typography.bodyMedium,
                    color = glass.textSecondary
                )
                Spacer(Modifier.height(8.dp))
                Row(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(Icons.Rounded.Verified, contentDescription = null, tint = CelestialSky, modifier = Modifier.size(16.dp))
                    Text(
                        text = "${item.sourceCitation} (${item.authenticityGrade}) • ${item.recommendedCount}x",
                        style = MaterialTheme.typography.labelMedium,
                        color = CelestialSky
                    )
                }
            }
        }

        item { Spacer(Modifier.height(84.dp)) }
    }
}

@Composable
private fun AddCustomDhikrDialog(
    onDismiss: () -> Unit,
    onAdd: (String, String, Int) -> Unit
) {
    val strings = LocalStrings.current
    var text by remember { mutableStateOf("") }
    var note by remember { mutableStateOf("") }
    var target by remember { mutableStateOf("33") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(strings.addCustomDhikr) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                OutlinedTextField(
                    value = text,
                    onValueChange = { text = it },
                    label = { Text("Dhikr") }
                )
                OutlinedTextField(
                    value = note,
                    onValueChange = { note = it },
                    label = { Text(strings.sourceAndGrade) }
                )
                OutlinedTextField(
                    value = target,
                    onValueChange = { target = it.filter { c -> c.isDigit() } },
                    label = { Text("Target") }
                )
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    if (text.isNotBlank()) {
                        onAdd(text, note, target.toIntOrNull()?.coerceIn(1, 10000) ?: 33)
                    }
                }
            ) { Text(strings.save) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(strings.cancel) }
        }
    )
}

@Suppress("DEPRECATION")
private fun triggerOrbitalHaptic(context: Context, isMilestone: Boolean) {
    try {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            vm?.defaultVibrator
        } else {
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        if (vibrator?.hasVibrator() == true) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (isMilestone) {
                    vibrator.vibrate(VibrationEffect.createWaveform(longArrayOf(0L, 28L, 45L, 42L), -1))
                } else {
                    vibrator.vibrate(VibrationEffect.createOneShot(18L, VibrationEffect.DEFAULT_AMPLITUDE))
                }
            } else {
                vibrator.vibrate(if (isMilestone) 50L else 18L)
            }
        }
    } catch (_: Exception) {
    }
}
