package com.atmos.weather.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

data class GeoCity(
    val name: String,
    val country: String,
    val admin1: String?,
    val latitude: Double,
    val longitude: Double
) {
    val displayName: String
        get() = listOfNotNull(name, admin1, country).distinct().joinToString(", ")
}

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
    val hourly: List<HourlyWeather>,
    val daily: List<DailyWeather>,
    val pressureHpa: Int = 0,
    val cloudCover: Int = 0,
    val visibilityKm: Double = 0.0,
    val windDirection: Int = 0,
    val windGustKph: Int = 0
)

data class HourlyWeather(val time: String, val temperature: Int, val rainChance: Int, val code: Int, val dayLabel: String = "")
data class DailyWeather(val day: String, val high: Int, val low: Int, val rainChance: Int, val code: Int)

class WeatherRepository {
    suspend fun searchCities(query: String): List<GeoCity> = withContext(Dispatchers.IO) {
        val encoded = URLEncoder.encode(query.trim(), "UTF-8")
        val endpoint = "https://geocoding-api.open-meteo.com/v1/search?name=$encoded&count=8&language=en&format=json"
        val root = JSONObject(readUrl(endpoint))
        val results = root.optJSONArray("results") ?: return@withContext emptyList()
        (0 until results.length()).mapNotNull { index ->
            val item = results.optJSONObject(index) ?: return@mapNotNull null
            GeoCity(
                name = item.optString("name"),
                country = item.optString("country"),
                admin1 = item.optString("admin1").takeIf { it.isNotBlank() },
                latitude = item.optDouble("latitude", Double.NaN),
                longitude = item.optDouble("longitude", Double.NaN)
            ).takeIf { it.name.isNotBlank() && it.latitude.isFinite() && it.longitude.isFinite() }
        }
    }

    suspend fun loadDhaka(): CurrentWeather = loadWeather(23.8103, 90.4125)

    suspend fun loadWeather(latitude: Double, longitude: Double): CurrentWeather = withContext(Dispatchers.IO) {
        // UV index is an hourly variable in the Forecast API, not a supported current= field.
        val endpoint = "https://api.open-meteo.com/v1/forecast" +
            "?latitude=$latitude&longitude=$longitude" +
            "&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m,pressure_msl,cloud_cover,visibility,wind_direction_10m,wind_gusts_10m" +
            "&hourly=temperature_2m,precipitation_probability,weather_code,uv_index,visibility" +
            "&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,weather_code,sunrise,sunset" +
            "&forecast_days=7&timezone=auto"
        val root = JSONObject(readUrl(endpoint))
        val current = root.getJSONObject("current")
        val hourly = root.getJSONObject("hourly")
        val daily = root.getJSONObject("daily")
        val dailyTimes = daily.getJSONArray("time")
        val dailyHighs = daily.getJSONArray("temperature_2m_max")
        val dailyLows = daily.getJSONArray("temperature_2m_min")
        val dailyRain = daily.getJSONArray("precipitation_probability_max")
        val dailyCodes = daily.getJSONArray("weather_code")
        val dayForecast = (0 until dailyTimes.length()).map { i ->
            val date = java.time.LocalDate.parse(dailyTimes.getString(i))
            DailyWeather(
                day = if (i == 0) "Today" else date.format(java.time.format.DateTimeFormatter.ofPattern("EEE")),
                high = dailyHighs.optDouble(i).toInt(),
                low = dailyLows.optDouble(i).toInt(),
                rainChance = dailyRain.optInt(i),
                code = dailyCodes.optInt(i)
            )
        }
        val times = hourly.getJSONArray("time")
        val temps = hourly.getJSONArray("temperature_2m")
        val rain = hourly.getJSONArray("precipitation_probability")
        val codes = hourly.getJSONArray("weather_code")
        val uvValues = hourly.getJSONArray("uv_index")
        val currentTime = current.getString("time")
        val start = (0 until times.length()).firstOrNull { times.getString(it) == currentTime }
            ?: (0 until times.length()).firstOrNull { times.getString(it) > currentTime }
            ?: 0
        val firstForecastDate = times.getString(start).substringBefore("T")
        val hours = (start until minOf(start + 24, times.length())).map { i ->
            val timestamp = times.getString(i)
            val forecastDate = timestamp.substringBefore("T")
            val dayLabel = if (i == start || forecastDate != times.getString(i - 1).substringBefore("T")) {
                if (forecastDate == firstForecastDate) "Today"
                else java.time.LocalDate.parse(forecastDate)
                    .format(java.time.format.DateTimeFormatter.ofPattern("EEE"))
            } else ""
            HourlyWeather(
                time = timestamp.substringAfter("T"),
                temperature = temps.getDouble(i).toInt(),
                rainChance = rain.optInt(i),
                code = codes.optInt(i),
                dayLabel = dayLabel
            )
        }
        CurrentWeather(
            temperature = current.getDouble("temperature_2m").toInt(),
            feelsLike = current.getDouble("apparent_temperature").toInt(),
            humidity = current.getInt("relative_humidity_2m"),
            windKph = current.getDouble("wind_speed_10m").toInt(),
            precipitation = current.getDouble("precipitation"),
            uvIndex = uvValues.optDouble(start, 0.0),
            sunrise = daily.getJSONArray("sunrise").optString(0).substringAfter("T", "--:--"),
            sunset = daily.getJSONArray("sunset").optString(0).substringAfter("T", "--:--"),
            code = current.getInt("weather_code"),
            isDay = current.getInt("is_day") == 1,
            hourly = hours,
            daily = dayForecast,
            pressureHpa = current.optDouble("pressure_msl", 0.0).toInt(),
            cloudCover = current.optInt("cloud_cover", 0),
            visibilityKm = hourly.getJSONArray("visibility").optDouble(start, 0.0) / 1000.0,
            windDirection = current.optInt("wind_direction_10m", 0),
            windGustKph = current.optDouble("wind_gusts_10m", 0.0).toInt()
        )
    }

    private fun readUrl(endpoint: String): String {
        val connection = URL(endpoint).openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 15_000
            connection.readTimeout = 15_000
            connection.requestMethod = "GET"
            connection.setRequestProperty("Accept", "application/json")
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val body = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            if (status !in 200..299) {
                val detail = body.take(180).ifBlank { connection.responseMessage.orEmpty() }
                error("Weather service HTTP $status: $detail")
            }
            if (body.isBlank()) error("Weather service returned an empty response.")
            return body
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
