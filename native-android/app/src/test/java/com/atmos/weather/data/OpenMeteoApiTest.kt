package com.atmos.weather.data

import io.ktor.client.HttpClient
import io.ktor.client.engine.mock.MockEngine
import io.ktor.client.engine.mock.respond
import io.ktor.client.plugins.ServerResponseException
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import io.ktor.http.headersOf
import io.ktor.serialization.kotlinx.json.json
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assert.assertThrows
import org.junit.Test

class OpenMeteoApiTest {
    @Test
    fun forecastRequestsSevenDaysForSelectedCoordinatesAndParsesResponse() = runBlocking {
        val engine = MockEngine { request ->
            assertEquals("23.8103", request.url.parameters["latitude"])
            assertEquals("90.4125", request.url.parameters["longitude"])
            assertEquals("7", request.url.parameters["forecast_days"])
            assertEquals("auto", request.url.parameters["timezone"])
            assertEquals("/v1/forecast", request.url.encodedPath)
            val currentFields = request.url.parameters["current"].orEmpty()
            listOf("dew_point_2m", "cloud_cover", "pressure_msl", "visibility", "wind_direction_10m", "wind_gusts_10m").forEach { field ->
                assertTrue("Missing current field: $field", currentFields.contains(field))
            }

            respond(
                content = """
                    {
                      "current": {
                        "temperature_2m": 29.5,
                        "relative_humidity_2m": 72,
                        "apparent_temperature": 34.1,
                        "is_day": 1,
                        "precipitation": 0.0,
                        "weather_code": 2,
                        "wind_speed_10m": 8.4,
                        "dew_point_2m": 22.1,
                        "cloud_cover": 45,
                        "pressure_msl": 1012.6,
                        "visibility": 12000,
                        "wind_direction_10m": 135,
                        "wind_gusts_10m": 18.7
                      },
                      "hourly": {
                        "time": ["2027-01-01T12:00"],
                        "temperature_2m": [29.5],
                        "precipitation_probability": [10],
                        "weather_code": [2],
                        "uv_index": [5.0]
                      },
                      "daily": {
                        "time": ["2027-01-01"],
                        "weather_code": [2],
                        "temperature_2m_max": [31.0],
                        "temperature_2m_min": [24.0],
                        "precipitation_probability_max": [20],
                        "sunrise": ["2027-01-01T06:30"],
                        "sunset": ["2027-01-01T17:30"]
                      }
                    }
                """.trimIndent(),
                status = HttpStatusCode.OK,
                headers = headersOf(HttpHeaders.ContentType, "application/json")
            )
        }
        val client = HttpClient(engine) {
            install(ContentNegotiation) {
                json(Json { ignoreUnknownKeys = true })
            }
        }

        val result = OpenMeteoApi(client).forecast(23.8103, 90.4125)

        assertEquals(29.5, result.current.temperature, 0.0)
        assertEquals(72, result.current.humidity)
        assertEquals(2, result.current.weatherCode)
        assertEquals(22.1, result.current.dewPoint!!, 0.0)
        assertEquals(45, result.current.cloudCover)
        assertEquals(1012.6, result.current.pressure!!, 0.0)
        assertEquals(12000.0, result.current.visibility!!, 0.0)
        assertEquals(135, result.current.windDirection)
        assertEquals(18.7, result.current.windGusts!!, 0.0)
        assertEquals(31.0, result.daily.maxTemperatures.first(), 0.0)
        client.close()
    }

    @Test
    fun serverErrorIsNotDecodedAsWeatherData() = runBlocking {
        val client = HttpClient(
            MockEngine {
                respond(
                    content = """{"reason":"temporary service failure"}""",
                    status = HttpStatusCode.ServiceUnavailable,
                    headers = headersOf(HttpHeaders.ContentType, "application/json")
                )
            }
        ) {
            expectSuccess = true
            install(ContentNegotiation) {
                json(Json { ignoreUnknownKeys = true })
            }
        }

        assertThrows(ServerResponseException::class.java) {
            runBlocking { OpenMeteoApi(client).forecast(23.8103, 90.4125) }
        }
        client.close()
    }
}
