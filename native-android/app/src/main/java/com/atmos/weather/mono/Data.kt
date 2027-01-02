package com.atmos.weather.mono

import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject

data class City(val name: String, val lat: Double, val lon: Double)
data class Hour(val time: String, val temp: Int, val rain: Int, val code: Int)
data class Day(
    val date: String, val min: Int, val max: Int, val rain: Int,
    val code: Int, val sunrise: String, val sunset: String
)
data class Weather(
    val temp: Int, val feels: Int, val humidity: Int, val wind: Int,
    val pressure: Int, val code: Int, val hours: List<Hour>, val days: List<Day>,
    val aqi: Int?, val pm25: Double?, val pm10: Double?
)

object Api {
    private fun get(url: String): JSONObject {
        val connection = URL(url).openConnection() as HttpURLConnection
        connection.connectTimeout = 10_000
        connection.readTimeout = 10_000
        connection.requestMethod = "GET"
        return try {
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val body = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            check(status in 200..299) { "Weather service returned HTTP $status" }
            JSONObject(body)
        } finally {
            connection.disconnect()
        }
    }

    suspend fun weather(city: City): Weather = withContext(Dispatchers.IO) {
        val location = "latitude=${city.lat}&longitude=${city.lon}&timezone=auto"
        val root = get(
            "https://api.open-meteo.com/v1/forecast?$location" +
                "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,pressure_msl,weather_code" +
                "&hourly=temperature_2m,precipitation_probability,weather_code" +
                "&daily=temperature_2m_min,temperature_2m_max,precipitation_probability_max,weather_code,sunrise,sunset" +
                "&forecast_days=7"
        )
        val current = root.getJSONObject("current")
        val hourly = root.getJSONObject("hourly")
        val daily = root.getJSONObject("daily")
        fun JSONObject.number(key: String, index: Int): Int =
            getJSONArray(key).optDouble(index, Double.NaN).takeUnless { it.isNaN() }?.toInt() ?: 0
        fun JSONObject.string(key: String, index: Int): String = getJSONArray(key).optString(index)

        val currentHour = current.getString("time").take(13)
        val hourTimes = hourly.getJSONArray("time")
        val hours = (0 until hourTimes.length())
            .filter { hourly.string("time", it).take(13) >= currentHour }
            .take(24)
            .map { i ->
                Hour(
                    hourly.string("time", i),
                    hourly.number("temperature_2m", i),
                    hourly.number("precipitation_probability", i),
                    hourly.number("weather_code", i)
                )
            }
        val dayTimes = daily.getJSONArray("time")
        val days = (0 until dayTimes.length()).map { i ->
            Day(
                daily.string("time", i),
                daily.number("temperature_2m_min", i),
                daily.number("temperature_2m_max", i),
                daily.number("precipitation_probability_max", i),
                daily.number("weather_code", i),
                daily.string("sunrise", i),
                daily.string("sunset", i)
            )
        }

        // AQI is intentionally independent: an air-quality outage must not hide the forecast.
        val air = runCatching {
            get("https://air-quality-api.open-meteo.com/v1/air-quality?$location&current=us_aqi,pm2_5,pm10")
                .getJSONObject("current")
        }.getOrNull()
        fun airNumber(key: String): Double? =
            air?.optDouble(key)?.takeUnless { it.isNaN() || it.isInfinite() }

        Weather(
            temp = current.getDouble("temperature_2m").toInt(),
            feels = current.getDouble("apparent_temperature").toInt(),
            humidity = current.getInt("relative_humidity_2m"),
            wind = current.getDouble("wind_speed_10m").toInt(),
            pressure = current.getDouble("pressure_msl").toInt(),
            code = current.getInt("weather_code"),
            hours = hours,
            days = days,
            aqi = airNumber("us_aqi")?.toInt(),
            pm25 = airNumber("pm2_5"),
            pm10 = airNumber("pm10")
        )
    }

    suspend fun search(query: String): List<City> = withContext(Dispatchers.IO) {
        val encoded = URLEncoder.encode(query.trim(), "UTF-8")
        val results = get(
            "https://geocoding-api.open-meteo.com/v1/search?name=$encoded&count=8&language=en&format=json"
        ).optJSONArray("results") ?: return@withContext emptyList()
        (0 until results.length()).mapNotNull { i ->
            val item = results.optJSONObject(i) ?: return@mapNotNull null
            val name = listOfNotNull(
                item.optString("name").takeIf(String::isNotBlank),
                item.optString("admin1").takeIf(String::isNotBlank),
                item.optString("country").takeIf(String::isNotBlank)
            ).distinct().joinToString(", ")
            val lat = item.optDouble("latitude", Double.NaN)
            val lon = item.optDouble("longitude", Double.NaN)
            if (name.isBlank() || !lat.isFinite() || !lon.isFinite()) null else City(name, lat, lon)
        }
    }
}
