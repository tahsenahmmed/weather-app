package com.atmos.weather.mono

import android.app.Application
import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

class MonoViewModel(app: Application) : AndroidViewModel(app) {
    private val prefs = app.getSharedPreferences("atmos_mono", Context.MODE_PRIVATE)

    var city by mutableStateOf(
        City(
            prefs.getString("city_name", "Dhaka") ?: "Dhaka",
            prefs.getString("city_lat", "23.8103")?.toDoubleOrNull() ?: 23.8103,
            prefs.getString("city_lon", "90.4125")?.toDoubleOrNull() ?: 90.4125
        )
    )
        private set

    var weather by mutableStateOf<Weather?>(null)
        private set
    var loading by mutableStateOf(false)
        private set
    var error by mutableStateOf<String?>(null)
        private set
    var searchResults by mutableStateOf<List<City>>(emptyList())
        private set
    var searching by mutableStateOf(false)
        private set
    var searchError by mutableStateOf<String?>(null)
        private set

    private var weatherJob: Job? = null
    private var searchJob: Job? = null

    init { refresh() }

    fun refresh() {
        weatherJob?.cancel()
        val requestedCity = city
        loading = true
        error = null
        weatherJob = viewModelScope.launch {
            try {
                weather = Api.weather(requestedCity)
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                error = "Couldn't update weather. Pull down to retry."
            } finally {
                if (requestedCity == city) loading = false
            }
        }
    }

    fun search(query: String) {
        searchJob?.cancel()
        searchResults = emptyList()
        searchError = null
        if (query.trim().length < 2) {
            searching = false
            return
        }
        searching = true
        searchJob = viewModelScope.launch {
            try {
                delay(280)
                searchResults = Api.search(query)
                if (searchResults.isEmpty()) searchError = "No matching places found."
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                searchError = "Search is unavailable. Try again."
            } finally {
                searching = false
            }
        }
    }

    fun clearSearch() {
        searchJob?.cancel()
        searching = false
        searchResults = emptyList()
        searchError = null
    }

    fun select(selected: City) {
        if (selected == city) return
        city = selected
        prefs.edit()
            .putString("city_name", selected.name)
            .putString("city_lat", selected.lat.toString())
            .putString("city_lon", selected.lon.toString())
            .apply()
        weather = null
        refresh()
    }
}
