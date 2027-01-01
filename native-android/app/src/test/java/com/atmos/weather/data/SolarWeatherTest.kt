package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Test

class SolarWeatherTest {
    @Test fun daylightDurationHandlesNormalAndMidnightTimes() {
        assertEquals("12h 0m", daylightDuration("06:00", "18:00"))
        assertEquals("11h 42m", daylightDuration("05:42", "17:24"))
        assertEquals("0h 0m", daylightDuration("18:00", "06:00"))
    }

    @Test fun uvRiskCategoriesUseStandardThresholds() {
        assertEquals("Low", uvCategory(0.0))
        assertEquals("Moderate", uvCategory(3.0))
        assertEquals("High", uvCategory(6.0))
        assertEquals("Very high", uvCategory(8.0))
        assertEquals("Extreme", uvCategory(11.0))
    }
}
