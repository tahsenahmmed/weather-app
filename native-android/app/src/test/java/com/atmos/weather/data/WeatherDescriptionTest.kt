package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Test

class WeatherDescriptionTest {
    @Test fun clearSkyIsMapped() {
        assertEquals("Clear sky", weatherDescription(0))
    }

    @Test fun cloudCoverIsMapped() {
        assertEquals("Partly cloudy", weatherDescription(2))
        assertEquals("Overcast", weatherDescription(3))
    }

    @Test fun rainCodesAreMapped() {
        assertEquals("Drizzle", weatherDescription(53))
        assertEquals("Rain", weatherDescription(63))
        assertEquals("Rain showers", weatherDescription(81))
    }

    @Test fun snowAndThunderstormAreMapped() {
        assertEquals("Snow", weatherDescription(75))
        assertEquals("Thunderstorms", weatherDescription(95))
    }

    @Test fun unknownCodeHasSafeFallback() {
        assertEquals("Thunderstorms", weatherDescription(999))
    }
}
