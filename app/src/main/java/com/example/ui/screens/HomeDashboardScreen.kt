package com.example.ui.screens

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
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
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Explore
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.MenuBook
import androidx.compose.material.icons.rounded.Mosque
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.RadioButtonUnchecked
import androidx.compose.material.icons.rounded.School
import androidx.compose.material.icons.rounded.SelfImprovement
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.WbSunny
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.R
import com.example.core.astro.PrayerCalculator
import com.example.core.astro.PrayerKey
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.local.SakeenahSeedCorpus
import com.example.data.model.UserProfile
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.AmiriFontFamily
import com.example.ui.theme.EmeraldBright
import com.example.ui.theme.EmeraldVoid
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeDashboardScreen(
    viewModel: SakeenahViewModel,
    onNavigateRoute: (String) -> Unit,
    onOpenSurah: (Int) -> Unit
) {
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current
    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val localPrefs by viewModel.localUiPrefs.collectAsStateWithLifecycle()
    val habitLogsState by viewModel.habitLogsState.collectAsStateWithLifecycle()
    val adhkar by viewModel.adhkarState.collectAsStateWithLifecycle()
    val audioState by viewModel.audioState.collectAsStateWithLifecycle()
    val tickMinutes by viewModel.currentTickMinutes.collectAsStateWithLifecycle()

    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val language = AppLanguage.fromCode(profile.language)
    val schedule = remember(profile.latitude, profile.longitude, profile.calculationMethod, tickMinutes / 60) {
        viewModel.computeSchedule(profile)
    }
    val nextPrayer = remember(schedule, tickMinutes) {
        PrayerCalculator.nextPrayer(schedule, tickMinutes)
    }
    val calendar = remember(tickMinutes) { Calendar.getInstance() }
    val hour = calendar.get(Calendar.HOUR_OF_DAY)
    val greeting = PrayerCalculator.currentTimeGreeting(language, hour)
    val hijriDate = PrayerCalculator.formatHijriDate(language, calendar)
    val gregorianDate = remember(language) {
        val locale = when (language) {
            AppLanguage.ARABIC -> Locale("ar")
            AppLanguage.ENGLISH -> Locale.ENGLISH
            AppLanguage.TURKISH -> Locale("tr")
        }
        SimpleDateFormat("EEEE, d MMM yyyy", locale).format(Date())
    }

    val todayHabit = viewModel.todayHabitLogOrDefault()
    val allLogs = (habitLogsState as? ResourceState.Success)?.data.orEmpty()
    val completedPrayersToday = listOf(
        todayHabit.fajrDone,
        todayHabit.dhuhrDone,
        todayHabit.asrDone,
        todayHabit.maghribDone,
        todayHabit.ishaDone
    ).count { it }

    // Daily rotating verified Ayah
    val dailyAyah = remember(calendar.get(Calendar.DAY_OF_YEAR)) {
        val pool = SakeenahSeedCorpus.coreVerifiedAyahs
        pool[calendar.get(Calendar.DAY_OF_YEAR) % pool.size]
    }
    var showDailyTafsirSheet by remember { mutableStateOf(false) }

    // Time-appropriate Dhikr
    val timeDhikrCategory = when {
        hour in 4..11 -> "MORNING"
        hour in 12..19 -> "EVENING"
        else -> "SLEEP"
    }
    val featuredDhikr = remember(adhkar, timeDhikrCategory) {
        adhkar.firstOrNull { it.category == timeDhikrCategory } ?: adhkar.firstOrNull()
    }

    val faithReminderText = remember(language, hour) {
        when (language) {
            AppLanguage.ARABIC -> "«أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ» — رواه البخاري ومسلم"
            AppLanguage.ENGLISH -> "“The most beloved deeds to Allah are those done consistently, even if small.” — Sahih al-Bukhari & Muslim"
            AppLanguage.TURKISH -> "“Allah'a en sevimli amel, az da olsa devamlı olanıdır.” — Buhârî ve Müslim"
        }
    }

    if (showDailyTafsirSheet) {
        ModalBottomSheet(
            onDismissRequest = { showDailyTafsirSheet = false },
            containerColor = glass.glassElevated
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(24.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text(
                    text = "${strings.tafsir} (${dailyAyah.surahNumber}:${dailyAyah.ayahNumber})",
                    style = MaterialTheme.typography.titleLarge,
                    color = glass.accentGold,
                    fontWeight = FontWeight.Bold
                )
                Text(
                    text = dailyAyah.uthmaniText,
                    fontFamily = AmiriFontFamily,
                    fontSize = 24.sp,
                    lineHeight = 40.sp,
                    color = glass.textPrimary
                )
                Text(
                    text = dailyAyah.tafsirAr,
                    style = MaterialTheme.typography.bodyLarge,
                    color = glass.textSecondary
                )
                Text(
                    text = if (language == AppLanguage.TURKISH) dailyAyah.translationTr else dailyAyah.translationEn,
                    style = MaterialTheme.typography.bodyMedium,
                    color = glass.textMuted
                )
                Spacer(Modifier.height(12.dp))
            }
        }
    }

    BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
        val isWide = maxWidth >= 680.dp

        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            // 1. Greeting + Dates Header
            item {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = "$greeting، ${profile.displayName}",
                            style = MaterialTheme.typography.headlineMedium,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Spacer(Modifier.height(4.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(
                                imageVector = Icons.Rounded.CalendarMonth,
                                contentDescription = null,
                                tint = glass.accentGold,
                                modifier = Modifier.size(16.dp)
                            )
                            Spacer(Modifier.width(6.dp))
                            Text(
                                text = "$hijriDate  •  $gregorianDate",
                                style = MaterialTheme.typography.bodyMedium,
                                color = glass.textSecondary
                            )
                        }
                    }

                    IconButton(
                        onClick = { onNavigateRoute("settings") },
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("home_settings_button")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Settings,
                            contentDescription = strings.navSettings,
                            tint = glass.accentGold
                        )
                    }
                }
            }

            // 2. Hero Next Prayer & Daily Prayer Strip (Liquid Glass + Sanctuary Art)
            item {
                LiquidGlassCard(
                    isGoldAccented = true,
                    contentPadding = 0.dp,
                    onClick = { onNavigateRoute("prayer") },
                    modifier = Modifier.testTag("home_next_prayer_card")
                ) {
                    Box(modifier = Modifier.fillMaxWidth()) {
                        Image(
                            painter = painterResource(id = R.drawable.img_hero_sanctuary),
                            contentDescription = null,
                            modifier = Modifier
                                .matchParentSize(),
                            contentScale = ContentScale.Crop,
                            alpha = if (glass.isDark) 0.34f else 0.16f
                        )
                        Box(
                            modifier = Modifier
                                .matchParentSize()
                                .background(
                                    Brush.verticalGradient(
                                        listOf(
                                            Color.Transparent,
                                            glass.backgroundStart.copy(alpha = if (glass.isDark) 0.72f else 0.35f)
                                        )
                                    )
                                )
                        )

                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(18.dp),
                            verticalArrangement = Arrangement.spacedBy(14.dp)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column {
                                    Text(
                                        text = strings.nextPrayerLabel,
                                        style = MaterialTheme.typography.labelLarge,
                                        color = glass.accentGold
                                    )
                                    Text(
                                        text = prayerLocalizedName(nextPrayer.key, strings),
                                        style = MaterialTheme.typography.displayMedium,
                                        color = glass.textPrimary,
                                        fontWeight = FontWeight.Bold
                                    )
                                    Text(
                                        text = "${strings.timeRemaining}: ${PrayerCalculator.formatRemaining(nextPrayer.remainingMinutes, language)}",
                                        style = MaterialTheme.typography.bodyMedium,
                                        color = glass.accentEmerald,
                                        fontWeight = FontWeight.SemiBold
                                    )
                                }

                                Column(horizontalAlignment = Alignment.End) {
                                    StatusBadge(
                                        label = profile.cityName,
                                        accentColor = glass.accentGold
                                    )
                                    Spacer(Modifier.height(6.dp))
                                    Text(
                                        text = PrayerCalculator.formatMinutes(nextPrayer.targetMinutesTodayOrTomorrow),
                                        style = MaterialTheme.typography.headlineLarge,
                                        color = glass.textPrimary,
                                        fontWeight = FontWeight.Bold
                                    )
                                }
                            }

                            // 5 Daily Prayers Strip
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                val items = listOf(
                                    PrayerKey.FAJR to schedule.fajrMinutes,
                                    PrayerKey.DHUHR to schedule.dhuhrMinutes,
                                    PrayerKey.ASR to schedule.asrMinutes,
                                    PrayerKey.MAGHRIB to schedule.maghribMinutes,
                                    PrayerKey.ISHA to schedule.ishaMinutes
                                )
                                items.forEach { (key, mins) ->
                                    val isNext = key == nextPrayer.key
                                    Column(
                                        horizontalAlignment = Alignment.CenterHorizontally,
                                        modifier = Modifier
                                            .clip(RoundedCornerShape(12.dp))
                                            .background(
                                                if (isNext) glass.accentGold.copy(alpha = 0.22f)
                                                else Color.Transparent
                                            )
                                            .padding(horizontal = 8.dp, vertical = 6.dp)
                                    ) {
                                        Text(
                                            text = prayerLocalizedName(key, strings),
                                            style = MaterialTheme.typography.labelSmall,
                                            color = if (isNext) glass.accentGold else glass.textSecondary
                                        )
                                        Text(
                                            text = PrayerCalculator.formatMinutes(mins),
                                            style = MaterialTheme.typography.labelMedium,
                                            color = if (isNext) glass.textPrimary else glass.textSecondary,
                                            fontWeight = if (isNext) FontWeight.Bold else FontWeight.Medium
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 3. Bento Grid: Verse of the Day + Quran Wird
            if (localPrefs.showHomeVerseCard || localPrefs.showHomeWirdCard) {
                item {
                    BentoRowOrColumn(isWide = isWide) { colModifier ->
                        if (localPrefs.showHomeVerseCard) {
                            LiquidGlassCard(
                                modifier = colModifier,
                                contentPadding = 16.dp
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    StatusBadge(strings.verseOfTheDay, glass.accentGold)
                                    Text(
                                        text = "${dailyAyah.surahNumber}:${dailyAyah.ayahNumber}",
                                        style = MaterialTheme.typography.labelMedium,
                                        color = glass.textMuted
                                    )
                                }
                                Spacer(Modifier.height(10.dp))
                                Text(
                                    text = dailyAyah.uthmaniText,
                                    fontFamily = AmiriFontFamily,
                                    fontSize = 21.sp,
                                    lineHeight = 36.sp,
                                    color = glass.textPrimary
                                )
                                Spacer(Modifier.height(10.dp))
                                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    val isThisPlaying = audioState.isPlaying &&
                                        audioState.activeSurahNumber == dailyAyah.surahNumber &&
                                        audioState.activeAyahNumber == dailyAyah.ayahNumber
                                    LiquidGlassPill(
                                        text = strings.listen,
                                        icon = if (isThisPlaying) Icons.Rounded.Pause else Icons.Rounded.PlayArrow,
                                        selected = isThisPlaying,
                                        onClick = {
                                            if (isThisPlaying) viewModel.toggleAudioPlayPause()
                                            else viewModel.playAyah(dailyAyah.surahNumber, dailyAyah)
                                        }
                                    )
                                    LiquidGlassPill(
                                        text = strings.tafsir,
                                        icon = Icons.Rounded.MenuBook,
                                        onClick = { showDailyTafsirSheet = true }
                                    )
                                }
                            }
                        }

                        if (localPrefs.showHomeWirdCard) {
                            val goal = profile.dailyQuranGoalPages.coerceAtLeast(1L)
                            val progress = (todayHabit.quranPagesRead.toFloat() / goal.toFloat()).coerceIn(0f, 1f)
                            LiquidGlassCard(
                                modifier = colModifier,
                                contentPadding = 16.dp,
                                onClick = { onOpenSurah(profile.lastReadSurah.toInt().coerceIn(1, 114)) }
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text(
                                        text = strings.quranWird,
                                        style = MaterialTheme.typography.titleMedium,
                                        color = glass.textPrimary,
                                        fontWeight = FontWeight.Bold
                                    )
                                    StatusBadge(
                                        label = "${todayHabit.quranPagesRead} / $goal",
                                        accentColor = EmeraldBright
                                    )
                                }
                                Spacer(Modifier.height(10.dp))
                                LinearProgressIndicator(
                                    progress = { progress },
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .height(8.dp)
                                        .clip(RoundedCornerShape(50)),
                                    color = glass.accentGold,
                                    trackColor = glass.glassBorder
                                )
                                Spacer(Modifier.height(10.dp))
                                Text(
                                    text = "${todayHabit.quranPagesRead} ${strings.pagesOf} $goal",
                                    style = MaterialTheme.typography.bodyMedium,
                                    color = glass.textSecondary
                                )
                                Spacer(Modifier.height(10.dp))
                                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    LiquidGlassPill(
                                        text = "+1",
                                        onClick = { viewModel.addQuranPagesReadToday(1) }
                                    )
                                    LiquidGlassPill(
                                        text = strings.resumeLastRead,
                                        selected = true,
                                        onClick = { onOpenSurah(profile.lastReadSurah.toInt().coerceIn(1, 114)) }
                                    )
                                }
                            }
                        }
                    }
                }
            }

            // 4. Bento Grid: Time-Appropriate Adhkar + Daily Worship & Stats
            if (localPrefs.showHomeAdhkarCard || localPrefs.showHomeHabitsCard) {
                item {
                    BentoRowOrColumn(isWide = isWide) { colModifier ->
                        if (localPrefs.showHomeAdhkarCard && featuredDhikr != null) {
                            LiquidGlassCard(
                                modifier = colModifier,
                                onClick = { onNavigateRoute("adhkar") }
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text(
                                        text = strings.suitableAdhkar,
                                        style = MaterialTheme.typography.titleMedium,
                                        color = glass.textPrimary,
                                        fontWeight = FontWeight.Bold
                                    )
                                    Icon(
                                        imageVector = Icons.Rounded.WbSunny,
                                        contentDescription = null,
                                        tint = glass.accentGold,
                                        modifier = Modifier.size(20.dp)
                                    )
                                }
                                Spacer(Modifier.height(8.dp))
                                Text(
                                    text = featuredDhikr.arabicText,
                                    fontFamily = AmiriFontFamily,
                                    fontSize = 18.sp,
                                    lineHeight = 30.sp,
                                    color = glass.textPrimary,
                                    maxLines = 3,
                                    overflow = TextOverflow.Ellipsis
                                )
                                Spacer(Modifier.height(6.dp))
                                Text(
                                    text = featuredDhikr.sourceCitation,
                                    style = MaterialTheme.typography.labelMedium,
                                    color = glass.accentGold
                                )
                            }
                        }

                        if (localPrefs.showHomeHabitsCard) {
                            LiquidGlassCard(
                                modifier = colModifier,
                                onClick = { onNavigateRoute("habits") }
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text(
                                        text = strings.dailyWorship,
                                        style = MaterialTheme.typography.titleMedium,
                                        color = glass.textPrimary,
                                        fontWeight = FontWeight.Bold
                                    )
                                    StatusBadge(
                                        label = "$completedPrayersToday/5 • ${allLogs.size}d",
                                        accentColor = glass.accentGold
                                    )
                                }
                                Spacer(Modifier.height(10.dp))
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    val checks = listOf(
                                        Triple(PrayerKey.FAJR, strings.fajr, todayHabit.fajrDone),
                                        Triple(PrayerKey.DHUHR, strings.dhuhr, todayHabit.dhuhrDone),
                                        Triple(PrayerKey.ASR, strings.asr, todayHabit.asrDone),
                                        Triple(PrayerKey.MAGHRIB, strings.maghrib, todayHabit.maghribDone),
                                        Triple(PrayerKey.ISHA, strings.isha, todayHabit.ishaDone)
                                    )
                                    checks.forEach { (key, label, done) ->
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
                                                tint = if (done) EmeraldBright else glass.textMuted,
                                                modifier = Modifier.size(22.dp)
                                            )
                                            Spacer(Modifier.height(3.dp))
                                            Text(
                                                text = label,
                                                style = MaterialTheme.typography.labelSmall,
                                                color = if (done) glass.textPrimary else glass.textMuted
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 5. Spiritual Reminder Card
            item {
                LiquidGlassCard {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = Modifier
                                .size(38.dp)
                                .clip(CircleShape)
                                .background(glass.accentGold.copy(alpha = 0.16f)),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Favorite,
                                contentDescription = null,
                                tint = glass.accentGold,
                                modifier = Modifier.size(20.dp)
                            )
                        }
                        Spacer(Modifier.width(12.dp))
                        Column {
                            Text(
                                text = strings.faithReminder,
                                style = MaterialTheme.typography.labelLarge,
                                color = glass.accentGold
                            )
                            Text(
                                text = faithReminderText,
                                style = MaterialTheme.typography.bodyMedium,
                                color = glass.textPrimary
                            )
                        }
                    }
                }
            }

            // 6. Quick Access Bento Hub (all sections immediately reachable)
            item {
                BentoSectionHeader(title = strings.quickAccess)
                Spacer(Modifier.height(10.dp))
                val tiles = listOf(
                    Triple(strings.navQuran, Icons.Rounded.MenuBook, "quran"),
                    Triple(strings.qiblaDirection, Icons.Rounded.Explore, "prayer"),
                    Triple(strings.tasbihTitle, Icons.Rounded.SelfImprovement, "adhkar"),
                    Triple(strings.navKnowledge, Icons.Rounded.School, "knowledge"),
                    Triple(strings.navAssistant, Icons.Rounded.AutoAwesome, "assistant"),
                    Triple(strings.navHabits, Icons.Rounded.Mosque, "habits")
                )
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    tiles.chunked(if (isWide) 3 else 2).forEach { rowTiles ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            rowTiles.forEach { (label, icon, route) ->
                                QuickAccessBentoTile(
                                    label = label,
                                    icon = icon,
                                    onClick = { onNavigateRoute(route) },
                                    modifier = Modifier
                                        .weight(1f)
                                        .testTag("quick_tile_$route")
                                )
                            }
                        }
                    }
                }
                Spacer(Modifier.height(84.dp))
            }
        }
    }
}

