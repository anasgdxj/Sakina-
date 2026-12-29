package com.example.flutter

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertNotNull
import org.junit.Test

class QiblaLocationPolicyTest {
    @Test
    fun rejectsMissingOrIncompleteLocation() {
        assertNull(QiblaLocationPolicy.parse(null))
        assertNull(QiblaLocationPolicy.parse(emptyMap<String, Any>()))
        assertNull(QiblaLocationPolicy.parse(mapOf("latitude" to 21.4)))
    }

    @Test
    fun acceptsExplicitCoordinatesAndDefaultsOptionalAltitude() {
        val location = QiblaLocationPolicy.parse(
            mapOf("latitude" to 41.0082, "longitude" to 28.9784)
        )

        assertNotNull(location)
        assertEquals(41.0082f, location!!.latitude, 0.0001f)
        assertEquals(28.9784f, location.longitude, 0.0001f)
        assertEquals(0f, location.altitude, 0f)
    }

    @Test
    fun acceptsValidAltitudeWhenProvided() {
        val location = QiblaLocationPolicy.parse(
            mapOf("latitude" to -33.8688, "longitude" to 151.2093, "altitude" to 58.0)
        )

        assertNotNull(location)
        assertEquals(58f, location!!.altitude, 0f)
    }

    @Test
    fun rejectsOutOfRangeAndNonFiniteCoordinates() {
        assertNull(QiblaLocationPolicy.parse(mapOf("latitude" to 90.1, "longitude" to 0.0)))
        assertNull(QiblaLocationPolicy.parse(mapOf("latitude" to 0.0, "longitude" to 180.1)))
        assertNull(QiblaLocationPolicy.parse(mapOf("latitude" to Double.NaN, "longitude" to 0.0)))
        assertNull(QiblaLocationPolicy.parse(mapOf("latitude" to 0.0, "longitude" to Double.POSITIVE_INFINITY)))
    }

    @Test
    fun rejectsInvalidAltitudeRatherThanPassingAnInfiniteFieldValue() {
        assertNull(
            QiblaLocationPolicy.parse(
                mapOf("latitude" to 0.0, "longitude" to 0.0, "altitude" to Double.NaN)
            )
        )
    }
}
