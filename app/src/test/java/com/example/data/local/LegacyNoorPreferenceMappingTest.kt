package com.example.data.local

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class LegacyNoorPreferenceMappingTest {
    @Test
    fun mapsOnlySupportedLanguages() {
        assertEquals("ar", normalizeLegacyNoorLanguage("AR"))
        assertEquals("en", normalizeLegacyNoorLanguage("english"))
        assertEquals("tr", normalizeLegacyNoorLanguage("tr"))
        assertNull(normalizeLegacyNoorLanguage("fr"))
    }

    @Test
    fun mapsOnlyRecitersAvailableInSakeenah() {
        assertEquals("ar.alafasy", mapLegacyNoorReciter("alafasy"))
        assertEquals("ar.husary", mapLegacyNoorReciter("husary"))
        assertEquals("ar.abdulbasitmurattal", mapLegacyNoorReciter("abdulbasit"))
        assertEquals("ar.minshawi", mapLegacyNoorReciter("minshawi"))
        assertNull(mapLegacyNoorReciter("muaiqly"))
        assertNull(mapLegacyNoorReciter("sudais"))
    }
}
