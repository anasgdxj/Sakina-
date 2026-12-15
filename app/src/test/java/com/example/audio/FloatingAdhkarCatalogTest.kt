package com.example.audio

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class FloatingAdhkarCatalogTest {

    @Test
    fun `catalogue parser retains every non-empty Arabic entry in order`() {
        val json = """
            {
              "entries": [
                {"id":"first","textArabic":"  سُبْحَانَ اللَّهِ  ","sourceArabic":"صحيح مسلم (٢٦٩٨)"},
                {"id":"long","textArabic":"اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ\\nالْحَيُّ الْقَيُّومُ"},
                {"id":"blank","textArabic":"   "},
                {"id":"missing-id","textArabic":"الْحَمْدُ لِلَّهِ"},
                {"id":"last","textArabic":"اللَّهُ أَكْبَرُ"}
              ]
            }
        """.trimIndent()

        val result = FloatingAdhkarCatalog.parse(json)

        assertEquals(listOf("first", "long", "last"), result.map { it.id })
        assertEquals("سُبْحَانَ اللَّهِ", result[0].text)
        assertEquals("صحيح مسلم (٢٦٩٨)", result[0].source)
        assertTrue(result[1].text.contains("\n"))
        assertEquals("اللَّهُ أَكْبَرُ", result[2].text)
    }

    @Test
    fun `malformed or missing catalogue entries return an empty result for safe fallback`() {
        assertTrue(FloatingAdhkarCatalog.parse("not-json").isEmpty())
        assertTrue(FloatingAdhkarCatalog.parse("""{"items":[]}""").isEmpty())
        assertTrue(FloatingAdhkarCatalog.parse("""{"entries":[{"id":"empty","textArabic":" " }]}""").isEmpty())
    }
}
