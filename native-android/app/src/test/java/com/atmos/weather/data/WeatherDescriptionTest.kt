package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Test

class WeatherDescriptionTest {
    @Test fun clearAndCloudCodesAreMapped() {
        assertEquals("Clear sky", weatherDescription(0))
        assertEquals("Partly cloudy", weatherDescription(2))
        assertEquals("Overcast", weatherDescription(3))
    }

    @Test fun precipitationCodesAreMapped() {
        assertEquals("Drizzle", weatherDescription(53))
        assertEquals("Rain", weatherDescription(63))
        assertEquals("Rain showers", weatherDescription(81))
        assertEquals("Snow", weatherDescription(75))
    }

    @Test fun unknownCodeUsesNeutralFallback() {
        assertEquals("Current conditions", weatherDescription(999))
    }
}
