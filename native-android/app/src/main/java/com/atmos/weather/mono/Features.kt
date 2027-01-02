package com.atmos.weather.mono

import android.content.Context
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import org.json.JSONArray
import org.json.JSONObject
import java.text.DateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

internal data class CachedWeather(val weather: Weather, val savedAt: Long)

internal class Store(context: Context) {
    private val prefs = context.getSharedPreferences("atmos_mono", Context.MODE_PRIVATE)

    var fahrenheit: Boolean
        get() = prefs.getBoolean("fahrenheit", false)
        set(value) { prefs.edit().putBoolean("fahrenheit", value).apply() }

    private fun cityJson(city: City) = JSONObject()
        .put("name", city.name).put("lat", city.lat).put("lon", city.lon)

    private fun JSONObject.toCity() = City(getString("name"), getDouble("lat"), getDouble("lon"))

    fun savedCities(): List<City> = runCatching {
        val array = JSONArray(prefs.getString("saved_cities", "[]"))
        (0 until array.length()).map { array.getJSONObject(it).toCity() }
    }.getOrDefault(emptyList())

    fun saveCities(cities: List<City>) {
        val array = JSONArray()
        cities.takeLast(12).forEach { array.put(cityJson(it)) }
        prefs.edit().putString("saved_cities", array.toString()).apply()
    }

    private fun weatherKey(city: City) =
        "weather_%.3f_%.3f".format(Locale.US, city.lat, city.lon)

    fun saveWeather(city: City, weather: Weather) {
        val hours = JSONArray().apply {
            weather.hours.forEach { put(JSONObject()
                .put("time", it.time).put("temp", it.temp).put("rain", it.rain).put("code", it.code)) }
        }
        val days = JSONArray().apply {
            weather.days.forEach { put(JSONObject()
                .put("date", it.date).put("min", it.min).put("max", it.max)
                .put("rain", it.rain).put("code", it.code)
                .put("sunrise", it.sunrise).put("sunset", it.sunset)) }
        }
        val json = JSONObject()
            .put("savedAt", System.currentTimeMillis())
            .put("temp", weather.temp).put("feels", weather.feels)
            .put("humidity", weather.humidity).put("wind", weather.wind)
            .put("pressure", weather.pressure).put("code", weather.code)
            .put("hours", hours).put("days", days)
        weather.aqi?.let { json.put("aqi", it) }
        weather.pm25?.let { json.put("pm25", it) }
        weather.pm10?.let { json.put("pm10", it) }
        prefs.edit().putString(weatherKey(city), json.toString()).apply()
    }

    /** Keeps older snapshots for offline fallback; the six-hour freshness policy is applied by the caller. */
    fun loadWeather(city: City): CachedWeather? = runCatching {
        val json = JSONObject(prefs.getString(weatherKey(city), null) ?: return null)
        val hoursJson = json.getJSONArray("hours")
        val daysJson = json.getJSONArray("days")
        val hours = (0 until hoursJson.length()).map { i ->
            hoursJson.getJSONObject(i).let {
                Hour(it.getString("time"), it.getInt("temp"), it.getInt("rain"), it.getInt("code"))
            }
        }
        val days = (0 until daysJson.length()).map { i ->
            daysJson.getJSONObject(i).let {
                Day(it.getString("date"), it.getInt("min"), it.getInt("max"), it.getInt("rain"),
                    it.getInt("code"), it.getString("sunrise"), it.getString("sunset"))
            }
        }
        val weather = Weather(
            json.getInt("temp"), json.getInt("feels"), json.getInt("humidity"),
            json.getInt("wind"), json.getInt("pressure"), json.getInt("code"),
            hours, days,
            if (json.has("aqi")) json.getInt("aqi") else null,
            if (json.has("pm25")) json.getDouble("pm25") else null,
            if (json.has("pm10")) json.getDouble("pm10") else null
        )
        CachedWeather(weather, json.getLong("savedAt"))
    }.getOrNull()
}

fun fahrenheit(celsius: Int): Int = (celsius * 9.0 / 5.0 + 32.0).roundToInt()

fun Weather.toFahrenheit(): Weather = copy(
    temp = fahrenheit(temp),
    feels = fahrenheit(feels),
    hours = hours.map { it.copy(temp = fahrenheit(it.temp)) },
    days = days.map { it.copy(min = fahrenheit(it.min), max = fahrenheit(it.max)) }
)

fun clock(timestamp: Long): String =
    DateFormat.getTimeInstance(DateFormat.SHORT).format(Date(timestamp))

fun rainAlert(hours: List<Hour>): String? {
    val upcoming = hours.take(12)
    val storm = upcoming.firstOrNull { it.code in 95..99 }
    val rain = upcoming.firstOrNull { it.rain >= 60 }
    return when {
        storm != null -> "Thunderstorm possible around ${storm.time.takeLast(5)}"
        rain != null -> "Rain likely around ${rain.time.takeLast(5)} (${rain.rain}%)"
        else -> null
    }
}

@Composable
internal fun MoreSettings(vm: MonoViewModel) {
    Column(verticalArrangement = Arrangement.spacedBy(Space.m)) {
        MonoCard {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("Temperature unit")
                    Text(if (vm.fahrenheit) "Fahrenheit" else "Celsius",
                        color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant)
                }
                Switch(checked = vm.fahrenheit, onCheckedChange = vm::useFahrenheit)
            }
        }
        MonoCard(onClick = vm::toggleSavedCity) {
            Text(if (vm.city in vm.savedCities) "Remove current city from saved" else "Save current city")
            Text("Up to 12 saved cities",
                color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant)
        }
        if (vm.savedCities.isNotEmpty()) {
            Label("Saved cities")
            vm.savedCities.forEach { saved ->
                MonoCard(onClick = { vm.select(saved) }) {
                    Text(saved.name)
                    Text("%.3f, %.3f".format(saved.lat, saved.lon),
                        color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        }
    }
}
