package com.example

import android.content.Context
import androidx.compose.material3.Text
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.example.audio.AudioPlaybackState
import com.example.core.astro.CalculationMethod
import com.example.core.astro.PrayerCalculator
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.core.i18n.stringsFor
import com.example.data.local.LocalUiPrefs
import com.example.data.local.SakeenahDatabase
import com.example.data.local.SakeenahSeedCorpus
import com.example.data.local.SakeenahSeedSurahs
import com.example.data.model.HabitLog
import com.example.data.model.KhatmahPlan
import com.example.data.model.UserProfile
import com.example.data.repository.GuestLocalRepository
import com.example.ui.components.CelestialPhase
import com.example.ui.components.LiquidGlassBackground
import com.example.ui.components.LiquidGlassCard
import com.example.ui.screens.HomeDashboardContent
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.theme.SakeenahDesignStyle
import com.example.ui.theme.SakeenahPalette
import com.example.ui.theme.SakeenahTheme
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.util.Calendar

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class ExampleRobolectricTest {

    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun `app name matches Sakeenah`() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val appName = context.getString(R.string.app_name)
        assertEquals("Sakeenah", appName)
    }

    @Test
    fun `hijri date formats cleanly in Arabic English and Turkish`() {
        val ar = PrayerCalculator.formatHijriDate(AppLanguage.ARABIC)
        val en = PrayerCalculator.formatHijriDate(AppLanguage.ENGLISH)
        val tr = PrayerCalculator.formatHijriDate(AppLanguage.TURKISH)
        assertTrue(ar.endsWith("هـ"))
        assertTrue(en.endsWith("AH"))
        assertTrue(tr.endsWith("H"))
    }

    @Test
    fun `celestial phase maps hours cleanly without green fallback`() {
        assertEquals(CelestialPhase.DAWN, CelestialPhase.fromHour(5))
        assertEquals(CelestialPhase.DAY, CelestialPhase.fromHour(12))
        assertEquals(CelestialPhase.SUNSET, CelestialPhase.fromHour(18))
        assertEquals(CelestialPhase.NIGHT, CelestialPhase.fromHour(23))
    }

    @Test
    fun `room database seeds offline surahs ayahs adhkar and knowledge cleanly`() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val db = Room.inMemoryDatabaseBuilder(context, SakeenahDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            db.ensureSeeded()
            val dao = db.sakeenahDao()
            assertEquals(114, dao.getSurahCount())
            val fatihah = dao.observeAyahsForSurah(1).first()
            assertEquals(7, fatihah.size)
            val adhkar = dao.observeAllAdhkar().first()
            assertTrue(adhkar.isNotEmpty())
            val searchResults = dao.searchAyahs("الرَّحْمَٰنِ")
            assertTrue(searchResults.isNotEmpty())
            val knowledge = dao.searchKnowledge("صلاة")
            assertTrue(knowledge.isNotEmpty())
        } finally {
            db.close()
        }
    }

    @Test
    fun `guest local repository persists bookmarks khatmah habits hifz and research notes offline`() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val db = Room.inMemoryDatabaseBuilder(context, SakeenahDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            val repo = GuestLocalRepository(db)

            repo.addBookmark(
                itemType = "AYAH",
                title = "Al-Baqarah 255",
                subtitle = "Ayat al-Kursi",
                surahNumber = 2,
                ayahNumber = 255,
                referenceId = "2:255",
                note = null
            )
            val bookmarks = repo.observeBookmarks().first()
            assertEquals(1, bookmarks.size)
            assertEquals("2:255", bookmarks.first().referenceId)

            repo.createKhatmahPlan("Ramadan Khatmah", "KHATMAH", 30, 604)
            val plans = repo.observeKhatmahPlans().first()
            assertEquals(1, plans.size)
            repo.advanceKhatmahPlan(KhatmahPlan(id = plans.first().id, totalPages = 604, completedPages = 0), 20)
            assertEquals(20L, repo.observeKhatmahPlans().first().first().completedPages)

            repo.upsertHabitLog(
                HabitLog(
                    id = "2026-03-15",
                    userId = "guest_local",
                    dateKey = "2026-03-15",
                    fajrDone = true,
                    quranPagesRead = 4L
                )
            )
            assertTrue(repo.observeHabitLogs().first().first().fajrDone)

            repo.updateHifzMastery(surahNumber = 1, ayahNumber = 1, level = "MASTERED")
            val hifz = repo.observeAllHifzProgress().first()
            assertEquals("MASTERED", hifz["1:1"]?.masteryLevel)

            repo.saveResearchNote("Explain Surah Al-Asr", "Authentic Tafsir summary", usedDeepThinking = true)
            val notes = repo.observeResearchNotes().first()
            assertEquals(1, notes.size)
            assertTrue(notes.first().usedDeepThinking)
        } finally {
            db.close()
        }
    }

    @Test
    fun `liquid glass card renders localized RTL and LTR text`() {
        val arStrings = stringsFor(AppLanguage.ARABIC)
        composeRule.setContent {
            SakeenahTheme(themeMode = "dark") {
                CompositionLocalProvider(
                    LocalLayoutDirection provides LayoutDirection.Rtl,
                    LocalStrings provides arStrings
                ) {
                    LiquidGlassBackground(phase = CelestialPhase.NIGHT) {
                        LiquidGlassCard(isGoldAccented = true) {
                            Text(text = arStrings.appName)
                            Text(text = arStrings.tagline)
                        }
                    }
                }
            }
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithText(arStrings.appName).assertIsDisplayed()
        composeRule.onNodeWithText(arStrings.tagline).assertIsDisplayed()
    }

    @Test
    fun `home bento dashboard renders dates prayer times verse and morning adhkar`() {
        val arStrings = stringsFor(AppLanguage.ARABIC)
        val morningCal = Calendar.getInstance().apply {
            set(Calendar.YEAR, 2026)
            set(Calendar.MONTH, Calendar.MARCH)
            set(Calendar.DAY_OF_MONTH, 15)
            set(Calendar.HOUR_OF_DAY, 8)
            set(Calendar.MINUTE, 30)
        }
        val schedule = PrayerCalculator.calculateToday(
            latitude = 21.4225,
            longitude = 39.8262,
            method = CalculationMethod.UMM_AL_QURA,
            calendar = morningCal
        )
        val nowMin = 8 * 60 + 30
        val nextPrayer = PrayerCalculator.nextPrayer(schedule, nowMin)

        composeRule.setContent {
            SakeenahTheme(themeMode = "dark") {
                CompositionLocalProvider(
                    LocalLayoutDirection provides LayoutDirection.Rtl,
                    LocalStrings provides arStrings
                ) {
                    LiquidGlassBackground(phase = CelestialPhase.DAY) {
                        HomeDashboardContent(
                            profile = UserProfile(displayName = "أنس", language = "ar", cityName = "Makkah"),
                            isSignedIn = false,
                            localPrefs = LocalUiPrefs(),
                            schedule = schedule,
                            nextPrayer = nextPrayer,
                            tickMinutes = nowMin,
                            calendar = morningCal,
                            todayHabit = HabitLog(id = "2026-03-15", dateKey = "2026-03-15", fajrDone = true),
                            activeDaysCount = 5,
                            adhkarList = SakeenahSeedCorpus.verifiedAdhkar,
                            surahsList = SakeenahSeedSurahs.all114Surahs,
                            audioState = AudioPlaybackState(),
                            onNavigateRoute = {},
                            onOpenSurah = {},
                            onTogglePrayer = {},
                            onAddQuranPage = {},
                            onPlayAyah = {},
                            onToggleAudio = {}
                        )
                    }
                }
            }
        }

        composeRule.waitForIdle()
        composeRule.onNodeWithTag("home_dates_bento").assertIsDisplayed()
        composeRule.onNodeWithTag("home_hijri_card").assertIsDisplayed()
        composeRule.onNodeWithTag("home_gregorian_card").assertIsDisplayed()
        composeRule.onNodeWithTag("home_next_prayer_card").assertIsDisplayed()

        composeRule.onNodeWithTag("home_bento_list").performScrollToIndex(3)
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("home_verse_card").assertIsDisplayed()

        composeRule.onNodeWithTag("home_bento_list").performScrollToIndex(4)
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("home_adhkar_card").assertIsDisplayed()
        composeRule.onNodeWithText("أذكار الصباح").assertIsDisplayed()
    }

    @Test
    fun `quiet night theme mode color palettes and design styles apply cleanly`() {
        var resolvedQuietNight = false
        var resolvedDark = false
        var resolvedCorner = 0.dp
        var resolvedPalette = SakeenahPalette.SAPPHIRE_GOLD

        composeRule.setContent {
            SakeenahTheme(
                themeMode = "quiet_night",
                palette = SakeenahPalette.TWILIGHT_AMETHYST,
                designStyle = SakeenahDesignStyle.MINIMAL_CALM
            ) {
                val glass = LocalSakeenahGlass.current
                resolvedQuietNight = glass.isQuietNight
                resolvedDark = glass.isDark
                resolvedCorner = glass.cardCornerDp
                resolvedPalette = glass.palette

                LiquidGlassBackground(phase = CelestialPhase.NIGHT) {
                    LiquidGlassCard(isGoldAccented = true) {
                        Text(text = "ليلي هادئ")
                    }
                }
            }
        }

        composeRule.waitForIdle()
        composeRule.onNodeWithText("ليلي هادئ").assertIsDisplayed()
        assertTrue(resolvedQuietNight)
        assertTrue(resolvedDark)
        assertEquals(16.dp, resolvedCorner)
        assertEquals(SakeenahPalette.TWILIGHT_AMETHYST, resolvedPalette)
        assertEquals(SakeenahPalette.OBSIDIAN_BRONZE, SakeenahPalette.fromId("obsidian_bronze"))
        assertEquals(SakeenahDesignStyle.ROYAL_ELEVATED, SakeenahDesignStyle.fromId("royal_elevated"))
    }

    @Test
    fun `offline seed includes Al-Kahf and Al-Mulk and tracks cached surah counts`() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val db = Room.inMemoryDatabaseBuilder(context, SakeenahDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            db.ensureSeeded()
            val dao = db.sakeenahDao()
            val cachedNumbers = dao.observeCachedSurahNumbers().first().toSet()
            assertTrue(cachedNumbers.contains(1))
            assertTrue(cachedNumbers.contains(18))
            assertTrue(cachedNumbers.contains(67))
            assertTrue(cachedNumbers.contains(114))
            assertTrue(dao.observeCachedSurahCount().first() >= 8)
            assertEquals(10, dao.observeAyahsForSurah(18).first().size)
            assertEquals(5, dao.observeAyahsForSurah(67).first().size)
        } finally {
            db.close()
        }
    }

    @Test
    fun `audio player tracks reciter repeat and offline error cleanly`() {
        val player = com.example.audio.QuranAudioPlayer(null)
        player.setReciter(com.example.audio.ReciterOption.HUSARY)
        player.setRepeatTarget(5)
        player.reportError("Offline notice")
        val state = player.state.value
        assertEquals(com.example.audio.ReciterOption.HUSARY, state.reciter)
        assertEquals(5, state.repeatTarget)
        assertEquals("Offline notice", state.errorMessage)
        player.stop()
        assertEquals(null, player.state.value.errorMessage)
    }

    @Test
    fun `prayer reminder scheduler schedules and cancels alarms cleanly`() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val schedule = PrayerCalculator.calculateToday(
            latitude = 21.4225,
            longitude = 39.8262,
            method = CalculationMethod.UMM_AL_QURA
        )
        com.example.notifications.PrayerReminderScheduler.scheduleDailyReminders(
            context = context,
            schedule = schedule,
            language = AppLanguage.ARABIC,
            enabled = true
        )
        com.example.notifications.PrayerReminderScheduler.scheduleDailyReminders(
            context = context,
            schedule = schedule,
            language = AppLanguage.ARABIC,
            enabled = false
        )
    }
}
