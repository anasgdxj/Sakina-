package com.example.data.local

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.example.domain.model.OverlayCustomizationSettings
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class FloatingAdhkarSettingsPersistenceTest {

    @Test
    fun `custom settings persist and unsafe values are clamped to supported ranges`() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)

        store.updateOverlaySettings(
            OverlayCustomizationSettings(
                selectedStyleId = 99,
                opacity = 1.2f,
                fontSizeSp = 25f,
                autoDismissSeconds = 25,
                repeatIntervalSeconds = 5,
                repeatIntervalMinutes = 120,
                hapticEnabled = false,
                animationPreset = "glow",
                passThroughEnabled = true,
                autoSpeak = true,
                quietHoursEnabled = true,
                quietHoursStartMinute = 1500,
                quietHoursEndMinute = -20,
                pauseGames = true,
                pauseVideo = true,
                pauseCamera = true,
                isOverlayActive = true
            )
        )

        val saved = store.overlaySettingsFlow.first()
        assertEquals(30, saved.selectedStyleId)
        assertEquals(1.0f, saved.opacity, 0.0001f)
        assertEquals(22f, saved.fontSizeSp, 0.0001f)
        assertEquals(15, saved.autoDismissSeconds)
        assertEquals(15, saved.repeatIntervalSeconds)
        assertEquals(60, saved.repeatIntervalMinutes)
        assertFalse(saved.hapticEnabled)
        assertEquals("glow", saved.animationPreset)
        assertTrue(saved.passThroughEnabled)
        assertTrue(saved.autoSpeak)
        assertTrue(saved.quietHoursEnabled)
        assertEquals(1439, saved.quietHoursStartMinute)
        assertEquals(0, saved.quietHoursEndMinute)
        assertTrue(saved.pauseGames)
        assertTrue(saved.pauseVideo)
        assertTrue(saved.pauseCamera)
        assertFalse(saved.isOverlayActive)
    }

    @Test
    fun `minimum settings bounds preserve original defaults when values are too small`() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)

        store.updateOverlaySettings(
            OverlayCustomizationSettings(
                selectedStyleId = 0,
                opacity = 0.1f,
                fontSizeSp = 5f,
                autoDismissSeconds = 1,
                repeatIntervalSeconds = 1,
                repeatIntervalMinutes = 1,
                hapticEnabled = true,
                animationPreset = "invalid"
            )
        )

        val saved = store.overlaySettingsFlow.first()
        assertEquals(1, saved.selectedStyleId)
        assertEquals(0.10f, saved.opacity, 0.0001f)
        assertEquals(11f, saved.fontSizeSp, 0.0001f)
        assertEquals(3, saved.autoDismissSeconds)
        assertEquals(15, saved.repeatIntervalSeconds)
        assertEquals(5, saved.repeatIntervalMinutes)
        assertEquals("slide", saved.animationPreset)
        assertTrue(saved.hapticEnabled)
    }
}
