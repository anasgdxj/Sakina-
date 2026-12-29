package com.example.audio

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class FloatingAdhkarCatalogTest {

    @Test
    fun `catalogue keeps only short single-line adhkar in order`() {
        val json = """
            {
              "entries": [
                {"id":"first","textArabic":"  سُبْحَانَ اللَّهِ  ","sourceArabic":"صحيح مسلم (٢٦٩٨)"},
                {"id":"long","textArabic":"اللَّهُ لَا إِلَٰهُ إِلَّا هُوَ\\nالْحَيُّ الْقَيُّومُ"},
                {"id":"tooLong","textArabic":"اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ"},
                {"id":"blank","textArabic":"   "},
                {"id":"last","textArabic":"اللَّهُ أَكْبَرُ"}
              ]
            }
        """.trimIndent()

        val result = FloatingAdhkarCatalog.parse(json)

        assertEquals(listOf("first", "last"), result.map { it.id })
        assertEquals("سُبْحَانَ اللَّهِ", result[0].text)
        assertEquals("صحيح مسلم (٢٦٩٨)", result[0].source)
        assertEquals("اللَّهُ أَكْبَرُ", result[1].text)
    }

    @Test
    fun `compact policy accepts short phrases and rejects long or blank text`() {
        assertTrue(FloatingAdhkarCatalog.isCompactForOverlay("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"))
        assertTrue(FloatingAdhkarCatalog.isCompactForOverlay("أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ"))
        assertFalse(FloatingAdhkarCatalog.isCompactForOverlay("اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ"))
        assertFalse(FloatingAdhkarCatalog.isCompactForOverlay("   "))
    }

    @Test
    fun `malformed or missing catalogue entries return an empty result for safe fallback`() {
        assertTrue(FloatingAdhkarCatalog.parse("not-json").isEmpty())
        assertTrue(FloatingAdhkarCatalog.parse("""{"items":[]}""").isEmpty())
        assertTrue(FloatingAdhkarCatalog.parse("""{"entries":[{"id":"empty","textArabic":" " }]}""").isEmpty())
    }
}
