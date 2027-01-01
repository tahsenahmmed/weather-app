package com.atmos.weather.data

import io.ktor.client.HttpClient
import io.ktor.client.engine.mock.MockEngine
import io.ktor.client.engine.mock.respond
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import io.ktor.http.headersOf
import io.ktor.serialization.kotlinx.json.json
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Test

class AirQualityApiTest {
    @Test
    fun requestsCurrentPollutantsForSelectedCoordinates() = runBlocking {
        val client = HttpClient(MockEngine { request ->
            assertEquals("23.8103", request.url.parameters["latitude"])
            assertEquals("90.4125", request.url.parameters["longitude"])
            assertEquals("auto", request.url.parameters["timezone"])
            assertEquals("/v1/air-quality", request.url.encodedPath)
            respond(
                content = """{"current":{"time":"2027-01-01T12:00","us_aqi":84,"european_aqi":32,"pm2_5":18.4,"pm10":29.1,"carbon_monoxide":220.0,"nitrogen_dioxide":12.0,"sulphur_dioxide":3.0,"ozone":44.0}}""",
                status = HttpStatusCode.OK,
                headers = headersOf(HttpHeaders.ContentType, "application/json")
            )
        }) {
            install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true }) }
        }

        val result = AirQualityApi(client).current(23.8103, 90.4125)
        assertEquals(84.0, result.current.usAqi!!, 0.0)
        assertEquals(18.4, result.current.pm25!!, 0.0)
        client.close()
    }

    @Test
    fun mapsUsAqiBandsToReadableLevels() {
        assertEquals(AirQualityLevel.GOOD, airQualityLevel(25.0))
        assertEquals(AirQualityLevel.FAIR, airQualityLevel(75.0))
        assertEquals(AirQualityLevel.MODERATE, airQualityLevel(125.0))
        assertEquals(AirQualityLevel.POOR, airQualityLevel(175.0))
        assertEquals(AirQualityLevel.VERY_POOR, airQualityLevel(250.0))
        assertEquals(AirQualityLevel.EXTREMELY_POOR, airQualityLevel(350.0))
        assertEquals(null, airQualityLevel(null))
    }
}
