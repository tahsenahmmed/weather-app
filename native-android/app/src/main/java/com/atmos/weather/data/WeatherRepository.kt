package com.atmos.weather.data

import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory

class WeatherRepository(
    private val api: OpenMeteoApi = Retrofit.Builder()
        .baseUrl("https://api.open-meteo.com/")
        .addConverterFactory(GsonConverterFactory.create())
        .build()
        .create(OpenMeteoApi::class.java)
) {
    suspend fun getForecast(latitude: Double, longitude: Double): WeatherResponse =
        api.forecast(latitude = latitude, longitude = longitude)
}
