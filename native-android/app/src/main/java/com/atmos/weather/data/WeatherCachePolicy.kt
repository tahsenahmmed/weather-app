package com.atmos.weather.data

/**
 * Mirrors the Flutter cache contract: three-decimal coordinate buckets,
 * versioned snapshots and a six-hour maximum age.
 */
internal object WeatherCachePolicy {
    const val SCHEMA_VERSION = 1
    const val MAX_AGE_MILLIS = 6 * 60 * 60 * 1000L

    fun key(latitude: Double, longitude: Double): String {
        require(latitude in -90.0..90.0) { "Latitude is outside the valid range." }
        require(longitude in -180.0..180.0) { "Longitude is outside the valid range." }
        return "forecast_${"%.3f".format(java.util.Locale.US, latitude)}_${"%.3f".format(java.util.Locale.US, longitude)}"
    }

    fun isUsable(
        schema: Int,
        savedAtEpochMillis: Long,
        nowEpochMillis: Long
    ): Boolean {
        if (schema != SCHEMA_VERSION) return false
        val age = nowEpochMillis - savedAtEpochMillis
        return age in 0..MAX_AGE_MILLIS
    }
}
