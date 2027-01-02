package com.atmos.weather.mono

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

class FeaturesTest {
    @Test fun celsiusToFahrenheitUsesStandardConversion() {
        assertEquals(32, fahrenheit(0))
        assertEquals(212, fahrenheit(100))
        assertEquals(77, fahrenheit(25))
    }

    @Test fun fahrenheitConversionCoversCurrentHourlyAndDailyValues() {
        val weather = Weather(0, 10, 50, 12, 1013, 0,
            listOf(Hour("2027-01-02T10:00", 0, 0, 0)),
            listOf(Day("2027-01-02", -10, 10, 0, 0, "06:00", "18:00")),
            null, null, null)
        val converted = weather.toFahrenheit()
        assertEquals(32, converted.temp)
        assertEquals(50, converted.feels)
        assertEquals(32, converted.hours.single().temp)
        assertEquals(14, converted.days.single().min)
        assertEquals(50, converted.days.single().max)
    }

    @Test fun rainAlertIgnoresLowProbabilityAndClearWeather() {
        assertNull(rainAlert(listOf(Hour("2027-01-02T10:00", 20, 10, 0))))
    }

    @Test fun rainAlertWarnsForRainAndThunderstorms() {
        assertNotNull(rainAlert(listOf(Hour("2027-01-02T10:00", 20, 80, 61))))
        assertNotNull(rainAlert(listOf(Hour("2027-01-02T10:00", 20, 5, 95))))
    }

    @Test fun rainAlertOnlyInspectsTheNextTwelveForecastHours() {
        val dry = List(12) { Hour("2027-01-02T${10 + it}:00", 20, 0, 0) }
        assertNull(rainAlert(dry + Hour("2027-01-03T10:00", 20, 100, 95)))
    }
}
