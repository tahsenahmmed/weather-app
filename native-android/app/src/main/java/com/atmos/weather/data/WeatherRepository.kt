package com.atmos.weather.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

data class CurrentWeather(
    val temperature: Int,
    val feelsLike: Int,
    val humidity: Int,
    val windKph: Int,
    val precipitation: Double,
    val uvIndex: Double,
    val sunrise: String,
    val sunset: String,
    val code: Int,
    val isDay: Boolean,
    val hourly: List<HourlyWeather>
)

data class HourlyWeather(val time: String, val temperature: Int, val rainChance: Int, val code: Int)

class WeatherRepository {
    suspend fun loadDhaka(): CurrentWeather = withContext(Dispatchers.IO) {
        val endpoint = "https://api.open-meteo.com/v1/forecast" +
            "?latitude=23.8103&longitude=90.4125" +
            "&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m,uv_index" +
            "&hourly=temperature_2m,precipitation_probability,weather_code" +
            "&daily=sunrise,sunset&forecast_days=1&timezone=auto"
        val connection = URL(endpoint).openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 12_000
            connection.readTimeout = 12_000
            connection.requestMethod = "GET"
            val root = JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
            val current = root.getJSONObject("current")
            val hourly = root.getJSONObject("hourly")
            val daily = root.getJSONObject("daily")
            val times = hourly.getJSONArray("time")
            val temps = hourly.getJSONArray("temperature_2m")
            val rain = hourly.getJSONArray("precipitation_probability")
            val codes = hourly.getJSONArray("weather_code")
            val now = current.getString("time").takeLast(5)
            val start = (0 until times.length()).firstOrNull { times.getString(it).endsWith(now) } ?: 0
            val hours = (start until minOf(start + 12, times.length())).map { i ->
                HourlyWeather(
                    times.getString(i).substringAfter("T"),
                    temps.getDouble(i).toInt(),
                    rain.optInt(i),
                    codes.optInt(i)
                )
            }
            CurrentWeather(
                temperature = current.getDouble("temperature_2m").toInt(),
                feelsLike = current.getDouble("apparent_temperature").toInt(),
                humidity = current.getInt("relative_humidity_2m"),
                windKph = current.getDouble("wind_speed_10m").toInt(),
                precipitation = current.getDouble("precipitation"),
                uvIndex = current.optDouble("uv_index", 0.0),
                sunrise = daily.getJSONArray("sunrise").optString(0).substringAfter("T", "--:--"),
                sunset = daily.getJSONArray("sunset").optString(0).substringAfter("T", "--:--"),
                code = current.getInt("weather_code"),
                isDay = current.getInt("is_day") == 1,
                hourly = hours
            )
        } finally {
            connection.disconnect()
        }
    }
}

fun weatherDescription(code: Int): String = when (code) {
    0 -> "Clear sky"
    1 -> "Mainly clear"
    2 -> "Partly cloudy"
    3 -> "Overcast"
    45, 48 -> "Fog"
    in 51..57 -> "Drizzle"
    in 61..67 -> "Rain"
    in 71..77 -> "Snow"
    in 80..82 -> "Rain showers"
    in 85..86 -> "Snow showers"
    in 95..99 -> "Thunderstorms"
    else -> "Current conditions"
}

fun weatherGlyph(code: Int): String = when (code) {
    0 -> "☀"
    1, 2 -> "⛅"
    3 -> "☁"
    45, 48 -> "≋"
    in 51..67, in 80..82 -> "🌧"
    in 71..77, in 85..86 -> "❄"
    in 95..99 -> "⛈"
    else -> "◌"
}
