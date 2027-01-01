package com.atmos.weather.data

import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

class AirQualityModelsTest {
    private val json = Json { ignoreUnknownKeys = true }

    @Test
    fun decodesCurrentAndHourlyPollutantSeries() {
        val response = json.decodeFromString<AirQualityResponse>(
            """
            {
              "current": {
                "time": "2027-01-01T12:00",
                "european_aqi": 72,
                "us_aqi": 84,
                "pm2_5": 18.4,
                "pm10": 27.1,
                "carbon_monoxide": 210,
                "nitrogen_dioxide": 12,
                "sulphur_dioxide": 3,
                "ozone": 44
              },
              "hourly": {
                "time": ["2027-01-01T12:00", "2027-01-01T13:00"],
                "european_aqi": [72, 75],
                "us_aqi": [84, 88],
                "pm2_5": [18.4, 20.1],
                "pm10": [27.1, 29.0],
                "carbon_monoxide": [210, 215],
                "nitrogen_dioxide": [12, 13],
                "sulphur_dioxide": [3, 4],
                "ozone": [44, 46]
              }
            }
            """.trimIndent()
        )
        assertEquals(84.0, response.current.usAqi!!, 0.0)
        assertEquals(2, response.hourly!!.time.size)
        assertEquals(20.1, response.hourly.pm25!![1]!!, 0.0)
        assertEquals(88.0, response.hourly.usAqi!![1]!!, 0.0)
        assertNotNull(response.hourly.ozone)
    }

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
