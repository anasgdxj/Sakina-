package com.example.core.astro

import org.junit.Assert.assertEquals
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

class PrayerCalculatorTimeZoneTest {

    @Test
    fun calculateTodayUsesTheSelectedTimeZoneOffset() {
        val instant = 1_797_444_000_000L // 2026-12-16 18:00 UTC
        val utcCalendar = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
            timeInMillis = instant
        }
        val istanbulCalendar = Calendar.getInstance(TimeZone.getTimeZone("Europe/Istanbul")).apply {
            timeInMillis = instant
        }

        val utc = PrayerCalculator.calculateToday(
            latitude = 41.0082,
            longitude = 28.9784,
            method = CalculationMethod.DIYANET,
            calendar = utcCalendar
        )
        val istanbul = PrayerCalculator.calculateToday(
            latitude = 41.0082,
            longitude = 28.9784,
            method = CalculationMethod.DIYANET,
            calendar = istanbulCalendar
        )

        val dhuhrDifference = (istanbul.dhuhrMinutes - utc.dhuhrMinutes + 1440) % 1440
        assertEquals(180, dhuhrDifference)
    }

    @Test
    fun londonCalendarReflectsDaylightSavingOnTheSelectedDate() {
        val london = TimeZone.getTimeZone("Europe/London")

        val winter = Calendar.getInstance(london).apply {
            set(2026, Calendar.DECEMBER, 16, 12, 0, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val summer = Calendar.getInstance(london).apply {
            set(2026, Calendar.JULY, 16, 12, 0, 0)
            set(Calendar.MILLISECOND, 0)
        }

        assertEquals(0, london.getOffset(winter.timeInMillis) / 3_600_000)
        assertEquals(1, london.getOffset(summer.timeInMillis) / 3_600_000)
    }
}
