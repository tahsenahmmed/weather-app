package com.atmos.weather.data

class WeatherRepository(
    private val api: OpenMeteoApi = OpenMeteoApi()
) {
    suspend fun getForecast(latitude: Double, longitude: Double): WeatherResponse =
        api.forecast(latitude = latitude, longitude = longitude)
}
