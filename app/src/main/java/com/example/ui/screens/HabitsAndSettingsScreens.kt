package com.example.ui.screens

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.Login
import androidx.compose.material.icons.automirrored.rounded.Logout
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.Bedtime
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.CloudDone
import androidx.compose.material.icons.rounded.CloudOff
import androidx.compose.material.icons.rounded.DarkMode
import androidx.compose.material.icons.rounded.LightMode
import androidx.compose.material.icons.rounded.Palette
import androidx.compose.material.icons.rounded.RadioButtonUnchecked
import androidx.compose.material.icons.rounded.Remove
import androidx.compose.material.icons.rounded.Spa
import androidx.compose.material.icons.rounded.Style
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.credentials.CredentialManager
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.aistudio.sakeenah.FlutterExperienceActivity
import com.example.core.astro.PrayerKey
import com.example.core.firebase.onGoogleSignInClicked
import com.example.core.firebase.signOutUser
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.model.UserProfile
import com.example.notifications.PrayerReminderScheduler
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.CelestialIndigo
import com.example.ui.theme.CelestialSky
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.QuranFontChoice
import com.example.ui.theme.SakeenahDesignStyle
import com.example.ui.theme.SakeenahPalette
import com.example.ui.theme.SapphireVoid
import com.example.ui.theme.SemanticError
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

private data class HeatmapCell(
    val dateKey: String,
    val displayLabel: String,
    val score: Int,
    val quranPages: Long
)

