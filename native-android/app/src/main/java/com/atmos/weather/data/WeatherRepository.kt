package com.atmos.weather.data

import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

class WeatherRepository(
    context: Context,
    private val api: OpenMeteoApi = OpenMeteoApi()
) {
    private val preferences = context.applicationContext.getSharedPreferences(
        "atmos_weather_cache",
        Context.MODE_PRIVATE
    )
    private val json = Json { ignoreUnknownKeys = true }

    suspend fun getCachedForecast(latitude: Double, longitude: Double): WeatherResponse? =
        withContext(Dispatchers.IO) {
            preferences.getString(cacheKey(latitude, longitude), null)?.let { encoded ->
                runCatching { json.decodeFromString<WeatherResponse>(encoded) }.getOrNull()
            }
        }

    suspend fun getForecast(latitude: Double, longitude: Double): WeatherResponse {
        val forecast = api.forecast(latitude = latitude, longitude = longitude)
        withContext(Dispatchers.IO) {
            preferences.edit()
                .putString(cacheKey(latitude, longitude), json.encodeToString(forecast))
                .apply()
        }
        return forecast
    }

    private fun cacheKey(latitude: Double, longitude: Double) =
        "forecast_${latitude.toBits()}_${longitude.toBits()}"
}
