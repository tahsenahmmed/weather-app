package com.atmos.weather.data

import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Test

class WeatherModelsTest {
    private val json = Json { ignoreUnknownKeys = true }

    @Test
    fun decodesOpenMeteoCurrentWeatherFields() {
        val current = json.decodeFromString<CurrentWeather>(
            """
            {
              "temperature_2m": 27.5,
              "relative_humidity_2m": 68,
              "apparent_temperature": 30.1,
              "is_day": 1,
              "precipitation": 0.2,
              "weather_code": 61,
              "wind_speed_10m": 12.4,
              "future_api_field": "ignored"
            }
            """.trimIndent()
        )

        assertEquals(27.5, current.temperature, 0.0)
        assertEquals(68, current.humidity)
        assertEquals(30.1, current.feelsLike, 0.0)
        assertEquals(61, current.weatherCode)
        assertEquals(12.4, current.windSpeed, 0.0)
    }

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
