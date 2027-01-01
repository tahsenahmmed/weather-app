package com.atmos.weather.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.atmos.weather.data.WeatherRepository
import com.atmos.weather.data.WeatherResponse
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

data class WeatherUiState(
    val isLoading: Boolean = true,
    val weather: WeatherResponse? = null,
    val error: String? = null
)

class WeatherViewModel(
    application: Application
) : AndroidViewModel(application) {
    private val repository = WeatherRepository(application)
    private val _uiState = MutableStateFlow(WeatherUiState())
    val uiState: StateFlow<WeatherUiState> = _uiState.asStateFlow()

    init {
        refresh()
    }

    fun refresh(latitude: Double = 23.8103, longitude: Double = 90.4125) {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true, error = null)
            try {
                val cached = repository.getCachedForecast(latitude, longitude)
                if (cached != null && _uiState.value.weather == null) {
                    _uiState.value = _uiState.value.copy(weather = cached)
                }
                val fresh = repository.getForecast(latitude, longitude)
                _uiState.value = WeatherUiState(isLoading = false, weather = fresh)
            } catch (exception: CancellationException) {
                throw exception
            } catch (exception: Exception) {
                _uiState.value = _uiState.value.copy(
                    isLoading = false,
                    error = exception.message ?: "Unable to load weather. Check your connection."
                )
            }
        }
    }
}
