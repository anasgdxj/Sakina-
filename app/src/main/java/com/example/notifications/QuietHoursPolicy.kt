package com.example.notifications

/**
 * Quiet-hours policy for optional notifications.
 *
 * The configured interval is evaluated in the user's selected prayer timezone.
 * If start and end are equal, quiet hours cover the entire day.
 */
data class QuietHoursConfig(
    val enabled: Boolean = false,
    val startMinute: Int = 22 * 60,
    val endMinute: Int = 7 * 60,
    val allowPrayerReminders: Boolean = true
)

object QuietHoursPolicy {
    fun isQuietAt(localMinuteOfDay: Int, config: QuietHoursConfig): Boolean {
        require(localMinuteOfDay in 0..1439)
        val start = config.startMinute.coerceIn(0, 1439)
        val end = config.endMinute.coerceIn(0, 1439)
        if (!config.enabled) return false
        if (start == end) return true
        return if (start < end) {
            localMinuteOfDay >= start && localMinuteOfDay < end
        } else {
            localMinuteOfDay >= start || localMinuteOfDay < end
        }
    }

    /**
     * Prayer reminders may bypass quiet hours only when the explicit prayer
     * exemption is enabled. Every non-prayer notification remains suppressed.
     */
    fun shouldSuppressNotification(
        localMinuteOfDay: Int,
        isPrayerReminder: Boolean,
        config: QuietHoursConfig
    ): Boolean {
        if (!isQuietAt(localMinuteOfDay, config)) return false
        return !(isPrayerReminder && config.allowPrayerReminders)
    }
}
