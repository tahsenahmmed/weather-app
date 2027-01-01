package com.atmos.weather.data

import android.content.Context
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.first
import org.json.JSONArray
import org.json.JSONObject

private val Context.atmosDataStore by preferencesDataStore(name = "atmos_preferences")

object CityPreferences {
    private val nameKey = stringPreferencesKey("selected_city_name")
    private val countryKey = stringPreferencesKey("selected_city_country")
    private val adminKey = stringPreferencesKey("selected_city_admin1")
    private val latitudeKey = doublePreferencesKey("selected_city_latitude")
    private val longitudeKey = doublePreferencesKey("selected_city_longitude")
    private val savedCitiesKey = stringPreferencesKey("saved_cities")

    suspend fun load(context: Context): GeoCity? {
        val values = context.atmosDataStore.data.first()
        val name = values[nameKey] ?: return null
        val country = values[countryKey] ?: return null
        val latitude = values[latitudeKey] ?: return null
        val longitude = values[longitudeKey] ?: return null
        if (!latitude.isFinite() || !longitude.isFinite()) return null
        return GeoCity(name, country, values[adminKey], latitude, longitude)
    }

    suspend fun loadSavedCities(context: Context, fallback: GeoCity): List<GeoCity> {
        val values = context.atmosDataStore.data.first()
        val saved = runCatching {
            val array = JSONArray(values[savedCitiesKey].orEmpty())
            (0 until array.length()).mapNotNull { index ->
                val item = array.optJSONObject(index) ?: return@mapNotNull null
                val latitude = item.optDouble("latitude", Double.NaN)
                val longitude = item.optDouble("longitude", Double.NaN)
                val name = item.optString("name")
                val country = item.optString("country")
                if (name.isBlank() || country.isBlank() || !latitude.isFinite() || !longitude.isFinite()) null
                else GeoCity(name, country, item.optString("admin1").takeIf { it.isNotBlank() }, latitude, longitude)
            }
        }.getOrDefault(emptyList())
        return (listOf(fallback) + saved)
            .distinctBy { "${it.latitude},${it.longitude}" }
            .take(8)
    }

    suspend fun save(context: Context, city: GeoCity) {
        context.atmosDataStore.edit { values ->
            values[nameKey] = city.name
            values[countryKey] = city.country
            values[adminKey] = city.admin1.orEmpty()
            values[latitudeKey] = city.latitude
            values[longitudeKey] = city.longitude
            val saved = runCatching {
                val array = JSONArray(values[savedCitiesKey].orEmpty())
                (0 until array.length()).mapNotNull { index -> array.optJSONObject(index) }
            }.getOrDefault(emptyList())
            val current = JSONObject()
                .put("name", city.name)
                .put("country", city.country)
                .put("admin1", city.admin1.orEmpty())
                .put("latitude", city.latitude)
                .put("longitude", city.longitude)
            val next = JSONArray().put(current)
            saved.forEach { item ->
                val lat = item.optDouble("latitude", Double.NaN)
                val lon = item.optDouble("longitude", Double.NaN)
                if (lat.isFinite() && lon.isFinite() &&
                    (kotlin.math.abs(lat - city.latitude) > 0.0001 || kotlin.math.abs(lon - city.longitude) > 0.0001) &&
                    next.length() < 8
                ) next.put(item)
            }
            values[savedCitiesKey] = next.toString()
        }
    }
}