@Composable
fun HabitsScreen(
    viewModel: SakeenahViewModel
) {
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current

    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val habitLogsState by viewModel.habitLogsState.collectAsStateWithLifecycle()
    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val language = AppLanguage.fromCode(profile.language)
    val logs = (habitLogsState as? ResourceState.Success)?.data.orEmpty()
    val today = remember(logs) { viewModel.todayHabitLogOrDefault() }

    val totalQuranPages = logs.sumOf { it.quranPagesRead }
    val totalActiveDays = logs.count {
        it.fajrDone || it.dhuhrDone || it.asrDone || it.maghribDone || it.ishaDone || it.quranPagesRead > 0
    }

    val last7Days = remember(logs) {
        val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val dayFmt = SimpleDateFormat("EEE", Locale.getDefault())
        (6 downTo 0).map { offset ->
            val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -offset) }
            val key = sdf.format(cal.time)
            val log = logs.firstOrNull { it.dateKey == key }
            val score = if (log == null) 0 else {
                listOf(
                    log.fajrDone, log.dhuhrDone, log.asrDone, log.maghribDone, log.ishaDone,
                    log.morningAdhkarDone, log.eveningAdhkarDone, log.quranPagesRead > 0
                ).count { it }
            }
            Triple(dayFmt.format(cal.time), score, key == today.dateKey)
        }
    }

    val last30Days = remember(logs) {
        val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val dispFmt = SimpleDateFormat("d MMM", Locale.getDefault())
        (29 downTo 0).map { offset ->
            val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -offset) }
            val key = sdf.format(cal.time)
            val log = logs.firstOrNull { it.dateKey == key }
            val score = if (log == null) 0 else {
                listOf(
                    log.fajrDone, log.dhuhrDone, log.asrDone, log.maghribDone, log.ishaDone,
                    log.morningAdhkarDone, log.eveningAdhkarDone, log.quranPagesRead > 0
                ).count { it }
            }
            HeatmapCell(
                dateKey = key,
                displayLabel = dispFmt.format(cal.time),
                score = score,
                quranPages = log?.quranPagesRead ?: 0L
            )
        }
    }
    var selectedHeatmapCell by remember { mutableStateOf<HeatmapCell?>(null) }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            BentoSectionHeader(
                title = strings.habitsTitle,
                subtitle = strings.habitsCalmSubtitle
            )
        }

        // Calm summary metrics
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                LiquidGlassCard(modifier = Modifier.weight(1f), isGoldAccented = true) {
                    Text(
                        text = totalActiveDays.toString(),
                        style = MaterialTheme.typography.displayMedium,
                        color = glass.accentGold,
                        fontWeight = FontWeight.Bold
                    )
                    Text(
                        text = strings.consistencyStats,
                        style = MaterialTheme.typography.bodyMedium,
                        color = glass.textSecondary
                    )
                }
                LiquidGlassCard(modifier = Modifier.weight(1f)) {
                    Text(
                        text = totalQuranPages.toString(),
                        style = MaterialTheme.typography.displayMedium,
                        color = CelestialSky,
                        fontWeight = FontWeight.Bold
                    )
                    Text(
                        text = strings.quranWird,
                        style = MaterialTheme.typography.bodyMedium,
                        color = glass.textSecondary
                    )
                }
            }
        }

        // Today's Calm Worship Checklist
        item {
            LiquidGlassCard {
                Text(
                    text = strings.dailyWorship,
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.accentGold,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(10.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    val prayers = listOf(
                        Triple(PrayerKey.FAJR, strings.fajr, today.fajrDone),
                        Triple(PrayerKey.DHUHR, strings.dhuhr, today.dhuhrDone),
                        Triple(PrayerKey.ASR, strings.asr, today.asrDone),
                        Triple(PrayerKey.MAGHRIB, strings.maghrib, today.maghribDone),
                        Triple(PrayerKey.ISHA, strings.isha, today.ishaDone)
                    )
                    prayers.forEach { (key, label, done) ->
                        Column(
                            horizontalAlignment = Alignment.CenterHorizontally,
                            modifier = Modifier
                                .clip(RoundedCornerShape(12.dp))
                                .minimumInteractiveComponentSize()
                                .clickable { viewModel.toggleTodayPrayer(key) }
                                .padding(4.dp)
                        ) {
                            Icon(
                                imageVector = if (done) Icons.Rounded.CheckCircle else Icons.Rounded.RadioButtonUnchecked,
                                contentDescription = label,
                                tint = if (done) CelestialSky else glass.textMuted
                            )
                            Text(text = label, style = MaterialTheme.typography.labelSmall, color = glass.textSecondary)
                        }
                    }
                }
                Spacer(Modifier.height(12.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "${strings.quranWird}: ${today.quranPagesRead} / ${profile.dailyQuranGoalPages}",
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary
                    )
                    Row {
                        IconButton(onClick = { viewModel.addQuranPagesReadToday(-1) }) {
                            Icon(Icons.Rounded.Remove, contentDescription = "Decrease pages", tint = glass.textSecondary)
                        }
                        IconButton(onClick = { viewModel.addQuranPagesReadToday(1) }) {
                            Icon(Icons.Rounded.Add, contentDescription = "Increase pages", tint = glass.accentGold)
                        }
                    }
                }
                Spacer(Modifier.height(8.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    LiquidGlassPill(
                        text = "أذكار الصباح",
                        selected = today.morningAdhkarDone,
                        onClick = { viewModel.toggleMorningAdhkar() }
                    )
                    LiquidGlassPill(
                        text = "أذكار المساء",
                        selected = today.eveningAdhkarDone,
                        onClick = { viewModel.toggleEveningAdhkar() }
                    )
                }
            }
        }

        // Weekly Rhythm Grid
        item {
            LiquidGlassCard {
                Text(
                    text = strings.weeklyConsistency,
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.textPrimary,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(12.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    last7Days.forEach { (dayLabel, score, isToday) ->
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Box(
                                modifier = Modifier
                                    .size(34.dp)
                                    .clip(CircleShape)
                                    .background(
                                        when {
                                            score >= 5 -> CelestialSky.copy(alpha = 0.85f)
                                            score >= 2 -> glass.accentGold.copy(alpha = 0.65f)
                                            else -> glass.glassBorder
                                        }
                                    ),
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    text = score.toString(),
                                    style = MaterialTheme.typography.labelMedium,
                                    color = glass.textPrimary,
                                    fontWeight = FontWeight.Bold
                                )
                            }
                            Spacer(Modifier.height(4.dp))
                            Text(
                                text = dayLabel,
                                style = MaterialTheme.typography.labelSmall,
                                color = if (isToday) glass.accentGold else glass.textMuted
                            )
                        }
                    }
                }
            }
        }

        // Calm 30-Day Worship Consistency Heatmap (Sapphire / Indigo / Champagne Gold — NO green)
        item {
            LiquidGlassCard(modifier = Modifier.testTag("worship_30day_heatmap")) {
                Text(
                    text = when (language) {
                        AppLanguage.ARABIC -> "خريطة المواظبة الهادئة (٣٠ يوماً)"
                        AppLanguage.ENGLISH -> "30-Day Calm Consistency Heatmap"
                        AppLanguage.TURKISH -> "30 Günlük Sakin Devamlılık Haritası"
                    },
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.textPrimary,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(10.dp))
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    last30Days.chunked(6).forEach { rowCells ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            rowCells.forEach { cell ->
                                val cellColor = when {
                                    cell.score >= 6 -> GoldLuminous.copy(alpha = 0.85f)
                                    cell.score >= 4 -> CelestialSky.copy(alpha = 0.72f)
                                    cell.score >= 1 -> CelestialIndigo.copy(alpha = 0.48f)
                                    else -> glass.glassBorder.copy(alpha = 0.45f)
                                }
                                val isSelected = selectedHeatmapCell?.dateKey == cell.dateKey
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .aspectRatio(1.4f)
                                        .clip(RoundedCornerShape(8.dp))
                                        .background(cellColor)
                                        .then(
                                            if (isSelected) {
                                                Modifier.border(1.5.dp, glass.accentGold, RoundedCornerShape(8.dp))
                                            } else Modifier
                                        )
                                        .clickable { selectedHeatmapCell = cell },
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = if (cell.score > 0) cell.score.toString() else "·",
                                        style = MaterialTheme.typography.labelSmall,
                                        color = if (cell.score >= 6) SapphireVoid else glass.textPrimary,
                                        fontWeight = FontWeight.SemiBold
                                    )
                                }
                            }
                        }
                    }
                }
                if (selectedHeatmapCell != null) {
                    val chosen = selectedHeatmapCell!!
                    Spacer(Modifier.height(8.dp))
                    Text(
                        text = "${chosen.displayLabel}: ${chosen.score}/8  •  ${chosen.quranPages} ${strings.pagesOf}",
                        style = MaterialTheme.typography.labelMedium,
                        color = glass.accentGold
                    )
                }
            }
        }

        // Non-competitive gentle milestones
        item {
            LiquidGlassCard {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Rounded.Spa, contentDescription = null, tint = glass.accentGold)
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = strings.gentleMilestones,
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary,
                        fontWeight = FontWeight.Bold
                    )
                }
                Spacer(Modifier.height(10.dp))
                val milestones = listOf(
                    "بداية الورد المبارك" to (totalQuranPages >= 1),
                    "محافظ على الأذكار" to logs.any { it.morningAdhkarDone && it.eveningAdhkarDone },
                    "مواظبة أسبوع هادئ" to (totalActiveDays >= 7)
                )
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    milestones.forEach { (label, unlocked) ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = label,
                                style = MaterialTheme.typography.bodyLarge,
                                color = if (unlocked) glass.textPrimary else glass.textMuted
                            )
                            StatusBadge(
                                label = if (unlocked) "✓" else "—",
                                accentColor = if (unlocked) CelestialSky else glass.textMuted
                            )
                        }
                    }
                }
            }
        }

        item { Spacer(Modifier.height(84.dp)) }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SettingsScreen(
    viewModel: SakeenahViewModel,
    onSignedOut: () -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val credentialManager = remember(context) { CredentialManager.create(context) }
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current

    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val localPrefs by viewModel.localUiPrefs.collectAsStateWithLifecycle()
    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val currentLanguage = AppLanguage.fromCode(profile.language)

    var isSigningIn by remember { mutableStateOf(false) }
    var authErrorMsg by remember { mutableStateOf<String?>(null) }

    val notifLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission()
    ) { granted ->
        viewModel.updateNotificationsEnabled(granted)
        val schedule = viewModel.computeSchedule(profile)
        PrayerReminderScheduler.scheduleDailyReminders(context, schedule, currentLanguage, granted)
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item { BentoSectionHeader(title = strings.settingsTitle) }

        // Optional Cloud Account Sync Card (Local-First Guest Mode + Optional Google Sign-In)
        item {
            LiquidGlassCard(
                isGoldAccented = !viewModel.isSignedIn,
                modifier = Modifier.testTag("settings_cloud_sync_card")
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            imageVector = if (viewModel.isSignedIn) Icons.Rounded.CloudDone else Icons.Rounded.CloudOff,
                            contentDescription = null,
                            tint = if (viewModel.isSignedIn) CelestialSky else glass.accentGold
                        )
                        Spacer(Modifier.width(10.dp))
                        Column {
                            Text(
                                text = when (currentLanguage) {
                                    AppLanguage.ARABIC -> if (viewModel.isSignedIn) "المزامنة السحابية مفعّلة" else "الوضع المحلي (بدون تسجيل دخول)"
                                    AppLanguage.ENGLISH -> if (viewModel.isSignedIn) "Cloud Sync Active" else "Local Guest Mode"
                                    AppLanguage.TURKISH -> if (viewModel.isSignedIn) "Bulut Senkronizasyonu Aktif" else "Yerel Misafir Modu"
                                },
                                style = MaterialTheme.typography.titleMedium,
                                color = glass.textPrimary,
                                fontWeight = FontWeight.Bold
                            )
                            Text(
                                text = when {
                                    viewModel.isSignedIn -> profile.displayName
                                    currentLanguage == AppLanguage.ARABIC -> "جميع أذكارك ووردك وخططك محفوظة بأمان على جهازك. سجّل الدخول اختيارياً للمزامنة."
                                    currentLanguage == AppLanguage.ENGLISH -> "Your Quran progress and worship logs are safely stored on-device. Sign in optionally to sync."
                                    else -> "İlerlemeniz cihazınızda güvenle saklanır. Senkronizasyon için isteğe bağlı giriş yapın."
                                },
                                style = MaterialTheme.typography.bodySmall,
                                color = glass.textSecondary
                            )
                        }
                    }
                }
                if (authErrorMsg != null) {
                    Spacer(Modifier.height(8.dp))
                    Text(
                        text = authErrorMsg!!,
                        style = MaterialTheme.typography.labelMedium,
                        color = SemanticError
                    )
                }
                Spacer(Modifier.height(12.dp))
                if (viewModel.isSignedIn) {
                    Button(
                        onClick = {
                            signOutUser(credentialManager, scope) {
                                onSignedOut()
                            }
                        },
                        colors = ButtonDefaults.buttonColors(
                            containerColor = SemanticError.copy(alpha = 0.16f),
                            contentColor = SemanticError
                        ),
                        shape = RoundedCornerShape(16.dp),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(48.dp)
                            .testTag("sign_out_button")
                    ) {
                        Icon(Icons.AutoMirrored.Rounded.Logout, contentDescription = null)
                        Spacer(Modifier.width(8.dp))
                        Text(
                            text = when (currentLanguage) {
                                AppLanguage.ARABIC -> "تسجيل الخروج (العودة للوضع المحلي)"
                                AppLanguage.ENGLISH -> "Sign Out (Continue as Guest)"
                                AppLanguage.TURKISH -> "Çıkış Yap (Misafir Modu)"
                            },
                            fontWeight = FontWeight.Bold
                        )
                    }
                } else {
                    Button(
                        onClick = {
                            isSigningIn = true
                            authErrorMsg = null
                            onGoogleSignInClicked(
                                context = context,
                                credentialManager = credentialManager,
                                scope = scope,
                                onAuthSuccess = {
                                    isSigningIn = false
                                    viewModel.showStatusMessage(
                                        when (currentLanguage) {
                                            AppLanguage.ARABIC -> "تم تفعيل المزامنة السحابية"
                                            AppLanguage.ENGLISH -> "Cloud sync enabled"
                                            AppLanguage.TURKISH -> "Bulut senkronizasyonu etkin"
                                        }
                                    )
                                },
                                onAuthError = { msg ->
                                    isSigningIn = false
                                    authErrorMsg = msg
                                },
                                onAuthCancelled = {
                                    isSigningIn = false
                                }
                            )
                        },
                        enabled = !isSigningIn,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = GoldLuminous,
                            contentColor = SapphireVoid
                        ),
                        shape = RoundedCornerShape(16.dp),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(48.dp)
                            .testTag("optional_google_signin_button")
                    ) {
                        if (isSigningIn) {
                            CircularProgressIndicator(modifier = Modifier.size(20.dp), strokeWidth = 2.dp, color = SapphireVoid)
                        } else {
                            Icon(Icons.AutoMirrored.Rounded.Login, contentDescription = null)
                            Spacer(Modifier.width(8.dp))
                            Text(strings.signInWithGoogle, fontWeight = FontWeight.Bold)
                        }
                    }
                }
            }
        }

        // Preview only: the Flutter UI has its own local preferences until shared-data migration is verified.
        item {
            LiquidGlassCard(isGoldAccented = true) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(
                        imageVector = Icons.Rounded.AutoAwesome,
                        contentDescription = null,
                        tint = glass.accentGold
                    )
                    Spacer(Modifier.width(10.dp))
                    Text(
                        text = when (currentLanguage) {
                            AppLanguage.ARABIC -> "واجهة سكينة الحديثة"
                            AppLanguage.ENGLISH -> "New Sakeenah experience"
                            AppLanguage.TURKISH -> "Yeni Sakeenah deneyimi"
                        },
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary,
                        fontWeight = FontWeight.Bold
                    )
                }
                Spacer(Modifier.height(8.dp))
                Text(
                    text = when (currentLanguage) {
                        AppLanguage.ARABIC -> "واجهة Flutter تجريبية قيد الدمج. تحفظ تفضيلاتها محلياً ولا تشارك بعدُ سجل القراءة أو العادات مع الشاشة الأساسية."
                        AppLanguage.ENGLISH -> "A Flutter UI preview. It stores its preferences locally and does not yet share reading progress or habit records with the main app."
                        AppLanguage.TURKISH -> "Flutter arayüz önizlemesi. Tercihlerini yerel saklar; okuma ilerlemesini ve alışkanlık kayıtlarını henüz ana uygulamayla paylaşmaz."
                    },
                    style = MaterialTheme.typography.bodySmall,
                    color = glass.textSecondary
                )
                Spacer(Modifier.height(12.dp))
                Button(
                    onClick = {
                        context.startActivity(Intent(context, FlutterExperienceActivity::class.java))
                    },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = GoldLuminous,
                        contentColor = SapphireVoid
                    ),
                    shape = RoundedCornerShape(16.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp)
                        .testTag("open_flutter_experience_button")
                ) {
                    Icon(Icons.Rounded.AutoAwesome, contentDescription = null)
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = when (currentLanguage) {
                            AppLanguage.ARABIC -> "فتح الواجهة التجريبية"
                            AppLanguage.ENGLISH -> "Open preview"
                            AppLanguage.TURKISH -> "Önizlemeyi aç"
                        },
                        fontWeight = FontWeight.Bold
                    )
                }
            }
        }

        // Language & RTL/LTR
        item {
            LiquidGlassCard {
                Text(
                    text = strings.languageLabel,
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.textPrimary,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    AppLanguage.entries.forEach { lang ->
                        LiquidGlassPill(
                            text = lang.nativeName,
                            selected = currentLanguage == lang,
                            onClick = { viewModel.updateLanguage(lang) },
                            modifier = Modifier.testTag("lang_${lang.code}")
                        )
                    }
                }
            }
        }

        // Appearance Mode (Dark, Light, Quiet Night, System)
        item {
            val activeThemeMode = localPrefs.localThemeFallback.ifBlank { profile.themeMode }
            LiquidGlassCard(isGoldAccented = activeThemeMode == "quiet_night") {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = strings.appearanceLabel,
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary,
                        fontWeight = FontWeight.Bold
                    )
                    if (activeThemeMode == "quiet_night") {
                        StatusBadge(
                            label = strings.quietNightMode,
                            accentColor = glass.accentGold
                        )
                    }
                }
                Spacer(Modifier.height(10.dp))
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    listOf(
                        Triple("dark", strings.darkMode, Icons.Rounded.DarkMode),
                        Triple("light", strings.lightMode, Icons.Rounded.LightMode),
                        Triple("quiet_night", strings.quietNightMode, Icons.Rounded.Bedtime),
                        Triple("system", strings.systemMode, Icons.Rounded.AutoAwesome)
                    ).forEach { (mode, label, icon) ->
                        LiquidGlassPill(
                            text = label,
                            icon = icon,
                            selected = activeThemeMode == mode,
                            onClick = { viewModel.updateThemeMode(mode) },
                            modifier = Modifier.testTag("theme_$mode")
                        )
                    }
                }
            }
        }

        // Color Palette Studio (Zero Green)
        item {
            LiquidGlassCard {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Rounded.Palette, contentDescription = null, tint = glass.accentGold)
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = strings.colorPaletteLabel,
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary,
                        fontWeight = FontWeight.Bold
                    )
                }
                Spacer(Modifier.height(12.dp))
                LazyRow(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    items(SakeenahPalette.entries) { pal ->
                        val isSelected = localPrefs.colorPalette == pal
                        val palTitle = when (pal) {
                            SakeenahPalette.SAPPHIRE_GOLD -> when (currentLanguage) {
                                AppLanguage.ARABIC -> "ياقوت وذهب"
                                AppLanguage.ENGLISH -> "Sapphire & Gold"
                                AppLanguage.TURKISH -> "Safir & Altın"
                            }
                            SakeenahPalette.TWILIGHT_AMETHYST -> when (currentLanguage) {
                                AppLanguage.ARABIC -> "شفق بنفسجي"
                                AppLanguage.ENGLISH -> "Twilight Amethyst"
                                AppLanguage.TURKISH -> "Ametist Şafak"
                            }
                            SakeenahPalette.OBSIDIAN_BRONZE -> when (currentLanguage) {
                                AppLanguage.ARABIC -> "أوبسيديان وبرونز"
                                AppLanguage.ENGLISH -> "Obsidian & Bronze"
                                AppLanguage.TURKISH -> "Obsidyen & Bronz"
                            }
                            SakeenahPalette.ARCTIC_SILVER -> when (currentLanguage) {
                                AppLanguage.ARABIC -> "فجر قطبي"
                                AppLanguage.ENGLISH -> "Arctic Silver"
                                AppLanguage.TURKISH -> "Kutup Gümüş"
                            }
                        }
                        LiquidGlassCard(
                            isGoldAccented = isSelected,
                            onClick = { viewModel.setColorPalette(pal) },
                            contentPadding = 12.dp,
                            modifier = Modifier.testTag("palette_${pal.id}")
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Box(
                                    modifier = Modifier
                                        .size(22.dp)
                                        .clip(CircleShape)
                                        .background(pal.previewPrimary)
                                        .border(1.5.dp, pal.previewSecondary, CircleShape)
                                )
                                Box(
                                    modifier = Modifier
                                        .size(14.dp)
                                        .clip(CircleShape)
                                        .background(pal.previewSecondary)
                                )
                                Text(
                                    text = palTitle,
                                    style = MaterialTheme.typography.labelLarge,
                                    color = if (isSelected) glass.accentGold else glass.textPrimary,
                                    fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                                )
                            }
                        }
                    }
                }
            }
        }

        // Design & Surface Style Selector
        item {
            LiquidGlassCard {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Rounded.Style, contentDescription = null, tint = glass.accentCelestial)
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = strings.designStyleLabel,
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary,
                        fontWeight = FontWeight.Bold
                    )
                }
                Spacer(Modifier.height(10.dp))
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    SakeenahDesignStyle.entries.forEach { style ->
                        val styleLabel = when (style) {
                            SakeenahDesignStyle.LIQUID_GLASS -> when (currentLanguage) {
                                AppLanguage.ARABIC -> "زجاج سائل"
                                AppLanguage.ENGLISH -> "Liquid Glass"
                                AppLanguage.TURKISH -> "Sıvı Cam"
                            }
                            SakeenahDesignStyle.MINIMAL_CALM -> when (currentLanguage) {
                                AppLanguage.ARABIC -> "بسيط هادئ"
                                AppLanguage.ENGLISH -> "Minimal Calm"
                                AppLanguage.TURKISH -> "Sakin Minimal"
                            }
                            SakeenahDesignStyle.ROYAL_ELEVATED -> when (currentLanguage) {
                                AppLanguage.ARABIC -> "إطار ملكي"
                                AppLanguage.ENGLISH -> "Royal Framed"
                                AppLanguage.TURKISH -> "Kraliyet Çerçeve"
                            }
                        }
                        LiquidGlassPill(
                            text = styleLabel,
                            selected = localPrefs.designStyle == style,
                            onClick = { viewModel.setDesignStyle(style) },
                            modifier = Modifier.testTag("style_${style.id}")
                        )
                    }
                }
            }
        }

        // Quran Font Choice
        item {
            LiquidGlassCard {
                Text(
                    text = strings.quranFontLabel,
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.textPrimary,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    LiquidGlassPill(
                        text = "Amiri (عثماني)",
                        selected = localPrefs.quranFont == QuranFontChoice.AMIRI,
                        onClick = { viewModel.setQuranFont(QuranFontChoice.AMIRI) }
                    )
                    LiquidGlassPill(
                        text = "IBM Plex Arabic",
                        selected = localPrefs.quranFont == QuranFontChoice.IBM_PLEX,
                        onClick = { viewModel.setQuranFont(QuranFontChoice.IBM_PLEX) }
                    )
                }
            }
        }

        // Home Bento Card Customization
        item {
            LiquidGlassCard {
                Text(
                    text = strings.customizeHomeLabel,
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.textPrimary,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(8.dp))
                val toggles = listOf(
                    Triple("verse", strings.verseOfTheDay, localPrefs.showHomeVerseCard),
                    Triple("wird", strings.quranWird, localPrefs.showHomeWirdCard),
                    Triple("adhkar", strings.suitableAdhkar, localPrefs.showHomeAdhkarCard),
                    Triple("habits", strings.dailyWorship, localPrefs.showHomeHabitsCard)
                )
                toggles.forEach { (key, label, checked) ->
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(label, style = MaterialTheme.typography.bodyLarge, color = glass.textSecondary)
                        Switch(
                            checked = checked,
                            onCheckedChange = { viewModel.setHomeCardVisibility(key, it) },
                            colors = SwitchDefaults.colors(checkedThumbColor = GoldLuminous)
                        )
                    }
                }
            }
        }

        // Notifications & Daily Goal
        item {
            LiquidGlassCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = strings.notificationsLabel,
                        style = MaterialTheme.typography.titleMedium,
                        color = glass.textPrimary,
                        fontWeight = FontWeight.Bold
                    )
                    Switch(
                        checked = profile.notificationsEnabled,
                        onCheckedChange = { enable ->
                            if (enable && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                val granted = ContextCompat.checkSelfPermission(
                                    context,
                                    Manifest.permission.POST_NOTIFICATIONS
                                ) == PackageManager.PERMISSION_GRANTED
                                if (!granted) {
                                    notifLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
                                    return@Switch
                                }
                            }
                            viewModel.updateNotificationsEnabled(enable)
                            val schedule = viewModel.computeSchedule(profile)
                            PrayerReminderScheduler.scheduleDailyReminders(context, schedule, currentLanguage, enable)
                        },
                        colors = SwitchDefaults.colors(checkedThumbColor = GoldLuminous)
                    )
                }
                Spacer(Modifier.height(8.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "${strings.quranWird}: ${profile.dailyQuranGoalPages}",
                        style = MaterialTheme.typography.bodyLarge,
                        color = glass.textSecondary
                    )
                    Row {
                        IconButton(onClick = { viewModel.updateDailyQuranGoal((profile.dailyQuranGoalPages - 1).toInt()) }) {
                            Icon(Icons.Rounded.Remove, contentDescription = "Decrease goal")
                        }
                        IconButton(onClick = { viewModel.updateDailyQuranGoal((profile.dailyQuranGoalPages + 1).toInt()) }) {
                            Icon(Icons.Rounded.Add, contentDescription = "Increase goal", tint = glass.accentGold)
                        }
                    }
                }
                Spacer(Modifier.height(10.dp))
                val hasNotifPerm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    ContextCompat.checkSelfPermission(
                        context,
                        Manifest.permission.POST_NOTIFICATIONS
                    ) == PackageManager.PERMISSION_GRANTED
                } else {
                    true
                }
                val hasLocPerm = ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                ) == PackageManager.PERMISSION_GRANTED
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    StatusBadge(
                        label = when (currentLanguage) {
                            AppLanguage.ARABIC -> if (hasNotifPerm) "الإشعارات: مفعّلة" else "الإشعارات: بانتظار الإذن"
                            AppLanguage.ENGLISH -> if (hasNotifPerm) "Notifications: Ready" else "Notifications: Pending"
                            AppLanguage.TURKISH -> if (hasNotifPerm) "Bildirimler: Hazır" else "Bildirimler: İzin Bekliyor"
                        },
                        accentColor = if (hasNotifPerm) CelestialSky else glass.accentGold
                    )
                    StatusBadge(
                        label = when (currentLanguage) {
                            AppLanguage.ARABIC -> if (hasLocPerm) "الموقع: تلقائي" else "الموقع: يدوي (آمن)"
                            AppLanguage.ENGLISH -> if (hasLocPerm) "Location: Auto" else "Location: Manual"
                            AppLanguage.TURKISH -> if (hasLocPerm) "Konum: Otomatik" else "Konum: Manuel"
                        },
                        accentColor = if (hasLocPerm) CelestialSky else glass.textSecondary
                    )
                    StatusBadge(
                        label = when (currentLanguage) {
                            AppLanguage.ARABIC -> "التلاوة بالخلفية: جاهزة"
                            AppLanguage.ENGLISH -> "Background Audio: Ready"
                            AppLanguage.TURKISH -> "Arka Plan Ses: Hazır"
                        },
                        accentColor = CelestialSky
                    )
                }
            }
            Spacer(Modifier.height(84.dp))
        }
    }
}
