package com.atmos.weather.data

import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.plugins.HttpTimeout
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.client.request.get
import io.ktor.client.request.parameter
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json

class OpenMeteoApi(
    private val client: HttpClient = createHttpClient()
) {
    suspend fun forecast(latitude: Double, longitude: Double): WeatherResponse {
        requireValidCoordinates(latitude, longitude)
        return client.get("${BASE_URL}/v1/forecast") {
            parameter("latitude", latitude)
            parameter("longitude", longitude)
            parameter(
                "current",
                "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m,dew_point_2m,cloud_cover,pressure_msl,visibility,wind_direction_10m,wind_gusts_10m"
            )
            parameter(
                "hourly",
                "temperature_2m,precipitation_probability,weather_code,uv_index"
            )
            parameter(
                "daily",
                "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
            )
            parameter("forecast_days", 7)
            parameter("timezone", "auto")
        }.body()
    }

    companion object {
        private const val BASE_URL = "https://api.open-meteo.com"

        private fun createHttpClient() = HttpClient {
            expectSuccess = true
            install(HttpTimeout) {
                requestTimeoutMillis = 15_000
                connectTimeoutMillis = 10_000
                socketTimeoutMillis = 15_000
            }
            install(ContentNegotiation) {
                json(
                    Json {
                        ignoreUnknownKeys = true
                        isLenient = false
                    }
                )
            }
        }
    }
}
