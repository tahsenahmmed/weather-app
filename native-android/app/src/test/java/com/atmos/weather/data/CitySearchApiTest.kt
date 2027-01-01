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
import org.junit.Assert.assertTrue
import org.junit.Test

class CitySearchApiTest {
    @Test
    fun searchesEnglishCityResultsAndBuildsReadableLocationName() = runBlocking {
        val client = HttpClient(MockEngine { request ->
            assertEquals("Dhaka", request.url.parameters["name"])
            assertEquals("8", request.url.parameters["count"])
            assertEquals("en", request.url.parameters["language"])
            respond(
                """{"results":[{"id":1,"name":"Dhaka","latitude":23.8103,"longitude":90.4125,"country":"Bangladesh","admin1":"Dhaka Division","timezone":"Asia/Dhaka"}]}""",
                HttpStatusCode.OK,
                headersOf(HttpHeaders.ContentType, "application/json")
            )
        }) {
            install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true }) }
        }

        val result = CitySearchApi(client).search(" Dhaka ").single()
        assertEquals(23.8103, result.latitude, 0.0)
        assertEquals(90.4125, result.longitude, 0.0)
        assertEquals("Dhaka, Dhaka Division, Bangladesh", result.displayName)
        client.close()
    }

    @Test
    fun doesNotSendQueriesShorterThanTwoCharacters() = runBlocking {
        val client = HttpClient(MockEngine {
            error("A short query should not make a network request")
        })
        assertTrue(CitySearchApi(client).search("D").isEmpty())
        client.close()
    }
}
