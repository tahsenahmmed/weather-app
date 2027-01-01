package com.atmos.weather.ui

import android.Manifest
import android.app.Application
import android.content.pm.PackageManager
import androidx.core.content.ContextCompat
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.atmos.weather.data.AirQualityApi
import com.atmos.weather.data.AirQualityResponse
import com.atmos.weather.data.CityResult
import com.atmos.weather.data.CitySearchApi
import com.atmos.weather.data.DeviceLocationProvider
import com.atmos.weather.data.SavedLocationStore
import com.atmos.weather.data.ReverseGeocodingApi
import com.atmos.weather.data.WeatherRepository
import com.atmos.weather.data.WeatherUnitPreferences
import com.atmos.weather.data.WeatherUnitStore
import com.atmos.weather.data.WeatherResponse
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

private val DEFAULT_CITY = CityResult(
    name = "Dhaka",
    latitude = 23.8103,
    longitude = 90.4125,
    country = "Bangladesh",
    admin1 = "Dhaka Division",
    timezone = "Asia/Dhaka"
)

data class WeatherUiState(
    val isLoading: Boolean = true,
    val weather: WeatherResponse? = null,
    val error: String? = null,
    val selectedLocation: CityResult = DEFAULT_CITY,
    val savedLocations: List<CityResult> = emptyList(),
    val searchResults: List<CityResult> = emptyList(),
    val isSearching: Boolean = false,
    val searchError: String? = null,
    val airQuality: AirQualityResponse? = null,
    val isAirQualityLoading: Boolean = false,
    val airQualityError: String? = null,
    val followsDeviceLocation: Boolean = false,
    val units: WeatherUnitPreferences = WeatherUnitPreferences()
)

class WeatherViewModel(application: Application) : AndroidViewModel(application) {
    private val repository = WeatherRepository(application)
    private val citySearch = CitySearchApi()
    private val airQualityApi = AirQualityApi()
    private val deviceLocation = DeviceLocationProvider(application)
    private val reverseGeocoding = ReverseGeocodingApi()
    private val locationStore = SavedLocationStore(application)
    private val unitStore = WeatherUnitStore(application)
    private var refreshJob: Job? = null
    private var searchJob: Job? = null
    private var airQualityJob: Job? = null
    private var weatherCoordinates: Pair<Double, Double>? = null
    private var airQualityCoordinates: Pair<Double, Double>? = null
    private val _uiState = MutableStateFlow(WeatherUiState())
    val uiState: StateFlow<WeatherUiState> = _uiState.asStateFlow()

    init {
        viewModelScope.launch {
            val saved = locationStore.getLocations()
            val selected = locationStore.getSelectedLocation() ?: DEFAULT_CITY
            val followsDevice = locationStore.getFollowsDeviceLocation()
            _uiState.value = _uiState.value.copy(
                savedLocations = saved,
                selectedLocation = selected,
                followsDeviceLocation = followsDevice,
                units = unitStore.load()
            )
            if (followsDevice && hasLocationPermission()) {
                useCurrentLocation()
            } else {
                refresh(selected.latitude, selected.longitude)
            }
        }
    }

    fun refresh(latitude: Double? = null, longitude: Double? = null) {
        val location = _uiState.value.selectedLocation
        val lat = latitude ?: location.latitude
        val lon = longitude ?: location.longitude
        refreshJob?.cancel()
        airQualityJob?.cancel()
        val requestedCoordinates = lat to lon
        val weatherLocationChanged = weatherCoordinates != requestedCoordinates
        val airQualityLocationChanged = airQualityCoordinates != requestedCoordinates
        weatherCoordinates = requestedCoordinates
        airQualityCoordinates = requestedCoordinates

        _uiState.value = _uiState.value.copy(
            weather = if (weatherLocationChanged) null else _uiState.value.weather,
            error = null,
            isLoading = true,
            airQuality = if (airQualityLocationChanged) null else _uiState.value.airQuality,
            isAirQualityLoading = true,
            airQualityError = null
        )
        airQualityJob = viewModelScope.launch {
            try {
                val result = airQualityApi.current(lat, lon)
                _uiState.value = _uiState.value.copy(
                    airQuality = result,
                    isAirQualityLoading = false,
                    airQualityError = null
                )
            } catch (exception: CancellationException) {
                throw exception
            } catch (exception: Exception) {
                _uiState.value = _uiState.value.copy(
                    isAirQualityLoading = false,
                    airQualityError = "Air quality is temporarily unavailable."
                )
            }
        }
        refreshJob = viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true, error = null)
            try {
                val cached = repository.getCachedForecast(lat, lon)
                if (cached != null) {
                    _uiState.value = _uiState.value.copy(weather = cached)
                }
                val fresh = repository.getForecast(lat, lon)
                _uiState.value = _uiState.value.copy(isLoading = false, weather = fresh, error = null)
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

    fun searchCities(query: String) {
        searchJob?.cancel()
        if (query.trim().length < 2) {
            _uiState.value = _uiState.value.copy(
                searchResults = emptyList(),
                searchError = null,
                isSearching = false
            )
            return
        }
        searchJob = viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isSearching = true, searchError = null)
            try {
                delay(300)
                val results = citySearch.search(query.trim())
                _uiState.value = _uiState.value.copy(searchResults = results, isSearching = false)
            } catch (exception: CancellationException) {
                throw exception
            } catch (exception: Exception) {
                _uiState.value = _uiState.value.copy(
                    isSearching = false,
                    searchError = "City search is unavailable. Check your connection."
                )
            }
        }
    }

    private fun hasLocationPermission(): Boolean {
        val context = getApplication<Application>()
        return ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
    }

    fun selectLocation(city: CityResult) {
        _uiState.value = _uiState.value.copy(
            followsDeviceLocation = false,
            selectedLocation = city,
            searchResults = emptyList(),
            searchError = null
        )
        viewModelScope.launch {
            locationStore.setFollowsDeviceLocation(false)
            locationStore.saveSelectedLocation(city)
        }
        refresh(city.latitude, city.longitude)
    }

    fun useCurrentLocation() {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true, error = null)
            try {
                val location = deviceLocation.currentLocation()
                val resolved = runCatching {
                    reverseGeocoding.reverse(location.latitude, location.longitude)
                }.getOrNull()
                val city = CityResult(
                    name = resolved?.name ?: "Current location",
                    latitude = location.latitude,
                    longitude = location.longitude,
                    country = resolved?.country,
                    admin1 = resolved?.admin1,
                    timezone = java.util.TimeZone.getDefault().id
                )
                _uiState.value = _uiState.value.copy(
                    selectedLocation = city,
                    searchResults = emptyList(),
                    searchError = null
                )
                locationStore.saveSelectedLocation(city)
                locationStore.setFollowsDeviceLocation(true)
                _uiState.value = _uiState.value.copy(followsDeviceLocation = true)
                refresh(city.latitude, city.longitude)
            } catch (exception: CancellationException) {
                throw exception
            } catch (exception: Exception) {
                _uiState.value = _uiState.value.copy(
                    isLoading = false,
                    error = exception.message ?: "Unable to determine your current location."
                )
            }
        }
    }

    fun updateUnits(units: WeatherUnitPreferences) {
        unitStore.save(units)
        _uiState.value = _uiState.value.copy(units = units)
    }

    fun saveSelectedLocation() {
        val city = _uiState.value.selectedLocation
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(savedLocations = locationStore.saveLocation(city))
        }
    }

    fun removeSavedLocation(city: CityResult) {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(savedLocations = locationStore.removeLocation(city))
        }
    }
}
