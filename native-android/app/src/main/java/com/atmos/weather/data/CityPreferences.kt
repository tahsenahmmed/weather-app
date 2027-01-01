package com.atmos.weather.data

import android.content.Context
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.first

private val Context.atmosDataStore by preferencesDataStore(name = "atmos_preferences")

object CityPreferences {
    private val nameKey = stringPreferencesKey("selected_city_name")
    private val countryKey = stringPreferencesKey("selected_city_country")
    private val adminKey = stringPreferencesKey("selected_city_admin1")
    private val latitudeKey = doublePreferencesKey("selected_city_latitude")
    private val longitudeKey = doublePreferencesKey("selected_city_longitude")

    suspend fun load(context: Context): GeoCity? {
        val values = context.atmosDataStore.data.first()
        val name = values[nameKey] ?: return null
        val country = values[countryKey] ?: return null
        val latitude = values[latitudeKey] ?: return null
        val longitude = values[longitudeKey] ?: return null
        if (!latitude.isFinite() || !longitude.isFinite()) return null
        return GeoCity(name, country, values[adminKey], latitude, longitude)
    }

    suspend fun save(context: Context, city: GeoCity) {
        context.atmosDataStore.edit { values ->
            values[nameKey] = city.name
            values[countryKey] = city.country
            values[adminKey] = city.admin1.orEmpty()
            values[latitudeKey] = city.latitude
            values[longitudeKey] = city.longitude
        }
    }
}
