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
                autoDismissSeconds = 12,
                repeatIntervalSeconds = 5,
                hapticEnabled = false,
                isOverlayActive = true
            )
        )

        val saved = store.overlaySettingsFlow.first()
        assertEquals(30, saved.selectedStyleId)
        assertEquals(1.0f, saved.opacity, 0.0001f)
        assertEquals(22f, saved.fontSizeSp, 0.0001f)
        assertEquals(10, saved.autoDismissSeconds)
        assertEquals(15, saved.repeatIntervalSeconds)
        assertFalse(saved.hapticEnabled)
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
                hapticEnabled = true
            )
        )

        val saved = store.overlaySettingsFlow.first()
        assertEquals(1, saved.selectedStyleId)
        assertEquals(0.45f, saved.opacity, 0.0001f)
        assertEquals(12f, saved.fontSizeSp, 0.0001f)
        assertEquals(4, saved.autoDismissSeconds)
        assertEquals(15, saved.repeatIntervalSeconds)
        assertTrue(saved.hapticEnabled)
    }
}
