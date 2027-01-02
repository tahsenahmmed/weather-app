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
    private val store = Store(app)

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
    var savedCities by mutableStateOf(store.savedCities())
        private set
    var fahrenheit by mutableStateOf(store.fahrenheit)
        private set
    val shownWeather: Weather? get() = weather?.let { if (fahrenheit) it.toFahrenheit() else it }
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
    var locationMessage by mutableStateOf<String?>(null)
        private set
    var freshness by mutableStateOf<String?>(null)
        private set

    private var weatherJob: Job? = null
    private var searchJob: Job? = null
    private var weatherRequest = 0L
    private var searchRequest = 0L

    init { refresh() }

    fun refresh() {
        weatherJob?.cancel()
        val requestedCity = city
        val request = ++weatherRequest
        loading = true
        error = null
        val cached = store.loadWeather(requestedCity)
            ?.takeIf { System.currentTimeMillis() - it.savedAt in 0..(6 * 60 * 60 * 1000L) }
        if (weather == null && cached != null) weather = cached.weather
        if (cached != null) freshness = "Saved · ${clock(cached.savedAt)}"
        weatherJob = viewModelScope.launch {
            try {
                val fresh = Api.weather(requestedCity)
                if (request == weatherRequest && requestedCity == city) {
                    weather = fresh
                    store.saveWeather(requestedCity, fresh)
                    freshness = "Updated · ${clock(System.currentTimeMillis())}"
                }
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                if (request == weatherRequest && requestedCity == city) {
                    error = cached?.let { "Offline · saved ${clock(it.savedAt)}" }
                        ?: "Couldn't update weather. Pull down to retry."
                }
            } finally {
                if (request == weatherRequest && requestedCity == city) loading = false
            }
        }
    }

    fun search(query: String) {
        searchJob?.cancel()
        val request = ++searchRequest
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
                val found = Api.search(query)
                if (request == searchRequest) {
                    searchResults = found
                    if (found.isEmpty()) searchError = "No matching places found."
                }
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                if (request == searchRequest) searchError = "Search is unavailable. Try again."
            } finally {
                if (request == searchRequest) searching = false
            }
        }
    }

    fun clearSearch() {
        searchJob?.cancel()
        searchRequest++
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

    fun toggleSavedCity() {
        savedCities = if (city in savedCities) savedCities - city else (savedCities + city).takeLast(12)
        store.saveCities(savedCities)
    }

    fun useFahrenheit(enabled: Boolean) {
        fahrenheit = enabled
        store.fahrenheit = enabled
    }

    fun updateLocationMessage(message: String?) { locationMessage = message }
}
