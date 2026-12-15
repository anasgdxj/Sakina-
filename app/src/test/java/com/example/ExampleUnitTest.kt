package com.example

import com.example.audio.isValidMp3File
import com.example.core.astro.CalculationMethod
import com.example.core.astro.PrayerCalculator
import com.example.core.astro.PrayerKey
import com.example.core.i18n.AppLanguage
import com.example.data.local.SakeenahSeedCorpus
import com.example.data.local.SakeenahSeedSurahs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar

class ExampleUnitTest {

    @Test
    fun `prayer times are strictly chronological across global cities`() {
        val cities = listOf(
            Triple(21.4225, 39.8262, 3.0 to CalculationMethod.UMM_AL_QURA), // Makkah
            Triple(30.0444, 31.2357, 2.0 to CalculationMethod.EGYPT),       // Cairo
            Triple(41.0082, 28.9784, 3.0 to CalculationMethod.DIYANET),     // Istanbul
            Triple(51.5072, -0.1276, 0.0 to CalculationMethod.MWL)          // London
        )

        cities.forEach { (lat, lng, tzMethod) ->
            val (tz, method) = tzMethod
            val schedule = PrayerCalculator.calculatePrayerTimes(
                year = 2026,
                month = 3,
                day = 15,
                latitude = lat,
                longitude = lng,
                timeZoneOffsetHours = tz,
                method = method
            )
            assertTrue("Fajr < Sunrise", schedule.fajrMinutes < schedule.sunriseMinutes)
            assertTrue("Sunrise < Dhuhr", schedule.sunriseMinutes < schedule.dhuhrMinutes)
            assertTrue("Dhuhr < Asr", schedule.dhuhrMinutes < schedule.asrMinutes)
            assertTrue("Asr < Maghrib", schedule.asrMinutes < schedule.maghribMinutes)
            assertTrue("Maghrib < Isha", schedule.maghribMinutes < schedule.ishaMinutes)
        }
    }

    @Test
    fun `prayer times use the selected city timezone rather than the device timezone`() {
        val instant = java.time.Instant.parse("2026-06-15T12:00:00Z").toEpochMilli()
        val riyadhCalendar = Calendar.getInstance(java.util.TimeZone.getTimeZone("Asia/Riyadh")).apply {
            timeInMillis = instant
        }
        val londonCalendar = Calendar.getInstance(java.util.TimeZone.getTimeZone("Europe/London")).apply {
            timeInMillis = instant
        }

        val riyadh = PrayerCalculator.calculateToday(
            latitude = 51.5072,
            longitude = -0.1276,
            method = CalculationMethod.MWL,
            calendar = riyadhCalendar
        )
        val london = PrayerCalculator.calculateToday(
            latitude = 51.5072,
            longitude = -0.1276,
            method = CalculationMethod.MWL,
            calendar = londonCalendar
        )

        assertEquals(3.0, riyadhCalendar.timeZone.getOffset(instant) / 3_600_000.0, 0.0)
        assertEquals(1.0, londonCalendar.timeZone.getOffset(instant) / 3_600_000.0, 0.0)
        assertEquals(120, riyadh.dhuhrMinutes - london.dhuhrMinutes)
    }

    @Test
    fun `qibla bearing calculations match expected compass bearings`() {
        val cairoBearing = PrayerCalculator.calculateQiblaBearing(30.0444, 31.2357)
        assertTrue("Cairo Qibla ~136 deg, got $cairoBearing", cairoBearing in 134.0..138.0)

        val londonBearing = PrayerCalculator.calculateQiblaBearing(51.5072, -0.1276)
        assertTrue("London Qibla ~119 deg, got $londonBearing", londonBearing in 117.0..121.0)

        val nycBearing = PrayerCalculator.calculateQiblaBearing(40.7128, -74.0060)
        assertTrue("NYC Qibla ~58 deg, got $nycBearing", nycBearing in 56.0..61.0)
    }

