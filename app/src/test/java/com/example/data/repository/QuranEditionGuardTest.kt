package com.example.data.repository

import com.example.data.remote.AlQuranSurahEditionDto
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Test

class QuranEditionGuardTest {
    @Test
    fun wireEditionIdentitySurvivesDtoDecoding() {
        val json = """
            {
              "number": 67,
              "name": "سورة الملك",
              "englishName": "Al-Mulk",
              "numberOfAyahs": 30,
              "ayahs": [
                {
                  "number": 5234,
                  "text": "تبارك الذي بيده الملك",
                  "numberInSurah": 1,
                  "juz": 29,
                  "page": 562,
                  "hizbQuarter": 1
                }
              ],
              "edition": {
                "identifier": "quran-uthmani",
                "language": "ar",
                "name": "العربية",
                "englishName": "Arabic",
                "format": "text",
                "type": "quran"
              }
            }
        """.trimIndent()
        val moshi = Moshi.Builder().addLast(KotlinJsonAdapterFactory()).build()
        val decoded = moshi.adapter(AlQuranSurahEditionDto::class.java).fromJson(json)

        assertNotNull(decoded)
        assertEquals("quran-uthmani", decoded?.edition?.identifier)
        assertEquals(67, decoded?.number)
    }
}
