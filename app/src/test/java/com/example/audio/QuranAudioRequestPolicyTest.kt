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
    @Test
    fun buildsCompleteAlBaqarahSurahQueueInCanonicalOrder() {
        val ayahNumbers = (1..286).toList()
        val globalNumbers = (8..293).toList()
        val queue = QuranAudioRequestPolicy.expectedSurahQueue(
            ReciterOption.ALAFASY,
            2,
            ayahNumbers,
            globalNumbers
        )

        assertEquals(286, queue?.size)
        assertEquals(1, queue?.first()?.first)
        assertEquals(
            "https://cdn.islamic.network/quran/audio/128/ar.alafasy/8.mp3",
            queue?.first()?.second
        )
        assertEquals(286, queue?.last()?.first)
        assertEquals(
            "https://cdn.islamic.network/quran/audio/128/ar.alafasy/293.mp3",
            queue?.last()?.second
        )
    }

    @Test
    fun rejectsIncompleteOrReorderedSurahQueue() {
        assertNull(
            QuranAudioRequestPolicy.expectedSurahQueue(
                ReciterOption.ALAFASY,
                2,
                listOf(1, 2),
                listOf(8, 9)
            )
        )
        assertNull(
            QuranAudioRequestPolicy.expectedSurahQueue(
                ReciterOption.ALAFASY,
                2,
                (1..286).toList(),
                (9..294).toList()
            )
        )
    }

}