    @Test
    fun `next prayer detects midday and wraps to tomorrow fajr after isha`() {
        val schedule = PrayerCalculator.calculatePrayerTimes(
            year = 2026,
            month = 3,
            day = 15,
            latitude = 21.4225,
            longitude = 39.8262,
            timeZoneOffsetHours = 3.0,
            method = CalculationMethod.UMM_AL_QURA
        )

        val afterDhuhr = PrayerCalculator.nextPrayer(schedule, schedule.dhuhrMinutes + 10)
        assertEquals(PrayerKey.ASR, afterDhuhr.key)
        assertFalse(afterDhuhr.isTomorrow)

        val afterIsha = PrayerCalculator.nextPrayer(schedule, schedule.ishaMinutes + 15)
        assertEquals(PrayerKey.FAJR, afterIsha.key)
        assertTrue(afterIsha.isTomorrow)
        assertTrue(afterIsha.remainingMinutes > 0)
    }

    @Test
    fun `time and duration formatting works across Arabic English Turkish`() {
        assertEquals("05:12", PrayerCalculator.formatMinutes(5 * 60 + 12, use24Hour = true))
        assertEquals("1:05 PM", PrayerCalculator.formatMinutes(13 * 60 + 5, use24Hour = false))
        assertTrue(PrayerCalculator.formatRemaining(75, AppLanguage.ARABIC).contains("س"))
        assertEquals("1h 15m", PrayerCalculator.formatRemaining(75, AppLanguage.ENGLISH))
        assertEquals("1 sa 15 dk", PrayerCalculator.formatRemaining(75, AppLanguage.TURKISH))
    }

    @Test
    fun `quran seed contains all 114 surahs sequentially totaling 6236 ayahs`() {
        val surahs = SakeenahSeedSurahs.all114Surahs
        assertEquals(114, surahs.size)
        assertEquals((1..114).toList(), surahs.map { it.number })
        assertEquals(6236, surahs.sumOf { it.ayahCount })
        assertTrue(surahs.all { it.nameAr.isNotBlank() && it.nameEn.isNotBlank() && it.nameTr.isNotBlank() })
    }

    @Test
    fun `verified adhkar and knowledge corpus include citations and consensus classifications`() {
        val adhkar = SakeenahSeedCorpus.verifiedAdhkar
        assertTrue(adhkar.isNotEmpty())
        assertTrue(adhkar.all { it.sourceCitation.isNotBlank() && it.authenticityGrade.isNotBlank() })

        val categories = adhkar.map { it.category }.toSet()
        assertTrue(categories.containsAll(setOf("MORNING", "EVENING", "SLEEP", "POST_PRAYER")))

        val knowledge = SakeenahSeedCorpus.knowledgeArticles
        assertTrue(knowledge.isNotEmpty())
        assertTrue(knowledge.all { it.sources.isNotBlank() })
        assertTrue(
            knowledge.all {
                it.consensusStatus == "AGREED_UPON" || it.consensusStatus == "SCHOLARLY_DIFFERENCE"
            }
        )
    }

    @Test
    fun `MP3 cache validation accepts audio headers and rejects HTML responses`() {
        val audioFile = java.io.File.createTempFile("sakeenah-audio-valid", ".mp3")
        val htmlFile = java.io.File.createTempFile("sakeenah-audio-invalid", ".mp3")
        try {
            audioFile.writeBytes(byteArrayOf(0x49, 0x44, 0x33) + ByteArray(1_200))
            htmlFile.writeBytes("<html>".toByteArray() + ByteArray(1_200))
            assertTrue(isValidMp3File(audioFile))
            assertFalse(isValidMp3File(htmlFile))
        } finally {
            audioFile.delete()
            htmlFile.delete()
        }
    }

    @Test
    fun `surah ayah counts produce the complete global Quran audio range`() {
        val surahs = SakeenahSeedSurahs.all114Surahs
        var firstGlobalAyah = 1
        surahs.forEach { surah ->
            val lastGlobalAyah = firstGlobalAyah + surah.ayahCount - 1
            assertTrue(firstGlobalAyah in 1..6236)
            assertTrue(lastGlobalAyah in 1..6236)
            firstGlobalAyah = lastGlobalAyah + 1
        }
        assertEquals(6237, firstGlobalAyah)
    }

}
