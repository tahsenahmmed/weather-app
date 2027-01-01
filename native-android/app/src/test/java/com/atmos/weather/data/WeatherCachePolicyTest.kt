package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WeatherCachePolicyTest {
    @Test
    fun cacheKeyRoundsCoordinatesToThreeDecimalPlaces() {
        assertEquals(
            "forecast_23.811_90.412",
            WeatherCachePolicy.key(23.8106, 90.4117)
        )
        assertEquals(
            WeatherCachePolicy.key(23.8104, 90.4116),
            WeatherCachePolicy.key(23.81049, 90.41151)
        )
    }

    @Test
    fun cacheEntryIsUsableAtCreationAndWithinSixHours() {
        val savedAt = 1_000_000L
        assertTrue(WeatherCachePolicy.isUsable(1, savedAt, savedAt))
        assertTrue(
            WeatherCachePolicy.isUsable(
                1,
                savedAt,
                savedAt + WeatherCachePolicy.MAX_AGE_MILLIS
            )
        )
    }

    @Test
    fun cacheEntryExpiresAfterSixHours() {
        val savedAt = 1_000_000L
        assertFalse(
            WeatherCachePolicy.isUsable(
                1,
                savedAt,
                savedAt + WeatherCachePolicy.MAX_AGE_MILLIS + 1
            )
        )
    }

    @Test
    fun rejectsUnknownSchemaAndFutureTimestamps() {
        assertFalse(WeatherCachePolicy.isUsable(2, 1_000L, 1_001L))
        assertFalse(WeatherCachePolicy.isUsable(1, 2_000L, 1_000L))
    }

    @Test
    fun rejectsInvalidCoordinates() {
        val error = runCatching { WeatherCachePolicy.key(91.0, 0.0) }.exceptionOrNull()
        assertTrue(error is IllegalArgumentException)
    }
}
