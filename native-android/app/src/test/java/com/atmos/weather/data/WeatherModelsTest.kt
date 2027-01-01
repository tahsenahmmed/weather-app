package com.atmos.weather.data

import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Test

class WeatherModelsTest {
    private val json = Json { ignoreUnknownKeys = true }

    @Test
    fun decodesOpenMeteoCurrentWeatherFields() {
        val current = json.decodeFromString<CurrentWeather>(
            """
            {
              "time": "2027-01-01T12:00",
              "temperature_2m": 27.5,
              "relative_humidity_2m": 68,
              "dew_point_2m": 20.1,
              "apparent_temperature": 30.1,
              "uv_index": 5.2,
              "is_day": 1,
              "precipitation": 0.2,
              "weather_code": 61,
              "cloud_cover": 72,
              "visibility": 12000,
              "pressure_msl": 1008.4,
              "surface_pressure": 1004.2,
              "wind_speed_10m": 12.4,
              "wind_direction_10m": 180,
              "wind_gusts_10m": 21.0,
              "future_api_field": "ignored"
            }
            """.trimIndent()
        )
        assertEquals(27.5, current.temperature, 0.0)
        assertEquals(68, current.humidity)
        assertEquals(30.1, current.feelsLike, 0.0)
        assertEquals(5.2, current.uvIndex!!, 0.0)
        assertEquals(61, current.weatherCode)
        assertEquals(12.4, current.windSpeed, 0.0)
        assertEquals(1004.2, current.surfacePressure!!, 0.0)
    }

    @Test
    fun decodesFullHourlyAndDailyForecastPayload() {
        val response = json.decodeFromString<WeatherResponse>(
            """
            {
              "timezone": "Asia/Dhaka",
              "utc_offset_seconds": 21600,
              "current": {
                "time": "2027-01-01T12:00",
                "temperature_2m": 27.5,
                "relative_humidity_2m": 68,
                "apparent_temperature": 30.1,
                "is_day": 1,
                "precipitation": 0.2,
                "weather_code": 61,
                "wind_speed_10m": 12.4
              },
              "hourly": {
                "time": ["2027-01-01T12:00", "2027-01-01T13:00"],
                "temperature_2m": [27.5, 28.0],
                "relative_humidity_2m": [68, 65],
                "dew_point_2m": [20.0, 20.2],
                "apparent_temperature": [30.1, 30.5],
                "precipitation_probability": [30, 40],
                "precipitation": [0.2, 0.5],
                "rain": [0.2, 0.5],
                "showers": [0.0, 0.0],
                "snowfall": [0.0, 0.0],
                "weather_code": [61, 61],
                "wind_speed_10m": [12.4, 13.0],
                "wind_direction_10m": [180, 190],
                "wind_gusts_10m": [21.0, 22.0],
                "uv_index": [5.2, 6.0],
                "is_day": [1, 1]
              },
              "daily": {
                "time": ["2027-01-01"],
                "weather_code": [61],
                "temperature_2m_max": [29.0],
                "temperature_2m_min": [21.0],
                "apparent_temperature_max": [32.0],
                "apparent_temperature_min": [20.0],
                "sunrise": ["2027-01-01T06:42"],
                "sunset": ["2027-01-01T17:25"],
                "uv_index_max": [6.2],
                "precipitation_sum": [3.4],
                "precipitation_probability_max": [60],
                "wind_speed_10m_max": [18.0],
                "wind_gusts_10m_max": [28.0]
              }
            }
            """.trimIndent()
        )
        assertEquals("Asia/Dhaka", response.timezone)
        assertEquals(21600, response.utcOffsetSeconds)
        assertEquals(2, response.hourly.time.size)
        assertEquals(65, response.hourly.humidity!![1])
        assertEquals(13.0, response.hourly.windSpeed!![1], 0.0)
        assertEquals(22.0, response.hourly.windGusts!![1], 0.0)
        assertEquals(32.0, response.daily.apparentMaxTemperatures!![0], 0.0)
        assertEquals(3.4, response.daily.precipitationSum!![0], 0.0)
        assertNotNull(response.daily.uvIndexMax)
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
