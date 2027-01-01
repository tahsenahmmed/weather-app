package com.atmos.weather

import com.atmos.weather.data.weatherDescription
import org.junit.Assert.assertEquals
import org.junit.Test

class WeatherModelsTest {
    @Test
    fun mapsEverySupportedWeatherCodeToItsCondition() {
        val expected = mapOf(
            0 to "Clear sky",
            1 to "Mainly clear",
            2 to "Partly cloudy",
            3 to "Overcast",
            45 to "Fog",
            48 to "Fog",
            51 to "Drizzle",
            53 to "Drizzle",
            55 to "Drizzle",
            56 to "Freezing drizzle",
            57 to "Freezing drizzle",
            61 to "Rain",
            63 to "Rain",
            65 to "Rain",
            66 to "Freezing rain",
            67 to "Freezing rain",
            71 to "Snow",
            73 to "Snow",
            75 to "Snow",
            77 to "Snow",
            80 to "Rain showers",
            81 to "Rain showers",
            82 to "Rain showers",
            85 to "Snow showers",
            86 to "Snow showers",
            95 to "Thunderstorm",
            96 to "Thunderstorm",
            99 to "Thunderstorm"
        )

        expected.forEach { (code, description) ->
            assertEquals("Unexpected description for weather code $code", description, weatherDescription(code))
        }
    }

    @Test
    fun unknownWeatherCodesUseTheSafeFallbackDescription() {
        assertEquals("Weather conditions", weatherDescription(-1))
        assertEquals("Weather conditions", weatherDescription(100))
    }
}
