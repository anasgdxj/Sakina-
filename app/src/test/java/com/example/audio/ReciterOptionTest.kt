package com.example.audio

import org.junit.Assert.assertEquals
import org.junit.Test

class ReciterOptionTest {

    @Test
    fun mapsEverySupportedQuranEditionToItsNativeReciter() {
        ReciterOption.entries.forEach { reciter ->
            assertEquals(reciter, ReciterOption.fromId(reciter.id))
        }
    }

    @Test
    fun usesAlafasyAsASafeFallbackForUnknownReciterIds() {
        assertEquals(ReciterOption.ALAFASY, ReciterOption.fromId(null))
        assertEquals(ReciterOption.ALAFASY, ReciterOption.fromId("unknown-edition"))
    }
}
