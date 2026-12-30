package com.example.notifications

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class QuietHoursTest {
    @Test
    fun overnightEndsAtTheFirstAllowedMinute() {
        val config = QuietHoursConfig(
            enabled = true,
            startMinute = 22 * 60,
            endMinute = 7 * 60,
            allowPrayerReminders = false
        )

        assertTrue(QuietHoursPolicy.isQuietAt(21 * 60 + 59, config).not())
        assertTrue(QuietHoursPolicy.isQuietAt(22 * 60, config))
        assertTrue(QuietHoursPolicy.isQuietAt(6 * 60 + 59, config))
        assertFalse(QuietHoursPolicy.isQuietAt(7 * 60, config))
    }

    @Test
    fun prayerExemptionAppliesOnlyToPrayerReminders() {
        val config = QuietHoursConfig(
            enabled = true,
            startMinute = 22 * 60,
            endMinute = 7 * 60,
            allowPrayerReminders = true
        )

        assertFalse(
            QuietHoursPolicy.shouldSuppressNotification(
                localMinuteOfDay = 23 * 60,
                isPrayerReminder = true,
                config = config
            )
        )
        assertTrue(
            QuietHoursPolicy.shouldSuppressNotification(
                localMinuteOfDay = 23 * 60,
                isPrayerReminder = false,
                config = config
            )
        )
        assertTrue(
            QuietHoursPolicy.shouldSuppressNotification(
                localMinuteOfDay = 23 * 60,
                isPrayerReminder = true,
                config = config.copy(allowPrayerReminders = false)
            )
        )
    }

    @Test
    fun daytimeAndAllDayIntervalsAreHandled() {
        val daytime = QuietHoursConfig(
            enabled = true,
            startMinute = 13 * 60,
            endMinute = 15 * 60
        )
        assertFalse(QuietHoursPolicy.isQuietAt(12 * 60 + 59, daytime))
        assertTrue(QuietHoursPolicy.isQuietAt(13 * 60, daytime))
        assertTrue(QuietHoursPolicy.isQuietAt(14 * 60 + 59, daytime))
        assertFalse(QuietHoursPolicy.isQuietAt(15 * 60, daytime))

        val allDay = QuietHoursConfig(
            enabled = true,
            startMinute = 0,
            endMinute = 0
        )
        assertTrue(QuietHoursPolicy.isQuietAt(0, allDay))
        assertTrue(QuietHoursPolicy.isQuietAt(12 * 60, allDay))
        assertTrue(QuietHoursPolicy.isQuietAt(1439, allDay))
        assertFalse(QuietHoursPolicy.isQuietAt(900, allDay.copy(enabled = false)))
    }
}
