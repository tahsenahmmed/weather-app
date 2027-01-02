package com.atmos.weather.mono

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Looper
import android.annotation.SuppressLint
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.ui.viewinterop.AndroidView
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.unit.sp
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
    val context = androidx.compose.ui.platform.LocalContext.current
    val locationPermission = androidx.activity.compose.rememberLauncherForActivityResult(
        androidx.activity.result.contract.ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) {
            currentLocation(context) { location ->
                if (location != null) vm.select(location)
                else vm.updateLocationMessage("Location unavailable. Check that location services are enabled.")
            }
        } else vm.updateLocationMessage("Location permission denied. Search for a city instead.")
    }
    Column(verticalArrangement = Arrangement.spacedBy(Space.m)) {
        MonoCard(onClick = { locationPermission.launch(android.Manifest.permission.ACCESS_COARSE_LOCATION) }) {
            Text("Use my location", fontWeight = androidx.compose.ui.text.font.FontWeight.SemiBold)
            Text(vm.locationMessage ?: "Find weather for your current area",
                color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant)
        }
        MonoCard {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("Temperature unit")
                    Text(if (vm.fahrenheit) "Fahrenheit" else "Celsius", color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant)
                }
                Switch(checked = vm.fahrenheit, onCheckedChange = vm::useFahrenheit)
            }
        }
        MonoCard(onClick = vm::toggleSavedCity) {
            Text(if (vm.city in vm.savedCities) "Remove current city from saved" else "Save current city")
            Text("Up to 12 saved cities", color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant)
        }
        if (vm.savedCities.isNotEmpty()) {
            Label("Saved cities")
            vm.savedCities.forEach { saved ->
                MonoCard(onClick = { vm.select(saved) }) {
                    Text(saved.name)
                    Text("%.3f, %.3f".format(saved.lat, saved.lon), color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        }
        Text(
            "Weather illustrations by Icons8 · Liquid Glass Color",
            modifier = Modifier.clickable {
                context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://icons8.com/icons/set/weather--style-liquid-glass-color")))
            },
            color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant,
            fontSize = 11.sp
        )
    }
}

@SuppressLint("SetJavaScriptEnabled")
@Composable
internal fun Radar(city: City) {
    AndroidView(
        modifier = Modifier.fillMaxSize(),
        factory = { context -> WebView(context).apply {
            tag = city
            settings.javaScriptEnabled = true
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            settings.mixedContentMode = android.webkit.WebSettings.MIXED_CONTENT_NEVER_ALLOW
            webViewClient = WebViewClient()
            loadDataWithBaseURL("https://github.com/tahsenahmmed/weather-app", radarPage(city), "text/html", "utf-8", null)
        } },
        update = { view -> if (view.tag != city) { view.tag = city; view.loadDataWithBaseURL("https://github.com/tahsenahmmed/weather-app", radarPage(city), "text/html", "utf-8", null) } },
        onRelease = { view -> view.stopLoading(); view.loadUrl("about:blank"); view.destroy() }
    )
}

private fun radarPage(city: City): String = """
<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
<link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
<script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
<style>html,body,#m{height:100%;margin:0;background:#000}
#p{position:fixed;z-index:999;top:12px;left:12px;right:12px;padding:12px;background:rgba(19,36,63,.76);backdrop-filter:blur(18px);color:#f4f8ff;border:1px solid rgba(255,255,255,.24);border-radius:20px;box-shadow:0 12px 32px rgba(0,0,0,.25);font:13px system-ui}
#c{display:flex;gap:10px;align-items:center;margin-top:8px}button{border:0;border-radius:16px;padding:7px 14px}input{flex:1;min-width:0;accent-color:#fff}</style>
</head><body><div id="m"></div><div id="p"><b>PRECIPITATION RADAR</b><span id="s" style="float:right;color:#aaa">Loading…</span>
<div id="c"><button id="b" disabled>Pause</button><input id="r" type="range" min="0" max="0" value="0" disabled></div></div>
<script>const map=L.map('m').setView([${city.lat},${city.lon}],6);L.control.zoom({position:'bottomright'}).addTo(map);
L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png',{maxZoom:12,attribution:'© OpenStreetMap contributors'}).addTo(map);
const s=document.getElementById('s'),r=document.getElementById('r'),b=document.getElementById('b');let frames=[],layers=[],i=0,t=null,playing=true;
function show(n){i=(n+frames.length)%frames.length;layers.forEach((x,j)=>x.setOpacity(j===i ? 0.72 : 0));r.value=i;s.textContent=new Date(frames[i].time*1000).toLocaleTimeString([],{hour:'2-digit',minute:'2-digit'});}
function stop(){if(t!==null)clearInterval(t);t=null;playing=false;b.textContent='Play'}function play(){stop();playing=true;b.textContent='Pause';t=setInterval(()=>show(i+1),850)}
b.onclick=()=>playing?stop():play();r.oninput=()=>{stop();show(Number(r.value))};
fetch('https://api.rainviewer.com/public/weather-maps.json').then(x=>x.json()).then(d=>{frames=[...(d.radar?.past||[]),...(d.radar?.nowcast||[])];if(!frames.length)throw 0;
layers=frames.map(f=>L.tileLayer(d.host+f.path+'/256/{z}/{x}/{y}/2/1_1.png',{opacity:0,maxNativeZoom:7,attribution:'Radar © RainViewer'}).addTo(map));
r.max=frames.length-1;r.disabled=false;b.disabled=false;show(0);play()}).catch(()=>{s.textContent='Radar unavailable'});</script></body></html>
""".trimIndent()

internal fun currentLocation(context: Context, result: (City?) -> Unit) {
    if (context.checkSelfPermission(android.Manifest.permission.ACCESS_COARSE_LOCATION) != android.content.pm.PackageManager.PERMISSION_GRANTED) { result(null); return }
    val manager = context.getSystemService(LocationManager::class.java)
    val provider = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER).firstOrNull { runCatching { manager.isProviderEnabled(it) }.getOrDefault(false) }
    if (provider == null) { result(null); return }
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        manager.getCurrentLocation(provider, null, context.mainExecutor) { loc -> result(loc?.let { City("Current location", it.latitude, it.longitude) }) }
    } else {
        @Suppress("DEPRECATION")
        runCatching {
            val loc = manager.getLastKnownLocation(provider)
            if (loc != null) result(City("Current location", loc.latitude, loc.longitude))
            else manager.requestSingleUpdate(provider, object : LocationListener { override fun onLocationChanged(location: Location) { result(City("Current location", location.latitude, location.longitude)) }
                override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
                override fun onProviderEnabled(provider: String) {}
                override fun onProviderDisabled(provider: String) {}
            }, Looper.getMainLooper())
        }.onFailure { result(null) }
    }
}
