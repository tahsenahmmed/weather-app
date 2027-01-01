package com.atmos.weather.data

import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

@Serializable
private data class ForecastCacheEntry(
    val schema: Int,
    val savedAtEpochMillis: Long,
    val forecast: WeatherResponse
)

class WeatherRepository(
    context: Context,
    private val api: OpenMeteoApi = OpenMeteoApi(),
    private val nowMillis: () -> Long = System::currentTimeMillis
) {
    private val preferences = context.applicationContext.getSharedPreferences(
        "atmos_weather_cache",
        Context.MODE_PRIVATE
    )
    private val json = Json { ignoreUnknownKeys = true }

    suspend fun getCachedForecast(latitude: Double, longitude: Double): WeatherResponse? =
        withContext(Dispatchers.IO) {
            val encoded = preferences.getString(
                WeatherCachePolicy.key(latitude, longitude),
                null
            ) ?: return@withContext null

            runCatching {
                val entry = json.decodeFromString<ForecastCacheEntry>(encoded)
                if (!WeatherCachePolicy.isUsable(
                        schema = entry.schema,
                        savedAtEpochMillis = entry.savedAtEpochMillis,
                        nowEpochMillis = nowMillis()
                    )
                ) {
                    null
                } else {
                    entry.forecast
                }
            }.getOrNull()
        }

    suspend fun getForecast(latitude: Double, longitude: Double): WeatherResponse {
        val forecast = api.forecast(latitude = latitude, longitude = longitude)
        withContext(Dispatchers.IO) {
            val entry = ForecastCacheEntry(
                schema = WeatherCachePolicy.SCHEMA_VERSION,
                savedAtEpochMillis = nowMillis(),
                forecast = forecast
            )
            preferences.edit()
                .putString(
                    WeatherCachePolicy.key(latitude, longitude),
                    json.encodeToString(entry)
                )
                .apply()
        }
        return forecast
    }
}
