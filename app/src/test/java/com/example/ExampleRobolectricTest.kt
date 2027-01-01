package com.example

import android.content.Context
import androidx.compose.material3.Text
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.LayoutDirection
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.example.core.astro.PrayerCalculator
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.core.i18n.stringsFor
import com.example.data.local.SakeenahDatabase
import com.example.ui.screens.AuthScreen
import com.example.ui.components.LiquidGlassBackground
import com.example.ui.components.LiquidGlassCard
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

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class ExampleRobolectricTest {

    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun `app name matches Sakeenah`() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val appName = context.getString(R.string.app_name)
        assertEquals("سَكِينَة", appName)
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
    fun `liquid glass card renders localized RTL and LTR text`() {
        val arStrings = stringsFor(AppLanguage.ARABIC)
        composeRule.setContent {
            SakeenahTheme(themeMode = "dark") {
                CompositionLocalProvider(
                    LocalLayoutDirection provides LayoutDirection.Rtl,
                    LocalStrings provides arStrings
                ) {
                    LiquidGlassBackground {
                        LiquidGlassCard(isGoldAccented = true) {
                            Text(text = arStrings.appName)
                            Text(text = arStrings.tagline)
                        }
                    }
                }
            }
        }
        composeRule.onNodeWithText(arStrings.appName).assertIsDisplayed()
        composeRule.onNodeWithText(arStrings.tagline).assertIsDisplayed()
    }

    @Test
    fun `authentication screen renders with a vector brand mark`() {
        val strings = stringsFor(AppLanguage.ARABIC)
        composeRule.setContent {
            SakeenahTheme(themeMode = "dark") {
                CompositionLocalProvider(
                    LocalLayoutDirection provides LayoutDirection.Rtl,
                    LocalStrings provides strings
                ) {
                    AuthScreen(
                        selectedLanguage = AppLanguage.ARABIC,
                        onLanguageSelected = {},
                        onAuthSuccess = {}
                    )
                }
            }
        }
        composeRule.onNodeWithTag("google_sign_in_button").assertIsDisplayed()
    }

    @Test
    fun `startup recovery screen exposes report copy and continue actions`() {
        var continued = false
        composeRule.setContent {
            SakeenahTheme(themeMode = "dark") {
                StartupRecoveryScreen(
                    report = "stage=Firebase auth state flow",
                    onContinue = { continued = true }
                )
            }
        }
        composeRule.onNodeWithText("نسخ تقرير التشخيص").assertIsDisplayed()
        composeRule.onNodeWithText("متابعة فتح التطبيق").performClick()
        assertTrue(continued)
    }
}
