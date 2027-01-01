package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Test

class WeatherUnitsTest {
    @Test
    fun temperatureConvertsCelsiusToFahrenheit() {
        assertEquals("32°F", formatTemperature(0.0, TemperatureUnit.FAHRENHEIT))
        assertEquals("68°F", formatTemperature(20.0, TemperatureUnit.FAHRENHEIT))
        assertEquals("20°C", formatTemperature(20.0, TemperatureUnit.CELSIUS))
    }

    @Test
    fun windSpeedConvertsKilometersPerHourToMilesPerHour() {
        assertEquals("62 mph", formatWindSpeed(100.0, WindUnit.MILES_PER_HOUR))
        assertEquals("100 km/h", formatWindSpeed(100.0, WindUnit.KILOMETERS_PER_HOUR))
    }

    @Test
    fun pressureConvertsHectopascalsToInchesOfMercury() {
        assertEquals("29.92 inHg", formatPressure(1013.25, PressureUnit.INCHES_OF_MERCURY))
        assertEquals("1013 hPa", formatPressure(1013.25, PressureUnit.HECTOPASCAL))
    }

    @Test
    fun visibilityConvertsMetersToMiles() {
        assertEquals("6 mi", formatVisibility(10000.0, VisibilityUnit.MILES))
        assertEquals("10 km", formatVisibility(10000.0, VisibilityUnit.KILOMETERS))
    }
}
