package com.example.audio

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class QuranAudioRequestPolicyTest {
    @Test
    fun buildsCanonicalAlafasyAyahUrl() {
        assertEquals(
            "https://cdn.islamic.network/quran/audio/128/ar.alafasy/1.mp3",
            QuranAudioRequestPolicy.expectedUrl(ReciterOption.ALAFASY, 1, 1)
        )
    }

    @Test
    fun buildsGlobalAyahNumberAcrossSurahBoundary() {
        assertEquals(
            "https://cdn.islamic.network/quran/audio/128/ar.alafasy/8.mp3",
            QuranAudioRequestPolicy.expectedUrl(ReciterOption.ALAFASY, 2, 1)
        )
    }

    @Test
    fun rejectsInvalidSurahAndAyahNumbers() {
        assertNull(QuranAudioRequestPolicy.expectedUrl(ReciterOption.ALAFASY, 0, 1))
        assertNull(QuranAudioRequestPolicy.expectedUrl(ReciterOption.ALAFASY, 115, 1))
        assertNull(QuranAudioRequestPolicy.expectedUrl(ReciterOption.ALAFASY, 1, 8))
    }

    @Test
    fun supportsEachBundledReciterEdition() {
        for (reciter in ReciterOption.values()) {
            assertEquals(
                "https://cdn.islamic.network/quran/audio/128/${reciter.ayahCdnEdition}/1.mp3",
                QuranAudioRequestPolicy.expectedUrl(reciter, 1, 1)
            )
        }
    }
}
