package com.example.audio

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class RecitationTimerTest {
    @Test
    fun endWaitsForFinalRepeatAndHandlesChangedRepeatCount() {
        val plan = RecitationTimerPolicy.atSurahEnd(surahNumber = 18, finalAyahNumber = 110)

        assertFalse(
            RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                plan = plan,
                completedSurahNumber = 18,
                completedAyahNumber = 110,
                completedRepeatIteration = 1,
                repeatTarget = 3
            )
        )
        assertFalse(
            RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                plan = plan,
                completedSurahNumber = 18,
                completedAyahNumber = 109,
                completedRepeatIteration = 3,
                repeatTarget = 3
            )
        )
        assertTrue(
            RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                plan = plan,
                completedSurahNumber = 18,
                completedAyahNumber = 110,
                completedRepeatIteration = 3,
                repeatTarget = 3
            )
        )
        assertTrue(
            RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                plan = plan,
                completedSurahNumber = 18,
                completedAyahNumber = 110,
                completedRepeatIteration = 2,
                repeatTarget = 2
            )
        )
    }

    @Test
    fun durationFollowsElapsedTimeEvenAcrossTracks() {
        val plan = RecitationTimerPolicy.afterDuration(
            durationMinutes = 30,
            nowElapsedRealtimeMs = 10_000L
        )
        val deadline = 1_810_000L

        assertFalse(RecitationTimerPolicy.isDurationExpired(plan, 1_809_999L))
        assertTrue(RecitationTimerPolicy.isDurationExpired(plan, deadline))
        assertTrue(RecitationTimerPolicy.isDurationExpired(plan, deadline + 90_000L))
        assertFalse(
            RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                plan = plan,
                completedSurahNumber = 2,
                completedAyahNumber = 286,
                completedRepeatIteration = 1,
                repeatTarget = 1
            )
        )
    }

    @Test
    fun surahTimerIsBoundToTheOriginalEnding() {
        val plan = RecitationTimerPolicy.atSurahEnd(surahNumber = 67, finalAyahNumber = 30)

        assertFalse(
            RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                plan, 67, 29, 1, 1
            )
        )
        assertFalse(
            RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                plan, 68, 30, 1, 1
            )
        )
        assertTrue(
            RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                plan, 67, 30, 1, 1
            )
        )
    }
}
