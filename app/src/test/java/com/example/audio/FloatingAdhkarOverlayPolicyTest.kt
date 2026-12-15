package com.example.audio

import androidx.compose.ui.graphics.Color
import com.example.data.local.AthkarOverlayStylesCatalog
import com.example.domain.model.OverlayAnimationType
import com.example.domain.model.OverlayPosition
import com.example.ui.theme.NightBackground
import com.example.ui.theme.NightGoldPrimary
import com.example.ui.theme.NightGoldSoft
import com.example.ui.theme.NightGlassBorder
import com.example.ui.theme.NightTextPrimary
import com.example.ui.theme.NightTextSecondary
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
    fun originalNoorDarkGlassAndGoldPaletteIsPreserved() {
        assertEquals(Color(0xFF0B0C0E), NightBackground)
        assertEquals(Color(0xFFD9A05B), NightGoldPrimary)
        assertEquals(Color(0xFFE7BC84), NightGoldSoft)
        assertEquals(Color(0xFFF5F6F8), NightTextPrimary)
        assertEquals(Color(0xFF8E929B), NightTextSecondary)
        assertEquals(Color(0x14FFFFFF), NightGlassBorder)
    }

    @Test
    fun originalThirtyOverlayStylesRemainAvailableToTheRenderer() {
        assertEquals(30, AthkarOverlayStylesCatalog.allStyles.size)
    }
}