@Composable
private fun BentoRowOrColumn(
    isWide: Boolean,
    content: @Composable (Modifier) -> Unit
) {
    if (isWide) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            content(Modifier.weight(1f))
        }
    } else {
        Column(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            content(Modifier.fillMaxWidth())
        }
    }
}

@Composable
private fun QuickAccessBentoTile(
    label: String,
    icon: ImageVector,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val glass = LocalSakeenahGlass.current
    LiquidGlassCard(
        modifier = modifier,
        contentPadding = 14.dp,
        onClick = onClick
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(36.dp)
                    .clip(RoundedCornerShape(11.dp))
                    .background(glass.accentGold.copy(alpha = 0.16f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = label,
                    tint = glass.accentGold,
                    modifier = Modifier.size(20.dp)
                )
            }
            Text(
                text = label,
                style = MaterialTheme.typography.titleMedium,
                color = glass.textPrimary,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}

fun prayerLocalizedName(key: PrayerKey, strings: com.example.core.i18n.SakeenahStrings): String =
    when (key) {
        PrayerKey.FAJR -> strings.fajr
        PrayerKey.SUNRISE -> strings.sunrise
        PrayerKey.DHUHR -> strings.dhuhr
        PrayerKey.ASR -> strings.asr
        PrayerKey.MAGHRIB -> strings.maghrib
        PrayerKey.ISHA -> strings.isha
    }
