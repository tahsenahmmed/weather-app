package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class HourlyForecastPointsTest {
    @Test
    fun startsAtCurrentHourAndLimitsWindow() {
        val result = hourlyForecastPoints(fixture(), limit = 2)
        assertEquals(listOf(1, 2), result.map { it.sourceIndex })
        assertEquals(2, result.size)
    }

    @Test
    fun safelyHandlesShortOptionalSeriesAndClampsProbability() {
        val result = hourlyForecastPoints(fixture(probabilities = listOf(15, 35, 140)))
        assertEquals(100, result[1].precipitationProbability)
        assertNull(result[1].windSpeed)
        assertNull(result[1].humidity)
    }

    @Test
    fun returnsEmptyWhenCurrentTimeIsAfterForecastWindow() {
        assertEquals(emptyList<HourlyForecastPoint>(), hourlyForecastPoints(fixture(currentTime = "2027-01-02T00:00")))
    }

    @Test
    fun rejectsNonPositiveLimit() {
        assertEquals(emptyList<HourlyForecastPoint>(), hourlyForecastPoints(fixture(), limit = 0))
    }

    private fun fixture(
        currentTime: String = "2027-01-01T01:00",
        probabilities: List<Int> = listOf(5, 35, 75, 10)
    ) = WeatherResponse(
        current = CurrentWeather(
            time = currentTime,
            temperature = 27.0,
            humidity = 70,
            feelsLike = 27.0,
            isDay = 1,
            precipitation = 0.0,
            weatherCode = 0,
            windSpeed = 8.0
        ),
        hourly = HourlyWeather(
            time = listOf("2027-01-01T00:00", "2027-01-01T01:00", "2027-01-01T02:00", "2027-01-01T03:00"),
            temperatures = listOf(26.0, 27.0, 28.0, 29.0),
            precipitationProbability = probabilities,
            weatherCodes = listOf(0, 1, 2, 3),
            uvIndex = listOf(0.0, 0.0, 1.0, 2.0)
        ),
        daily = DailyWeather(
            time = listOf("2027-01-01"),
            weatherCodes = listOf(0),
            maxTemperatures = listOf(29.0),
            minTemperatures = listOf(20.0),
            precipitationProbability = listOf(10),
            sunrise = listOf("2027-01-01T06:30"),
            sunset = listOf("2027-01-01T17:30")
        )
    )
}
