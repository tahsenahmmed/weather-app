package com.atmos.weather.ui

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.LocationOn
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.atmos.weather.data.CurrentWeather
import com.atmos.weather.data.WeatherRepository
import com.atmos.weather.data.weatherDescription
import com.atmos.weather.data.weatherGlyph

private val Ink = Color(0xFF101923)
private val Muted = Color(0xFFB7C4D2)
private val Accent = Color(0xFFB9D9FF)

@Composable
fun AtmosApp() {
    var weather by remember { mutableStateOf<CurrentWeather?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var refreshKey by remember { mutableIntStateOf(0) }
    LaunchedEffect(refreshKey) {
        loading = true
        error = null
        try { weather = WeatherRepository().loadDhaka() }
        catch (_: Exception) { error = "Couldn't reach the forecast right now." }
        finally { loading = false }
    }
    MaterialTheme(colorScheme = darkColorScheme(
        background = Ink, surface = Color(0xFF202E3C), primary = Accent,
        onBackground = Color(0xFFF4F7FB), onSurface = Color(0xFFF4F7FB)
    )) {
        Surface(Modifier.fillMaxSize(), color = Ink) {
            Column(
                Modifier.fillMaxSize()
                    .background(Brush.verticalGradient(listOf(Color(0xFF263D52), Color(0xFF172532), Ink)))
                    .padding(horizontal = 22.dp, vertical = 22.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("ATMOS", color = Accent, fontSize = 13.sp, fontWeight = FontWeight.Bold, letterSpacing = 3.sp)
                        Spacer(Modifier.height(7.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Outlined.LocationOn, null, tint = Muted, modifier = Modifier.size(17.dp))
                            Text("Dhaka, Bangladesh", color = Color.White, fontSize = 15.sp, fontWeight = FontWeight.Medium)
                        }
                    }
                    IconButton(onClick = { refreshKey++ }, enabled = !loading) {
                        Icon(Icons.Outlined.Refresh, "Refresh weather", tint = Color.White)
                    }
                }
                Spacer(Modifier.height(34.dp))
                AnimatedContent(
                    targetState = Triple(weather, loading, error),
                    transitionSpec = { fadeIn() togetherWith fadeOut() },
                    label = "weather-state"
                ) { state ->
                    when {
                        state.second -> LoadingWeather()
                        state.first != null -> WeatherContent(state.first!!)
                        else -> ErrorWeather(state.third ?: "Weather is unavailable.") { refreshKey++ }
                    }
                }
            }
        }
    }
}

@Composable
private fun WeatherContent(weather: CurrentWeather) {
    Column(Modifier.fillMaxSize()) {
        Text("CURRENT WEATHER", color = Muted, fontSize = 11.sp, letterSpacing = 2.sp, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(12.dp))
        Text("${weather.temperature}°", fontSize = 104.sp, lineHeight = 108.sp, fontWeight = FontWeight.Light, color = Color.White, letterSpacing = (-6).sp)
        Text(weatherDescription(weather.code), color = Color.White, fontSize = 21.sp, fontWeight = FontWeight.Medium)
        Spacer(Modifier.height(5.dp))
        Text("Feels like ${weather.feelsLike}°", color = Muted, fontSize = 14.sp)
        Spacer(Modifier.height(30.dp))
        Text("THE NEXT HOURS", color = Muted, fontSize = 11.sp, letterSpacing = 2.sp, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(12.dp))
        LazyRow(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            items(weather.hourly) { hour ->
                Column(
                    Modifier.width(76.dp).clip(RoundedCornerShape(24.dp))
                        .background(Color(0x332F465A)).padding(vertical = 15.dp, horizontal = 10.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text(hour.time, color = Muted, fontSize = 12.sp)
                    Spacer(Modifier.height(12.dp))
                    Text(weatherGlyph(hour.code), fontSize = 23.sp)
                    Spacer(Modifier.height(10.dp))
                    Text("${hour.temperature}°", color = Color.White, fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(5.dp))
                    Text("${hour.rainChance}%", color = Accent, fontSize = 11.sp)
                }
            }
        }
        Spacer(Modifier.height(24.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            MetricCard("FEELS LIKE", "${weather.feelsLike}°", Modifier.weight(1f))
            MetricCard("HUMIDITY", "${weather.humidity}%", Modifier.weight(1f))
            MetricCard("WIND", "${weather.windKph}", Modifier.weight(1f), "km/h")
        }
        Spacer(Modifier.height(12.dp))
        Text("Rain now · ${weather.precipitation} mm", color = Muted, fontSize = 12.sp)
        Spacer(Modifier.weight(1f))
        Text("Weather data · Open-Meteo", color = Muted.copy(alpha = 0.72f), fontSize = 11.sp)
    }
}

@Composable
private fun MetricCard(label: String, value: String, modifier: Modifier = Modifier, unit: String = "") {
    Column(
        modifier.clip(RoundedCornerShape(22.dp)).background(Color(0x332F465A)).padding(13.dp)
    ) {
        Text(label, color = Muted, fontSize = 9.sp, letterSpacing = 1.sp, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(9.dp))
        Text(value, color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.SemiBold)
        if (unit.isNotEmpty()) Text(unit, color = Muted, fontSize = 10.sp)
    }
}

@Composable
private fun LoadingWeather() {
    Box(Modifier.fillMaxWidth().height(360.dp), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            CircularProgressIndicator(color = Accent, strokeWidth = 2.dp, modifier = Modifier.size(30.dp))
            Spacer(Modifier.height(16.dp))
            Text("Reading the atmosphere…", color = Muted, fontSize = 14.sp)
        }
    }
}

@Composable
private fun ErrorWeather(message: String, retry: () -> Unit) {
    Column(Modifier.fillMaxWidth().padding(top = 90.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Text(message, color = Color.White, fontSize = 17.sp)
        Spacer(Modifier.height(12.dp))
        TextButton(onClick = retry) { Text("Try again") }
    }
}
