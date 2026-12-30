package com.example.audio

enum class RecitationTimerMode {
    OFF,
    DURATION,
    SURAH_END
}

data class RecitationTimerPlan(
    val mode: RecitationTimerMode = RecitationTimerMode.OFF,
    val durationMinutes: Int? = null,
    val deadlineElapsedRealtimeMs: Long? = null,
    val targetSurahNumber: Int? = null,
    val targetFinalAyahNumber: Int? = null
) {
    val isEnabled: Boolean get() = mode != RecitationTimerMode.OFF

    companion object {
        val OFF = RecitationTimerPlan()
    }
}

/**
 * Pure timer rules shared by playback and tests.
 *
 * Duration timers use Android's monotonic elapsed realtime clock. Track changes
 * therefore never reset or extend the configured interval.
 *
 * Surah-end timers capture the original ending ayah when the timer is armed.
 * A repeat must finish before the stop condition is fulfilled.
 */
object RecitationTimerPolicy {
    const val MIN_DURATION_MINUTES = 1
    const val MAX_DURATION_MINUTES = 240

    fun afterDuration(
        durationMinutes: Int,
        nowElapsedRealtimeMs: Long
    ): RecitationTimerPlan {
        require(durationMinutes in MIN_DURATION_MINUTES..MAX_DURATION_MINUTES) {
            "Duration must be between $MIN_DURATION_MINUTES and $MAX_DURATION_MINUTES minutes."
        }
        require(nowElapsedRealtimeMs >= 0L) {
            "Elapsed realtime must not be negative."
        }
        return RecitationTimerPlan(
            mode = RecitationTimerMode.DURATION,
            durationMinutes = durationMinutes,
            deadlineElapsedRealtimeMs =
                nowElapsedRealtimeMs + durationMinutes.toLong() * 60_000L
        )
    }

    fun atSurahEnd(surahNumber: Int, finalAyahNumber: Int): RecitationTimerPlan {
        require(surahNumber in 1..114) { "A valid surah number is required." }
        require(finalAyahNumber > 0) { "A valid final ayah number is required." }
        return RecitationTimerPlan(
            mode = RecitationTimerMode.SURAH_END,
            targetSurahNumber = surahNumber,
            targetFinalAyahNumber = finalAyahNumber
        )
    }

    fun isDurationExpired(
        plan: RecitationTimerPlan,
        nowElapsedRealtimeMs: Long
    ): Boolean {
        if (plan.mode != RecitationTimerMode.DURATION) return false
        val deadline = plan.deadlineElapsedRealtimeMs ?: return false
        return nowElapsedRealtimeMs >= deadline
    }

    fun shouldStopAfterAyahCompletion(
        plan: RecitationTimerPlan,
        completedSurahNumber: Int,
        completedAyahNumber: Int,
        completedRepeatIteration: Int,
        repeatTarget: Int
    ): Boolean {
        if (plan.mode != RecitationTimerMode.SURAH_END) return false
        if (completedSurahNumber != plan.targetSurahNumber ||
            completedAyahNumber != plan.targetFinalAyahNumber
        ) {
            return false
        }
        return completedRepeatIteration >= repeatTarget.coerceAtLeast(1)
    }
}
