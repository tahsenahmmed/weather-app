package com.atmos.weather.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.atmos.weather.data.AirQualityApi
import com.atmos.weather.data.AirQualityResponse
import com.atmos.weather.data.WeatherRepository
import com.atmos.weather.data.WeatherResponse
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

data class WeatherUiState(
    val location: String = "Dhaka",
    val loading: Boolean = true,
    val weather: WeatherResponse? = null,
    val air: AirQualityResponse? = null,
    val error: String? = null,
    val airUnavailable: Boolean = false
)

class WeatherViewModel(application: Application) : AndroidViewModel(application) {
    private val repository = WeatherRepository(application)
    private val airApi = AirQualityApi()
    private val latitude = 23.8103
    private val longitude = 90.4125
    private val mutableState = MutableStateFlow(WeatherUiState())
    val uiState = mutableState.asStateFlow()

    init { refresh() }

    fun refresh() {
        viewModelScope.launch {
            val cached = runCatching { repository.getCachedForecast(latitude, longitude) }.getOrNull()
            if (cached != null) mutableState.value = mutableState.value.copy(weather = cached, loading = false, error = null)
            else mutableState.value = mutableState.value.copy(loading = true, error = null)

            launch {
                try {
                    val result = airApi.current(latitude, longitude)
                    mutableState.value = mutableState.value.copy(air = result, airUnavailable = false)
                } catch (error: CancellationException) {
                    throw error
                } catch (_: Exception) {
                    mutableState.value = mutableState.value.copy(airUnavailable = true)
                }
            }

            try {
                val result = repository.getForecast(latitude, longitude)
                mutableState.value = mutableState.value.copy(weather = result, loading = false, error = null)
            } catch (error: CancellationException) {
                throw error
            } catch (_: Exception) {
                val message = if (mutableState.value.weather == null) {
                    "Weather could not load. Check your connection and retry."
                } else {
                    "Showing the saved forecast. Refresh when you are online."
                }
                mutableState.value = mutableState.value.copy(loading = false, error = message)
            }
        }
    }
}
