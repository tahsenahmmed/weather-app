package com.atmos.weather.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

@Serializable
data class WeatherResponse(
    val current: CurrentWeather,
    val hourly: HourlyWeather,
    val daily: DailyWeather,
    val timezone: String? = null,
    @SerialName("utc_offset_seconds") val utcOffsetSeconds: Int? = null
)

@Serializable
data class CurrentWeather(
    val time: String = "",
    @SerialName("temperature_2m") val temperature: Double,
    @SerialName("relative_humidity_2m") val humidity: Int,
    @SerialName("apparent_temperature") val feelsLike: Double,
    @SerialName("is_day") val isDay: Int,
    val precipitation: Double,
    @SerialName("weather_code") val weatherCode: Int,
    @SerialName("wind_speed_10m") val windSpeed: Double,
    @SerialName("dew_point_2m") val dewPoint: Double? = null,
    @SerialName("uv_index") val uvIndex: Double? = null,
    @SerialName("cloud_cover") val cloudCover: Int? = null,
    @SerialName("pressure_msl") val pressure: Double? = null,
    @SerialName("surface_pressure") val surfacePressure: Double? = null,
    @SerialName("visibility") val visibility: Double? = null,
    @SerialName("wind_direction_10m") val windDirection: Int? = null,
    @SerialName("wind_gusts_10m") val windGusts: Double? = null
)

@Serializable
data class HourlyWeather(
    val time: List<String>,
    @SerialName("temperature_2m") val temperatures: List<Double>,
    @SerialName("precipitation_probability") val precipitationProbability: List<Int>,
    @SerialName("weather_code") val weatherCodes: List<Int>,
    @SerialName("uv_index") val uvIndex: List<Double>,
    @SerialName("relative_humidity_2m") val humidity: List<Int>? = null,
    @SerialName("dew_point_2m") val dewPoint: List<Double>? = null,
    @SerialName("apparent_temperature") val apparentTemperatures: List<Double>? = null,
    val precipitation: List<Double>? = null,
    val rain: List<Double>? = null,
    val showers: List<Double>? = null,
    val snowfall: List<Double>? = null,
    @SerialName("wind_speed_10m") val windSpeed: List<Double>? = null,
    @SerialName("wind_direction_10m") val windDirection: List<Int>? = null,
    @SerialName("wind_gusts_10m") val windGusts: List<Double>? = null,
    @SerialName("is_day") val isDay: List<Int>? = null
)

@Serializable
data class DailyWeather(
    val time: List<String>,
    @SerialName("weather_code") val weatherCodes: List<Int>,
    @SerialName("temperature_2m_max") val maxTemperatures: List<Double>,
    @SerialName("temperature_2m_min") val minTemperatures: List<Double>,
    @SerialName("precipitation_probability_max") val precipitationProbability: List<Int>,
    val sunrise: List<String>,
    val sunset: List<String>,
    @SerialName("apparent_temperature_max") val apparentMaxTemperatures: List<Double>? = null,
    @SerialName("apparent_temperature_min") val apparentMinTemperatures: List<Double>? = null,
    @SerialName("uv_index_max") val uvIndexMax: List<Double>? = null,
    @SerialName("precipitation_sum") val precipitationSum: List<Double>? = null,
    @SerialName("wind_speed_10m_max") val maxWindSpeed: List<Double>? = null,
    @SerialName("wind_gusts_10m_max") val maxWindGusts: List<Double>? = null
)

fun weatherDescription(code: Int): String = when (code) {
    0 -> "Clear sky"
    1 -> "Mainly clear"
    2 -> "Partly cloudy"
    3 -> "Overcast"
    45, 48 -> "Fog"
    51, 53, 55 -> "Drizzle"
    56, 57 -> "Freezing drizzle"
    61, 63, 65 -> "Rain"
    66, 67 -> "Freezing rain"
    71, 73, 75, 77 -> "Snow"
    80, 81, 82 -> "Rain showers"
    85, 86 -> "Snow showers"
    95, 96, 99 -> "Thunderstorm"
    else -> "Weather conditions"
}
