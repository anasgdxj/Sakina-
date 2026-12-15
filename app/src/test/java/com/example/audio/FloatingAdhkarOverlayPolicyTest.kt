package com.example.audio

import com.example.data.local.AthkarOverlayStylesCatalog
import com.example.domain.model.OverlayAnimationType
import com.example.domain.model.OverlayPosition
import org.junit.Assert.assertEquals
import org.junit.Test

class FloatingAdhkarOverlayPolicyTest {
    @Test
    fun defaultIslandMatchesNoorAlAbadDynamicIslandStyle() {
        val style = AthkarOverlayStylesCatalog.byId(FloatingAdhkarOverlayDefaults.STYLE_ID)

        assertEquals(1, style.id)
        assertEquals(OverlayAnimationType.DYNAMIC_ISLAND_EXPAND, style.animationType)
        assertEquals(OverlayPosition.TOP_CENTER, style.position)
        assertEquals(520, style.durationMs)
    }

    @Test
    fun visibilityAndReturnTimingMatchOriginalDefaults() {
        assertEquals(0.92f, FloatingAdhkarOverlayDefaults.OPACITY)
        assertEquals(15f, FloatingAdhkarOverlayDefaults.FONT_SIZE_SP)
        assertEquals(6, FloatingAdhkarOverlayDefaults.VISIBLE_SECONDS)
        assertEquals(30, FloatingAdhkarOverlayDefaults.HIDDEN_SECONDS)
        assertEquals(38, FloatingAdhkarOverlayDefaults.TOP_OFFSET_DP)
    }

    @Test
    fun originalThirtyOverlayStylesRemainAvailableToTheRenderer() {
        assertEquals(30, AthkarOverlayStylesCatalog.allStyles.size)
    }
}
