package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class DailyForecastPointsTest {
    @Test
    fun mapsDailyMetricsByDateAndClampsProbability() {
        val points = dailyForecastPoints(fixture())
        assertEquals(2, points.size)
        assertEquals("2027-01-01", points[0].date)
        assertEquals(100, points[0].precipitationProbability)
        assertEquals(31.0, points[0].apparentMaxTemperature!!, 0.0)
        assertEquals(4.5, points[0].precipitationSum!!, 0.0)
        assertEquals("2027-01-01T06:30", points[0].sunrise)
    }

    @Test
    fun safelyHandlesMissingOrShortOptionalSeriesWithoutShiftingDates() {
        val points = dailyForecastPoints(fixture(includeOptional = false))
        assertEquals("2027-01-02", points[1].date)
        assertNull(points[1].apparentMaxTemperature)
        assertNull(points[1].precipitationSum)
        assertNull(points[1].uvIndexMax)
        assertNull(points[1].maxWindSpeed)
        assertNull(points[1].sunrise)
    }

    @Test
    fun limitsDaysAndRejectsNonPositiveLimit() {
        assertEquals(1, dailyForecastPoints(fixture(), limit = 1).size)
        assertEquals(emptyList<DailyForecastPoint>(), dailyForecastPoints(fixture(), limit = 0))
    }

    @Test
    fun clampsNegativePrecipitationProbabilityToZero() {
        val weather = fixture().copy(
            daily = fixture().daily.copy(precipitationProbability = listOf(-12, 35))
        )
        assertEquals(0, dailyForecastPoints(weather)[0].precipitationProbability)
    }

    @Test
    fun preservesEveryDateWhenRequiredMetricSeriesAreShort() {
        val weather = fixture().copy(
            daily = fixture().daily.copy(
                weatherCodes = listOf(1),
                maxTemperatures = listOf(30.0),
                minTemperatures = emptyList(),
                precipitationProbability = emptyList()
            )
        )
        val points = dailyForecastPoints(weather)
        assertEquals(listOf("2027-01-01", "2027-01-02"), points.map { it.date })
        assertNull(points[1].weatherCode)
        assertNull(points[1].maxTemperature)
        assertNull(points[1].minTemperature)
        assertNull(points[1].precipitationProbability)
    }

    private fun fixture(includeOptional: Boolean = true) = WeatherResponse(
        current = CurrentWeather(
            time = "2027-01-01T12:00",
            temperature = 27.0,
            humidity = 70,
            feelsLike = 27.0,
            isDay = 1,
            precipitation = 0.0,
            weatherCode = 0,
            windSpeed = 8.0
        ),
        hourly = HourlyWeather(
            time = listOf("2027-01-01T12:00"),
            temperatures = listOf(27.0),
            precipitationProbability = listOf(10),
            weatherCodes = listOf(0),
            uvIndex = listOf(4.0)
        ),
        daily = DailyWeather(
            time = listOf("2027-01-01", "2027-01-02"),
            weatherCodes = listOf(1, 2),
            maxTemperatures = listOf(30.0, 29.0),
            minTemperatures = listOf(20.0, 19.0),
            precipitationProbability = listOf(140, 35),
            sunrise = listOf("2027-01-01T06:30"),
            sunset = listOf("2027-01-01T17:30"),
            apparentMaxTemperatures = if (includeOptional) listOf(31.0) else null,
            apparentMinTemperatures = if (includeOptional) listOf(21.0) else null,
            uvIndexMax = if (includeOptional) listOf(8.0) else null,
            precipitationSum = if (includeOptional) listOf(4.5) else null,
            maxWindSpeed = if (includeOptional) listOf(18.0) else null,
            maxWindGusts = if (includeOptional) listOf(28.0) else null
        )
    )
}
