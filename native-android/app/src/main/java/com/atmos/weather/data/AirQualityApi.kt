package com.atmos.weather.data

import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.plugins.HttpTimeout
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.client.request.get
import io.ktor.client.request.parameter
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json

class AirQualityApi(
    private val client: HttpClient = createHttpClient()
) {
    suspend fun current(latitude: Double, longitude: Double): AirQualityResponse {
        requireValidCoordinates(latitude, longitude)
        return client.get("$BASE_URL/v1/air-quality") {
            parameter("latitude", latitude)
            parameter("longitude", longitude)
            parameter(
                "current",
                "european_aqi,us_aqi,pm10,pm2_5,carbon_monoxide,nitrogen_dioxide,sulphur_dioxide,ozone"
            )
            parameter(
                "hourly",
                "european_aqi,us_aqi,pm10,pm2_5,carbon_monoxide,nitrogen_dioxide,sulphur_dioxide,ozone"
            )
            parameter("forecast_days", 2)
            parameter("timezone", "auto")
        }.body()
    }

    companion object {
        private const val BASE_URL = "https://air-quality-api.open-meteo.com"

        private fun createHttpClient() = HttpClient {
            expectSuccess = true
            install(HttpTimeout) {
                requestTimeoutMillis = 12_000
                connectTimeoutMillis = 8_000
                socketTimeoutMillis = 12_000
            }
            install(ContentNegotiation) {
                json(Json { ignoreUnknownKeys = true })
            }
        }
    }
}
