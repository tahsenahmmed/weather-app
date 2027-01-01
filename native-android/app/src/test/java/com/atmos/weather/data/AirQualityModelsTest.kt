package com.atmos.weather.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AirQualityModelsTest {
    @Test
    fun classifiesUsAqiAtEveryCategoryBoundary() {
        assertEquals(AirQualityLevel.GOOD, airQualityLevel(0.0))
        assertEquals(AirQualityLevel.GOOD, airQualityLevel(50.0))
        assertEquals(AirQualityLevel.FAIR, airQualityLevel(50.1))
        assertEquals(AirQualityLevel.FAIR, airQualityLevel(100.0))
        assertEquals(AirQualityLevel.MODERATE, airQualityLevel(100.1))
        assertEquals(AirQualityLevel.MODERATE, airQualityLevel(150.0))
        assertEquals(AirQualityLevel.POOR, airQualityLevel(150.1))
        assertEquals(AirQualityLevel.POOR, airQualityLevel(200.0))
        assertEquals(AirQualityLevel.VERY_POOR, airQualityLevel(200.1))
        assertEquals(AirQualityLevel.VERY_POOR, airQualityLevel(300.0))
        assertEquals(AirQualityLevel.EXTREMELY_POOR, airQualityLevel(300.1))
    }

    @Test
    fun rejectsMissingNegativeAndNonFiniteAqiValues() {
        assertNull(airQualityLevel(null))
        assertNull(airQualityLevel(-0.1))
        assertNull(airQualityLevel(Double.NaN))
        assertNull(airQualityLevel(Double.POSITIVE_INFINITY))
        assertNull(airQualityLevel(Double.NEGATIVE_INFINITY))
    }
}
