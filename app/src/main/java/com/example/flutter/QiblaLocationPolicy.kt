package com.example.flutter

/**
 * Validates the explicit location passed to the Qibla sensor stream.
 *
 * Missing or invalid coordinates must never silently fall back to Makkah:
 * Makkah is the destination used for the bearing, not the user's location.
 */
internal data class QiblaLocationCoordinates(
    val latitude: Float,
    val longitude: Float,
    val altitude: Float
)

internal object QiblaLocationPolicy {
    fun parse(arguments: Any?): QiblaLocationCoordinates? {
        val values = arguments as? Map<*, *> ?: return null
        val latitude = (values["latitude"] as? Number)?.toDouble() ?: return null
        val longitude = (values["longitude"] as? Number)?.toDouble() ?: return null
        val altitudeValue = values["altitude"]
        val altitude = if (altitudeValue == null) {
            0.0
        } else {
            (altitudeValue as? Number)?.toDouble() ?: return null
        }

        if (!latitude.isFinite() || latitude !in -90.0..90.0) return null
        if (!longitude.isFinite() || longitude !in -180.0..180.0) return null
        if (!altitude.isFinite() || !altitude.toFloat().isFinite()) return null

        return QiblaLocationCoordinates(
            latitude = latitude.toFloat(),
            longitude = longitude.toFloat(),
            altitude = altitude.toFloat()
        )
    }
}
