package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WeatherInsightsTest {
    @Test
    fun detectsThunderstormAndHeavyRainWarnings() {
        val storm = fixture(
            codes = listOf(3, 95),
            probabilities = listOf(10, 70)
        )
        assertEquals("Thunderstorm possible · expected around 2 AM", buildWeatherInsights(storm).warning)

        val heavyRain = fixture(
            codes = listOf(3, 65),
            probabilities = listOf(10, 80)
        )
        assertEquals("Heavy rain possible · expected around 2 AM", buildWeatherInsights(heavyRain).warning)
    }

    @Test
    fun detectsExtremeHeatWhenNoEarlierHazardExists() {
        val weather = fixture(
            currentTemperature = 39.0,
            codes = listOf(0, 0),
            probabilities = listOf(0, 0)
        )
        assertEquals("Extreme heat conditions · current temperature 39°", buildWeatherInsights(weather).warning)
    }

    @Test
    fun buildsTwelveHourRainOutlookAndPeak() {
        val weather = fixture(
            codes = listOf(3, 61, 63, 3),
            probabilities = listOf(5, 35, 75, 10)
        )
        val result = buildWeatherInsights(weather)
        assertEquals(75, result.peakProbability)
        assertEquals("2027-01-01T02:00", result.firstLikelyRainTime)
        assertEquals(4, result.nextHours.size)
        assertEquals("Rain is likely within the next few hours.", result.alert.headline)
    }

    @Test
    fun doesNotCreateWarningForOrdinaryConditions() {
        val result = buildWeatherInsights(fixture(codes = listOf(0, 2), probabilities = listOf(0, 10)))
        assertNull(result.warning)
        assertEquals("No significant precipitation is expected soon.", result.alert.headline)
    }

    private fun fixture(
        currentTemperature: Double = 27.0,
        codes: List<Int>,
        probabilities: List<Int>
    ) = WeatherResponse(
        current = CurrentWeather(
            time = "2027-01-01T00:00",
            temperature = currentTemperature,
            humidity = 70,
            feelsLike = currentTemperature,
            isDay = 1,
            precipitation = 0.0,
            weatherCode = 0,
            windSpeed = 8.0
        ),
        hourly = HourlyWeather(
            time = listOf("2027-01-01T01:00", "2027-01-01T02:00", "2027-01-01T03:00", "2027-01-01T04:00").take(codes.size),
            temperatures = List(codes.size) { 27.0 },
            precipitationProbability = probabilities,
            weatherCodes = codes,
            uvIndex = List(codes.size) { 0.0 }
        ),
        daily = DailyWeather(
            time = listOf("2027-01-01"),
            weatherCodes = listOf(0),
            maxTemperatures = listOf(28.0),
            minTemperatures = listOf(20.0),
            precipitationProbability = listOf(10),
            sunrise = listOf("2027-01-01T06:30"),
            sunset = listOf("2027-01-01T17:30")
        )
    )
}
