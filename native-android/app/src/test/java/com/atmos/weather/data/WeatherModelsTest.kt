package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Test

class WeatherModelsTest {
    @Test
    fun mapsClearAndCloudConditions() {
        assertEquals("Clear sky", weatherDescription(0))
        assertEquals("Partly cloudy", weatherDescription(2))
        assertEquals("Overcast", weatherDescription(3))
    }

    @Test
    fun mapsPrecipitationAndStormConditions() {
        assertEquals("Drizzle", weatherDescription(53))
        assertEquals("Rain", weatherDescription(63))
        assertEquals("Rain showers", weatherDescription(81))
        assertEquals("Thunderstorm", weatherDescription(95))
    }

    @Test
    fun unknownCodesHaveSafeFallback() {
        assertEquals("Weather conditions", weatherDescription(999))
    }
}
