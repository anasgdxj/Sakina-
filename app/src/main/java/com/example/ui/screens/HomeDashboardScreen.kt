package com.example.ui.screens

import android.content.Intent
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.MenuBook
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.Bedtime
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.CloudDone
import androidx.compose.material.icons.rounded.CloudOff
import androidx.compose.material.icons.rounded.Explore
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.Mosque
import androidx.compose.material.icons.rounded.NightsStay
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.RadioButtonUnchecked
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.School
import androidx.compose.material.icons.rounded.SelfImprovement
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material.icons.rounded.Today
import androidx.compose.material.icons.rounded.WbSunny
import androidx.compose.material3.CircularProgressIndicator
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
import androidx.compose.runtime.mutableIntStateOf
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.R
import com.example.audio.AudioPlaybackState
import com.example.core.astro.CalculationMethod
import com.example.core.astro.DailyPrayerSchedule
import com.example.core.astro.NextPrayerInfo
import com.example.core.astro.PrayerCalculator
import com.example.core.astro.PrayerKey
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.local.AyahEntity
import com.example.data.local.DhikrEntity
import com.example.data.local.LocalUiPrefs
import com.example.data.local.SakeenahSeedCorpus
import com.example.data.local.SakeenahSeedSurahs
import com.example.data.local.SurahEntity
import com.example.data.model.HabitLog
import com.example.data.model.UserProfile
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.AmiriFontFamily
import com.example.ui.theme.CelestialSky
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

