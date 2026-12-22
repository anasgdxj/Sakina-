package com.example.core.astro

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar
import java.util.Locale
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
    @Test
    fun frankfurtWinterScheduleProducesSixValidOrderedTimes() {
        val zone = TimeZone.getTimeZone("Europe/Berlin")
        val winterDay = Calendar.getInstance(zone).apply {
            set(2026, Calendar.DECEMBER, 20, 12, 0, 0)
            set(Calendar.MILLISECOND, 0)
        }

        val schedule = PrayerCalculator.calculateToday(
            latitude = 50.1109,
            longitude = 8.6821,
            method = CalculationMethod.MWL,
            calendar = winterDay
        )

        val times = listOf(
            schedule.fajrMinutes,
            schedule.sunriseMinutes,
            schedule.dhuhrMinutes,
            schedule.asrMinutes,
            schedule.maghribMinutes,
            schedule.ishaMinutes
        )
        assertTrue("Every prayer time must be within the local day", times.all { it in 0 until 1440 })
        assertTrue("Fajr must precede sunrise", schedule.fajrMinutes < schedule.sunriseMinutes)
        assertTrue("Sunrise must precede Dhuhr", schedule.sunriseMinutes < schedule.dhuhrMinutes)
        assertTrue("Dhuhr must precede Asr", schedule.dhuhrMinutes < schedule.asrMinutes)
        assertTrue("Asr must precede Maghrib", schedule.asrMinutes < schedule.maghribMinutes)
        assertTrue("Maghrib must precede Isha", schedule.maghribMinutes < schedule.ishaMinutes)
    }


    @Test
    fun formatMinutesAlwaysUsesWesternDigitsWhenDefaultLocaleIsArabic() {
        val previousLocale = Locale.getDefault()
        try {
            Locale.setDefault(Locale.forLanguageTag("ar"))
            assertEquals("05:07", PrayerCalculator.formatMinutes(307))
            assertEquals("23:09", PrayerCalculator.formatMinutes(1389))
            assertEquals("11:09 PM", PrayerCalculator.formatMinutes(1389, use24Hour = false))
        } finally {
            Locale.setDefault(previousLocale)
        }
    }

}
