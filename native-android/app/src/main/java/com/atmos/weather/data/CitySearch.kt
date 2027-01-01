package com.atmos.weather.data

import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.plugins.HttpTimeout
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.client.request.get
import io.ktor.client.request.parameter
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

@Serializable
data class CitySearchResponse(
    val results: List<CityResult> = emptyList()
)

@Serializable
data class CityResult(
    val id: Long? = null,
    val name: String,
    val latitude: Double,
    val longitude: Double,
    val country: String? = null,
    val admin1: String? = null,
    val timezone: String? = null
) {
    val displayName: String
        get() = listOfNotNull(name, admin1, country).distinct().joinToString(", ")
}

class CitySearchApi(
    private val client: HttpClient = createClient()
) {
    suspend fun search(query: String): List<CityResult> {
        val normalized = query.trim()
        if (normalized.length < 2) return emptyList()
        return client.get("https://geocoding-api.open-meteo.com/v1/search") {
            parameter("name", normalized)
            parameter("count", 8)
            parameter("language", "en")
            parameter("format", "json")
        }.body<CitySearchResponse>().results
    }

    companion object {
        private fun createClient() = HttpClient {
            expectSuccess = true
            install(HttpTimeout) {
                requestTimeoutMillis = 10_000
                connectTimeoutMillis = 7_000
                socketTimeoutMillis = 10_000
            }
            install(ContentNegotiation) {
                json(Json { ignoreUnknownKeys = true })
            }
        }
    }
}
