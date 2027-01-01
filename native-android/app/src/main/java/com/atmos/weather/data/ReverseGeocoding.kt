package com.atmos.weather.data

import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.plugins.HttpTimeout
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.client.request.get
import io.ktor.client.request.header
import io.ktor.client.request.parameter
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

@Serializable
data class ReverseGeocodingResponse(
    val address: ReverseGeocodingAddress = ReverseGeocodingAddress(),
    @SerialName("display_name") val displayName: String? = null
)

@Serializable
data class ReverseGeocodingAddress(
    val city: String? = null,
    val town: String? = null,
    val village: String? = null,
    val municipality: String? = null,
    val suburb: String? = null,
    val county: String? = null,
    val state: String? = null,
    val country: String? = null
)

data class ResolvedWeatherLocation(
    val name: String,
    val country: String?,
    val admin1: String?
)

class ReverseGeocodingApi(
    private val client: HttpClient = createClient()
) {
    suspend fun reverse(latitude: Double, longitude: Double): ResolvedWeatherLocation {
        requireValidCoordinates(latitude, longitude)
        val result = client.get("https://nominatim.openstreetmap.org/reverse") {
            header("User-Agent", "AtmosWeather/1.0 (Android)")
            header("Accept-Language", "en")
            parameter("format", "jsonv2")
            parameter("lat", latitude)
            parameter("lon", longitude)
            parameter("zoom", 10)
            parameter("addressdetails", 1)
        }.body<ReverseGeocodingResponse>()

        val address = result.address
        val name = listOf(
            address.city,
            address.town,
            address.village,
            address.municipality,
            address.suburb,
            address.county
        ).firstOrNull { !it.isNullOrBlank() } ?: "Current area"

        return ResolvedWeatherLocation(
            name = name,
            country = address.country,
            admin1 = address.state
        )
    }

    companion object {
        private fun createClient() = HttpClient {
            expectSuccess = true
            install(HttpTimeout) {
                requestTimeoutMillis = 10_000
                connectTimeoutMillis = 8_000
                socketTimeoutMillis = 10_000
            }
            install(ContentNegotiation) {
                json(Json { ignoreUnknownKeys = true })
            }
        }
    }
}