@Composable
fun HomeDashboardScreen(
    viewModel: SakeenahViewModel,
    onNavigateRoute: (String) -> Unit,
    onOpenSurah: (Int) -> Unit
) {
    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val localPrefs by viewModel.localUiPrefs.collectAsStateWithLifecycle()
    val habitLogsState by viewModel.habitLogsState.collectAsStateWithLifecycle()
    val adhkar by viewModel.adhkarState.collectAsStateWithLifecycle()
    val surahs by viewModel.surahsState.collectAsStateWithLifecycle()
    val audioState by viewModel.audioState.collectAsStateWithLifecycle()
    val tickMinutes by viewModel.currentTickMinutes.collectAsStateWithLifecycle()

    val profile = (profileState as? ResourceState.Success)?.data ?: localPrefs.toGuestUserProfile()
    val schedule = remember(
        profile.latitude,
        profile.longitude,
        profile.calculationMethod,
        tickMinutes / 60
    ) {
        viewModel.computeSchedule(profile)
    }
    val nextPrayer = remember(schedule, tickMinutes) {
        PrayerCalculator.nextPrayer(schedule, tickMinutes)
    }
    val calendar = remember(tickMinutes) { Calendar.getInstance() }
    val todayHabit = viewModel.todayHabitLogOrDefault()
    val allLogs = (habitLogsState as? ResourceState.Success)?.data.orEmpty()

    HomeDashboardContent(
        profile = profile,
        isSignedIn = viewModel.isSignedIn,
        localPrefs = localPrefs,
        schedule = schedule,
        nextPrayer = nextPrayer,
        tickMinutes = tickMinutes,
        calendar = calendar,
        todayHabit = todayHabit,
        activeDaysCount = allLogs.size,
        adhkarList = adhkar.ifEmpty { SakeenahSeedCorpus.verifiedAdhkar },
        surahsList = surahs.ifEmpty { SakeenahSeedSurahs.all114Surahs },
        audioState = audioState,
        onNavigateRoute = onNavigateRoute,
        onOpenSurah = onOpenSurah,
        onTogglePrayer = viewModel::toggleTodayPrayer,
        onAddQuranPage = { viewModel.addQuranPagesReadToday(1) },
        onPlayAyah = { ayah -> viewModel.playAyah(ayah.surahNumber, ayah) },
        onToggleAudio = viewModel::toggleAudioPlayPause
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeDashboardContent(
    profile: UserProfile,
    isSignedIn: Boolean = false,
    localPrefs: LocalUiPrefs,
    schedule: DailyPrayerSchedule,
    nextPrayer: NextPrayerInfo,
    tickMinutes: Int,
    calendar: Calendar,
    todayHabit: HabitLog,
    activeDaysCount: Int,
    adhkarList: List<DhikrEntity>,
    surahsList: List<SurahEntity>,
    audioState: AudioPlaybackState,
    onNavigateRoute: (String) -> Unit,
    onOpenSurah: (Int) -> Unit,
    onTogglePrayer: (PrayerKey) -> Unit,
    onAddQuranPage: () -> Unit,
    onPlayAyah: (AyahEntity) -> Unit,
    onToggleAudio: () -> Unit
) {
    val context = LocalContext.current
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current
    val language = AppLanguage.fromCode(profile.language)

    val hour = calendar.get(Calendar.HOUR_OF_DAY)
    val greeting = PrayerCalculator.currentTimeGreeting(language, hour)
    val hijriDate = remember(language, calendar.get(Calendar.DAY_OF_YEAR)) {
        PrayerCalculator.formatHijriDate(language, calendar)
    }
    val gregorianDate = remember(language, calendar.get(Calendar.DAY_OF_YEAR)) {
        val locale = when (language) {
            AppLanguage.ARABIC -> Locale.forLanguageTag("ar")
            AppLanguage.ENGLISH -> Locale.ENGLISH
            AppLanguage.TURKISH -> Locale.forLanguageTag("tr")
        }
        SimpleDateFormat("EEE, d MMM yyyy", locale).format(calendar.time)
    }
    val isFriday = remember(calendar.get(Calendar.DAY_OF_WEEK)) {
        PrayerCalculator.isFriday(calendar)
    }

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
    val dailySurah = remember(surahsList, dailyAyah.surahNumber) {
        surahsList.firstOrNull { it.number == dailyAyah.surahNumber }
    }
    val dailySurahName = when (language) {
        AppLanguage.ARABIC -> dailySurah?.nameAr.orEmpty()
        AppLanguage.ENGLISH -> dailySurah?.nameEn.orEmpty()
        AppLanguage.TURKISH -> dailySurah?.nameTr.orEmpty()
    }
    var showDailyTafsirSheet by remember { mutableStateOf(false) }

    // Time-appropriate Adhkar selection + quick rotation index
    val timeSlot = remember(hour) {
        when (hour) {
            in 4..11 -> TimeAdhkarSlot.MORNING
            in 12..19 -> TimeAdhkarSlot.EVENING
            else -> TimeAdhkarSlot.SLEEP
        }
    }
    val timeMatchedAdhkar = remember(adhkarList, timeSlot) {
        adhkarList.filter { it.category == timeSlot.category }.ifEmpty { adhkarList }
    }
    var dhikrCycleIndex by remember(timeSlot) { mutableIntStateOf(0) }
    val featuredDhikr = timeMatchedAdhkar.getOrNull(
        dhikrCycleIndex % timeMatchedAdhkar.size.coerceAtLeast(1)
    )

    val faithReminderText = remember(language) {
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
                    .verticalScroll(rememberScrollState())
                    .navigationBarsPadding()
                    .padding(horizontal = 24.dp, vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "${strings.tafsir} • $dailySurahName (${dailyAyah.surahNumber}:${dailyAyah.ayahNumber})",
                        style = MaterialTheme.typography.titleLarge,
                        color = glass.accentGold,
                        fontWeight = FontWeight.Bold
                    )
                    StatusBadge(label = strings.uthmaniVerifiedNote.take(22), accentColor = CelestialSky)
                }
                Text(
                    text = dailyAyah.uthmaniText,
                    fontFamily = AmiriFontFamily,
                    fontSize = 24.sp,
                    lineHeight = 42.sp,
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
                Spacer(Modifier.height(16.dp))
            }
        }
    }

    BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
        val isWide = maxWidth >= 680.dp

        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .testTag("home_bento_list"),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            // 1. Dynamic Time-of-Day Greeting + Sync Mode Pill + Settings
            item {
                val comma = if (language == AppLanguage.ARABIC) "، " else ", "
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("home_header"),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = "$greeting$comma${profile.displayName}",
                            style = MaterialTheme.typography.headlineMedium,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Icon(
                                imageVector = if (isSignedIn) Icons.Rounded.CloudDone else Icons.Rounded.CloudOff,
                                contentDescription = null,
                                tint = if (isSignedIn) glass.accentCelestial else glass.textMuted,
                                modifier = Modifier.size(14.dp)
                            )
                            Text(
                                text = if (isSignedIn) {
                                    strings.tagline
                                } else {
                                    when (language) {
                                        AppLanguage.ARABIC -> "الوضع المحلي المباشر • مزامنة اختيارية"
                                        AppLanguage.ENGLISH -> "Local Mode • Optional Sync"
                                        AppLanguage.TURKISH -> "Yerel Mod • İsteğe Bağlı Eşitleme"
                                    }
                                },
                                style = MaterialTheme.typography.bodyMedium,
                                color = glass.textSecondary,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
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

            // Dynamic Friday Priority Banner when it is Friday
            if (isFriday && localPrefs.fridayReminderEnabled) {
                item {
                    LiquidGlassCard(
                        isGoldAccented = true,
                        contentPadding = 14.dp,
                        onClick = { onOpenSurah(18) }, // Surah Al-Kahf
                        modifier = Modifier.testTag("home_friday_priority")
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(10.dp),
                                modifier = Modifier.weight(1f)
                            ) {
                                Icon(
                                    imageVector = Icons.AutoMirrored.Rounded.MenuBook,
                                    contentDescription = null,
                                    tint = glass.accentGold
                                )
                                Text(
                                    text = when (language) {
                                        AppLanguage.ARABIC -> "جمعة مباركة — اقرأ سورة الكهف وأكثر من الصلاة على النبي ﷺ"
                                        AppLanguage.ENGLISH -> "Blessed Jumu'ah — Open Surah Al-Kahf & send salutations"
                                        AppLanguage.TURKISH -> "Hayırlı Cumalar — Kehf Suresini okuyun"
                                    },
                                    style = MaterialTheme.typography.titleMedium,
                                    color = glass.textPrimary,
                                    fontWeight = FontWeight.SemiBold
                                )
                            }
                            StatusBadge(label = "18", accentColor = glass.accentGold)
                        }
                    }
                }
            }

            // 2. Bento Row 1: Dual Date Bento Capsules (Hijri + Gregorian)
            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(IntrinsicSize.Max)
                        .testTag("home_dates_bento"),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    LiquidGlassCard(
                        modifier = Modifier
                            .weight(1f)
                            .fillMaxHeight()
                            .testTag("home_hijri_card"),
                        isGoldAccented = true,
                        contentPadding = 14.dp,
                        onClick = { onNavigateRoute("prayer") }
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.CalendarMonth,
                                contentDescription = strings.hijriCalendar,
                                tint = glass.accentGold,
                                modifier = Modifier.size(18.dp)
                            )
                            Text(
                                text = strings.hijriCalendar,
                                style = MaterialTheme.typography.labelMedium,
                                color = glass.accentGold,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                        Spacer(Modifier.height(6.dp))
                        Text(
                            text = hijriDate,
                            style = MaterialTheme.typography.titleMedium,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.Bold
                        )
                    }

                    LiquidGlassCard(
                        modifier = Modifier
                            .weight(1f)
                            .fillMaxHeight()
                            .testTag("home_gregorian_card"),
                        contentPadding = 14.dp,
                        onClick = { onNavigateRoute("prayer") }
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Today,
                                contentDescription = null,
                                tint = glass.accentCelestial,
                                modifier = Modifier.size(18.dp)
                            )
                            Text(
                                text = profile.cityName,
                                style = MaterialTheme.typography.labelMedium,
                                color = glass.accentCelestial,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                        Spacer(Modifier.height(6.dp))
                        Text(
                            text = gregorianDate,
                            style = MaterialTheme.typography.titleMedium,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.SemiBold
                        )
                        Spacer(Modifier.height(4.dp))
                        Text(
                            text = CalculationMethod.fromId(profile.calculationMethod).localizedName(language),
                            style = MaterialTheme.typography.labelSmall,
                            color = glass.textMuted,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }

            // 3. Bento Hero Card: Next Prayer Countdown & Full Daily Prayer Strip
            item {
                val intervalProgress by animateFloatAsState(
                    targetValue = computePrayerIntervalProgress(schedule, tickMinutes),
                    animationSpec = spring(),
                    label = "prayer_progress"
                )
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
                            modifier = Modifier.matchParentSize(),
                            contentScale = ContentScale.Crop,
                            alpha = if (glass.isDark) 0.36f else 0.16f
                        )
                        Box(
                            modifier = Modifier
                                .matchParentSize()
                                .background(
                                    Brush.verticalGradient(
                                        listOf(
                                            Color.Transparent,
                                            glass.backgroundStart.copy(alpha = if (glass.isDark) 0.80f else 0.44f)
                                        )
                                    )
                                )
                        )

                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(18.dp),
                            verticalArrangement = Arrangement.spacedBy(12.dp)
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
                                        color = glass.accentCelestial,
                                        fontWeight = FontWeight.SemiBold
                                    )
                                }

                                Column(horizontalAlignment = Alignment.End) {
                                    StatusBadge(
                                        label = strings.dailyPrayerTimes,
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

                            LinearProgressIndicator(
                                progress = { intervalProgress },
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(5.dp)
                                    .clip(RoundedCornerShape(50)),
                                color = glass.accentGold,
                                trackColor = glass.glassBorder
                            )

                            // 6 Daily Prayer Times Bento Strip
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                val items = listOf(
                                    PrayerKey.FAJR to schedule.fajrMinutes,
                                    PrayerKey.SUNRISE to schedule.sunriseMinutes,
                                    PrayerKey.DHUHR to schedule.dhuhrMinutes,
                                    PrayerKey.ASR to schedule.asrMinutes,
                                    PrayerKey.MAGHRIB to schedule.maghribMinutes,
                                    PrayerKey.ISHA to schedule.ishaMinutes
                                )
                                items.forEach { (key, mins) ->
                                    val isNext = key == nextPrayer.key
                                    val isPassed = mins <= tickMinutes && !nextPrayer.isTomorrow
                                    Column(
                                        horizontalAlignment = Alignment.CenterHorizontally,
                                        modifier = Modifier
                                            .weight(1f)
                                            .clip(RoundedCornerShape(12.dp))
                                            .background(
                                                if (isNext) glass.accentGold.copy(alpha = 0.24f)
                                                else Color.Transparent
                                            )
                                            .padding(horizontal = 3.dp, vertical = 6.dp)
                                    ) {
                                        Text(
                                            text = prayerLocalizedName(key, strings),
                                            style = MaterialTheme.typography.labelSmall,
                                            color = when {
                                                isNext -> glass.accentGold
                                                isPassed -> glass.textMuted
                                                else -> glass.textSecondary
                                            },
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis
                                        )
                                        Text(
                                            text = PrayerCalculator.formatMinutes(mins),
                                            style = MaterialTheme.typography.labelMedium,
                                            color = when {
                                                isNext -> glass.textPrimary
                                                isPassed -> glass.textMuted
                                                else -> glass.textSecondary
                                            },
                                            fontWeight = if (isNext) FontWeight.Bold else FontWeight.Medium,
                                            maxLines = 1
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 4. Bento Row 2: Verse of the Day + Daily Quran Wird
            if (localPrefs.showHomeVerseCard || localPrefs.showHomeWirdCard) {
                item {
                    BentoRowOrColumn(isWide = isWide) { colModifier ->
                        if (localPrefs.showHomeVerseCard) {
                            LiquidGlassCard(
                                modifier = colModifier.testTag("home_verse_card"),
                                contentPadding = 16.dp
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    StatusBadge(strings.verseOfTheDay, glass.accentGold)
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Text(
                                            text = "$dailySurahName • ${dailyAyah.surahNumber}:${dailyAyah.ayahNumber}",
                                            style = MaterialTheme.typography.labelMedium,
                                            color = glass.textMuted
                                        )
                                        IconButton(
                                            onClick = {
                                                val shareText = "${dailyAyah.uthmaniText}\n\n" +
                                                    "[$dailySurahName ${dailyAyah.surahNumber}:${dailyAyah.ayahNumber}]\n" +
                                                    dailyAyah.tafsirAr
                                                val intent = Intent(Intent.ACTION_SEND).apply {
                                                    type = "text/plain"
                                                    putExtra(Intent.EXTRA_TEXT, shareText)
                                                }
                                                context.startActivity(Intent.createChooser(intent, strings.verseOfTheDay))
                                            },
                                            modifier = Modifier.size(34.dp)
                                        ) {
                                            Icon(
                                                imageVector = Icons.Rounded.Share,
                                                contentDescription = "Share Ayah",
                                                tint = glass.textSecondary,
                                                modifier = Modifier.size(16.dp)
                                            )
                                        }
                                    }
                                }
                                Spacer(Modifier.height(8.dp))
                                Text(
                                    text = dailyAyah.uthmaniText,
                                    fontFamily = AmiriFontFamily,
                                    fontSize = 21.sp,
                                    lineHeight = 36.sp,
                                    color = glass.textPrimary
                                )
                                Spacer(Modifier.height(6.dp))
                                Text(
                                    text = when (language) {
                                        AppLanguage.ARABIC -> dailyAyah.tafsirAr
                                        AppLanguage.ENGLISH -> dailyAyah.translationEn
                                        AppLanguage.TURKISH -> dailyAyah.translationTr
                                    },
                                    style = MaterialTheme.typography.bodyMedium,
                                    color = glass.textSecondary,
                                    maxLines = 2,
                                    overflow = TextOverflow.Ellipsis
                                )
                                Spacer(Modifier.height(12.dp))
                                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    val isThisActive = audioState.activeSurahNumber == dailyAyah.surahNumber &&
                                        audioState.activeAyahNumber == dailyAyah.ayahNumber
                                    val isThisPlaying = isThisActive && audioState.isPlaying
                                    val isThisBuffering = isThisActive && audioState.isBuffering

                                    if (isThisBuffering) {
                                        Box(
                                            modifier = Modifier
                                                .size(36.dp)
                                                .clip(CircleShape)
                                                .background(glass.accentGold.copy(alpha = 0.16f)),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            CircularProgressIndicator(
                                                modifier = Modifier.size(18.dp),
                                                color = glass.accentGold,
                                                strokeWidth = 2.dp
                                            )
                                        }
                                    } else {
                                        LiquidGlassPill(
                                            text = strings.listen,
                                            icon = if (isThisPlaying) Icons.Rounded.Pause else Icons.Rounded.PlayArrow,
                                            selected = isThisPlaying,
                                            onClick = {
                                                if (isThisActive) onToggleAudio() else onPlayAyah(dailyAyah)
                                            }
                                        )
                                    }
                                    LiquidGlassPill(
                                        text = strings.tafsir,
                                        icon = Icons.AutoMirrored.Rounded.MenuBook,
                                        onClick = { showDailyTafsirSheet = true }
                                    )
                                }
                            }
                        }

                        if (localPrefs.showHomeWirdCard) {
                            val goal = profile.dailyQuranGoalPages.coerceAtLeast(1L)
                            val targetProgress = (todayHabit.quranPagesRead.toFloat() / goal.toFloat()).coerceIn(0f, 1f)
                            val animatedProgress by animateFloatAsState(
                                targetValue = targetProgress,
                                animationSpec = spring(),
                                label = "wird_progress"
                            )
                            LiquidGlassCard(
                                modifier = colModifier.testTag("home_wird_card"),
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
                                        accentColor = CelestialSky
                                    )
                                }
                                Spacer(Modifier.height(10.dp))
                                LinearProgressIndicator(
                                    progress = { animatedProgress },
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
                                Spacer(Modifier.height(12.dp))
                                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    LiquidGlassPill(
                                        text = "+1",
                                        onClick = onAddQuranPage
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

            // 5. Bento Row 3: Time-Appropriate Adhkar + Daily Worship Tracker
            if (localPrefs.showHomeAdhkarCard || localPrefs.showHomeHabitsCard) {
                item {
                    BentoRowOrColumn(isWide = isWide) { colModifier ->
                        if (localPrefs.showHomeAdhkarCard && featuredDhikr != null) {
                            LiquidGlassCard(
                                modifier = colModifier.testTag("home_adhkar_card"),
                                contentPadding = 16.dp,
                                onClick = { onNavigateRoute("adhkar") }
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Row(
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                                    ) {
                                        Icon(
                                            imageVector = timeSlot.icon,
                                            contentDescription = null,
                                            tint = glass.accentGold,
                                            modifier = Modifier.size(18.dp)
                                        )
                                        Text(
                                            text = timeSlot.localizedTitle(language, strings.suitableAdhkar),
                                            style = MaterialTheme.typography.titleMedium,
                                            color = glass.textPrimary,
                                            fontWeight = FontWeight.Bold
                                        )
                                    }
                                    IconButton(
                                        onClick = { dhikrCycleIndex += 1 },
                                        modifier = Modifier
                                            .size(36.dp)
                                            .testTag("home_adhkar_cycle")
                                    ) {
                                        Icon(
                                            imageVector = Icons.Rounded.Refresh,
                                            contentDescription = "Next dhikr",
                                            tint = glass.accentGold,
                                            modifier = Modifier.size(18.dp)
                                        )
                                    }
                                }
                                Spacer(Modifier.height(6.dp))
                                Text(
                                    text = featuredDhikr.arabicText,
                                    fontFamily = AmiriFontFamily,
                                    fontSize = 18.sp,
                                    lineHeight = 30.sp,
                                    color = glass.textPrimary,
                                    maxLines = 3,
                                    overflow = TextOverflow.Ellipsis
                                )
                                Spacer(Modifier.height(8.dp))
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text(
                                        text = featuredDhikr.sourceCitation,
                                        style = MaterialTheme.typography.labelMedium,
                                        color = glass.accentGold,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                        modifier = Modifier.weight(1f)
                                    )
                                    Spacer(Modifier.width(6.dp))
                                    StatusBadge(
                                        label = "${featuredDhikr.recommendedCount}x",
                                        accentColor = CelestialSky
                                    )
                                }
                            }
                        }

                        if (localPrefs.showHomeHabitsCard) {
                            LiquidGlassCard(
                                modifier = colModifier.testTag("home_habits_card"),
                                contentPadding = 16.dp,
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
                                        label = "$completedPrayersToday/5 • ${activeDaysCount}d",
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
                                                .clickable { onTogglePrayer(key) }
                                                .padding(4.dp)
                                        ) {
                                            Icon(
                                                imageVector = if (done) Icons.Rounded.CheckCircle else Icons.Rounded.RadioButtonUnchecked,
                                                contentDescription = label,
                                                tint = if (done) CelestialSky else glass.textMuted,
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

            // 6. Bento Row 4: Spiritual Reflection Card
            item {
                LiquidGlassCard(modifier = Modifier.testTag("home_reminder_card")) {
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

            // 7. Quick Access Bento Hub
            item {
                BentoSectionHeader(title = strings.quickAccess)
                Spacer(Modifier.height(10.dp))
                val tiles = listOf(
                    Triple(strings.navQuran, Icons.AutoMirrored.Rounded.MenuBook, "quran"),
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

private enum class TimeAdhkarSlot(
    val category: String,
    val icon: ImageVector
) {
    MORNING("MORNING", Icons.Rounded.WbSunny),
    EVENING("EVENING", Icons.Rounded.NightsStay),
    SLEEP("SLEEP", Icons.Rounded.Bedtime);

    fun localizedTitle(language: AppLanguage, fallback: String): String = when (this) {
        MORNING -> when (language) {
            AppLanguage.ARABIC -> "أذكار الصباح"
            AppLanguage.ENGLISH -> "Morning Adhkar"
            AppLanguage.TURKISH -> "Sabah Zikirleri"
        }
        EVENING -> when (language) {
            AppLanguage.ARABIC -> "أذكار المساء"
            AppLanguage.ENGLISH -> "Evening Adhkar"
            AppLanguage.TURKISH -> "Akşam Zikirleri"
        }
        SLEEP -> when (language) {
            AppLanguage.ARABIC -> "أذكار النوم"
            AppLanguage.ENGLISH -> "Sleep Adhkar"
            AppLanguage.TURKISH -> "Uyku Zikirleri"
        }
    }.ifBlank { fallback }
}

private fun computePrayerIntervalProgress(schedule: DailyPrayerSchedule, nowMinutes: Int): Float {
    val stops = listOf(
        schedule.fajrMinutes,
        schedule.sunriseMinutes,
        schedule.dhuhrMinutes,
        schedule.asrMinutes,
        schedule.maghribMinutes,
        schedule.ishaMinutes
    )
    for (i in 0 until stops.lastIndex) {
        val start = stops[i]
        val end = stops[i + 1]
        if (nowMinutes in start..end && end > start) {
            return ((nowMinutes - start).toFloat() / (end - start).toFloat()).coerceIn(0f, 1f)
        }
    }
    return if (nowMinutes < schedule.fajrMinutes) {
        val totalNight = (schedule.fajrMinutes + 1440 - schedule.ishaMinutes).coerceAtLeast(1)
        val elapsed = (nowMinutes + 1440 - schedule.ishaMinutes).coerceAtLeast(0)
        (elapsed.toFloat() / totalNight.toFloat()).coerceIn(0f, 1f)
    } else {
        val totalNight = (schedule.fajrMinutes + 1440 - schedule.ishaMinutes).coerceAtLeast(1)
        val elapsed = (nowMinutes - schedule.ishaMinutes).coerceAtLeast(0)
        (elapsed.toFloat() / totalNight.toFloat()).coerceIn(0f, 1f)
    }
}

@Composable
private fun BentoRowOrColumn(
    isWide: Boolean,
    content: @Composable (Modifier) -> Unit
) {
    if (isWide) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .height(IntrinsicSize.Max),
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            content(Modifier.weight(1f).fillMaxHeight())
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
