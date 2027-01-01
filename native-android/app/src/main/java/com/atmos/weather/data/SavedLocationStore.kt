package com.atmos.weather.data

import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

class SavedLocationStore(context: Context) {
    private val preferences = context.applicationContext.getSharedPreferences(
        "atmos_saved_locations",
        Context.MODE_PRIVATE
    )
    private val json = Json { ignoreUnknownKeys = true }

    suspend fun getLocations(): List<CityResult> = withContext(Dispatchers.IO) {
        preferences.getString(KEY_LOCATIONS, null)?.let { encoded ->
            runCatching { json.decodeFromString<List<CityResult>>(encoded) }.getOrNull()
        }.orEmpty()
    }

    suspend fun getSelectedLocation(): CityResult? = withContext(Dispatchers.IO) {
        preferences.getString(KEY_SELECTED_LOCATION, null)?.let { encoded ->
            runCatching { json.decodeFromString<CityResult>(encoded) }.getOrNull()
        }
    }

    suspend fun getFollowsDeviceLocation(): Boolean = withContext(Dispatchers.IO) {
        preferences.getBoolean(KEY_FOLLOW_DEVICE_LOCATION, false)
    }

    suspend fun setFollowsDeviceLocation(enabled: Boolean) = withContext(Dispatchers.IO) {
        preferences.edit().putBoolean(KEY_FOLLOW_DEVICE_LOCATION, enabled).apply()
    }

    suspend fun saveSelectedLocation(city: CityResult) = withContext(Dispatchers.IO) {
        preferences.edit()
            .putString(KEY_SELECTED_LOCATION, json.encodeToString(city))
            .apply()
    }

    suspend fun saveLocation(city: CityResult): List<CityResult> = withContext(Dispatchers.IO) {
        val updated = getLocationsUnsafe().filterNot {
            it.latitude == city.latitude && it.longitude == city.longitude
        }.plus(city).take(MAX_SAVED_LOCATIONS)
        preferences.edit().putString(KEY_LOCATIONS, json.encodeToString(updated)).apply()
        updated
    }

    suspend fun removeLocation(city: CityResult): List<CityResult> = withContext(Dispatchers.IO) {
        val updated = getLocationsUnsafe().filterNot {
            it.latitude == city.latitude && it.longitude == city.longitude
        }
        preferences.edit().putString(KEY_LOCATIONS, json.encodeToString(updated)).apply()
        updated
    }

    private fun getLocationsUnsafe(): List<CityResult> =
        preferences.getString(KEY_LOCATIONS, null)?.let { encoded ->
            runCatching { json.decodeFromString<List<CityResult>>(encoded) }.getOrNull()
        }.orEmpty()

    private companion object {
        const val KEY_LOCATIONS = "saved_city_locations"
        const val KEY_SELECTED_LOCATION = "selected_city_location"
        const val KEY_FOLLOW_DEVICE_LOCATION = "follow_device_location"
        const val MAX_SAVED_LOCATIONS = 12
    }
}
