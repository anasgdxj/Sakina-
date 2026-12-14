package com.example.ui.screens

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.Logout
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.RadioButtonUnchecked
import androidx.compose.material.icons.rounded.Remove
import androidx.compose.material.icons.rounded.Spa
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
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
import com.example.core.astro.PrayerKey
import com.example.core.firebase.signOutUser
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.model.UserProfile
import com.example.notifications.PrayerReminderScheduler
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.EmeraldBright
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.QuranFontChoice
import com.example.ui.theme.SemanticError
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

@Composable
fun HabitsScreen(
    viewModel: SakeenahViewModel
) {
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current

    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val habitLogsState by viewModel.habitLogsState.collectAsStateWithLifecycle()
    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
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
                        color = EmeraldBright,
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
                                tint = if (done) EmeraldBright else glass.textMuted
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
                                            score >= 5 -> EmeraldBright.copy(alpha = 0.85f)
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
                                accentColor = if (unlocked) EmeraldBright else glass.textMuted
                            )
                        }
                    }
                }
            }
        }

        item { Spacer(Modifier.height(84.dp)) }
    }
}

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

    val notifLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission()
    ) { granted ->
        viewModel.updateNotificationsEnabled(granted)
        val schedule = viewModel.computeSchedule(profile)
        PrayerReminderScheduler.scheduleDailyReminders(
            context = context,
            schedule = schedule,
            language = currentLanguage,
            enabled = granted,
            latitude = profile.latitude,
            longitude = profile.longitude,
            calculationMethodId = profile.calculationMethod
        )
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item { BentoSectionHeader(title = strings.settingsTitle) }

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

        // Theme Mode
        item {
            LiquidGlassCard {
                Text(
                    text = strings.appearanceLabel,
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.textPrimary,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    listOf(
                        "dark" to strings.darkMode,
                        "light" to strings.lightMode,
                        "system" to strings.systemMode
                    ).forEach { (mode, label) ->
                        LiquidGlassPill(
                            text = label,
                            selected = profile.themeMode == mode,
                            onClick = { viewModel.updateThemeMode(mode) },
                            modifier = Modifier.testTag("theme_$mode")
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
                            PrayerReminderScheduler.scheduleDailyReminders(
                                context = context,
                                schedule = schedule,
                                language = currentLanguage,
                                enabled = enable,
                                latitude = profile.latitude,
                                longitude = profile.longitude,
                                calculationMethodId = profile.calculationMethod
                            )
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
            }
        }

        item { AppUpdateSettingsSection(language = currentLanguage) }

        // Account & Sign Out
        item {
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
                shape = RoundedCornerShape(18.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .height(52.dp)
                    .testTag("sign_out_button")
            ) {
                Icon(Icons.AutoMirrored.Rounded.Logout, contentDescription = null)
                Spacer(Modifier.width(8.dp))
                Text(strings.signOut, fontWeight = FontWeight.Bold)
            }
            Spacer(Modifier.height(84.dp))
        }
    }
}
