package com.atmos.weather.ui

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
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
import com.atmos.weather.ui.theme.atmosColorScheme
import com.atmos.weather.ui.theme.paletteForWeather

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
    val palette = paletteForWeather(weather?.code ?: 2, weather?.isDay ?: true)
    MaterialTheme(colorScheme = atmosColorScheme(palette)) {
        Surface(Modifier.fillMaxSize(), color = palette.background) {
            Column(
                Modifier.fillMaxSize().background(
                    Brush.verticalGradient(listOf(palette.midBackground, palette.background, palette.background))
                ).verticalScroll(rememberScrollState()).padding(horizontal = 22.dp, vertical = 20.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("ATMOS", color = palette.accent, fontSize = 13.sp, fontWeight = FontWeight.Bold, letterSpacing = 3.sp)
                        Spacer(Modifier.height(7.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Outlined.LocationOn, null, tint = palette.muted, modifier = Modifier.size(17.dp))
                            Text("Dhaka, Bangladesh", color = Color.White, fontSize = 15.sp, fontWeight = FontWeight.Medium)
                        }
                    }
                    IconButton(onClick = { refreshKey++ }, enabled = !loading) {
                        Icon(Icons.Outlined.Refresh, "Refresh weather", tint = Color.White)
                    }
                }
                Spacer(Modifier.height(28.dp))
                AnimatedContent(
                    targetState = Triple(weather, loading, error),
                    transitionSpec = { fadeIn() togetherWith fadeOut() },
                    label = "weather-state"
                ) { state ->
                    when {
                        state.second -> LoadingWeather(palette)
                        state.first != null -> WeatherContent(state.first!!, palette)
                        else -> ErrorWeather(state.third ?: "Weather is unavailable.", palette) { refreshKey++ }
                    }
                }
            }
        }
    }
}

@Composable
private fun WeatherContent(weather: CurrentWeather, palette: com.atmos.weather.ui.theme.AtmosPalette) {
    Column(Modifier.fillMaxWidth()) {
        Text("CURRENT WEATHER", color = palette.muted, fontSize = 11.sp, letterSpacing = 2.sp, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(8.dp))
        Text("${weather.temperature}°", fontSize = 104.sp, lineHeight = 108.sp, fontWeight = FontWeight.Light, color = Color.White, letterSpacing = (-6).sp)
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(weatherGlyph(weather.code), fontSize = 25.sp)
            Spacer(Modifier.width(10.dp))
            Text(weatherDescription(weather.code), color = Color.White, fontSize = 21.sp, fontWeight = FontWeight.Medium)
        }
        Spacer(Modifier.height(5.dp))
        Text("Feels like ${weather.feelsLike}°", color = palette.muted, fontSize = 14.sp)
        Spacer(Modifier.height(30.dp))
        SectionLabel("THE NEXT HOURS", palette.muted)
        Spacer(Modifier.height(12.dp))
        LazyRow(horizontalArrangement = Arrangement.spacedBy(10.dp), contentPadding = PaddingValues(end = 4.dp)) {
            items(weather.hourly) { hour ->
                Column(
                    Modifier.width(76.dp).clip(RoundedCornerShape(26.dp))
                        .background(palette.surface.copy(alpha = 0.72f)).padding(vertical = 15.dp, horizontal = 10.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text(hour.time, color = palette.muted, fontSize = 12.sp)
                    Spacer(Modifier.height(12.dp))
                    Text(weatherGlyph(hour.code), fontSize = 23.sp)
                    Spacer(Modifier.height(10.dp))
                    Text("${hour.temperature}°", color = Color.White, fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(5.dp))
                    Text("${hour.rainChance}%", color = palette.accent, fontSize = 11.sp)
                }
            }
        }
        Spacer(Modifier.height(26.dp))
        SectionLabel("WEATHER DETAILS", palette.muted)
        Spacer(Modifier.height(12.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            MetricCard("FEELS LIKE", "${weather.feelsLike}°", Modifier.weight(1f), palette)
            MetricCard("HUMIDITY", "${weather.humidity}%", Modifier.weight(1f), palette)
        }
        Spacer(Modifier.height(10.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            MetricCard("WIND", "${weather.windKph} km/h", Modifier.weight(1f), palette)
            MetricCard("PRECIPITATION", "${weather.precipitation} mm", Modifier.weight(1f), palette)
        }
        Spacer(Modifier.height(10.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            MetricCard("UV INDEX", String.format("%.1f", weather.uvIndex), Modifier.weight(1f), palette)
            MetricCard("SUNRISE", weather.sunrise, Modifier.weight(1f), palette)
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            MetricCard("SUNSET", weather.sunset, Modifier.weight(1f), palette)
            MetricCard("DAYLIGHT", daylightDuration(weather.sunrise, weather.sunset), Modifier.weight(1f), palette)
        }
        Spacer(Modifier.height(26.dp))
        Text("Weather data · Open-Meteo", color = palette.muted.copy(alpha = 0.75f), fontSize = 11.sp)
        Spacer(Modifier.height(12.dp))
    }
}

private fun daylightDuration(sunrise: String, sunset: String): String {
    fun minutes(value: String): Int {
        val parts = value.split(":")
        return parts[0].toIntOrNull()?.times(60)?.plus(parts.getOrNull(1)?.toIntOrNull() ?: 0) ?: 0
    }
    val duration = (minutes(sunset) - minutes(sunrise)).coerceAtLeast(0)
    return "${duration / 60}h ${duration % 60}m"
}

@Composable
private fun SectionLabel(label: String, muted: Color) {
    Text(label, color = muted, fontSize = 11.sp, letterSpacing = 2.sp, fontWeight = FontWeight.SemiBold)
}

@Composable
private fun MetricCard(label: String, value: String, modifier: Modifier, palette: com.atmos.weather.ui.theme.AtmosPalette) {
    Column(modifier.clip(RoundedCornerShape(26.dp)).background(palette.surface.copy(alpha = 0.78f)).padding(16.dp)) {
        Text(label, color = palette.muted, fontSize = 9.sp, letterSpacing = 1.sp, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(10.dp))
        Text(value, color = Color.White, fontSize = 21.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

@Composable
private fun LoadingWeather(palette: com.atmos.weather.ui.theme.AtmosPalette) {
    Box(Modifier.fillMaxWidth().height(360.dp), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            CircularProgressIndicator(color = palette.accent, strokeWidth = 2.dp, modifier = Modifier.size(30.dp))
            Spacer(Modifier.height(16.dp))
            Text("Reading the atmosphere…", color = palette.muted, fontSize = 14.sp)
        }
    }
}

@Composable
private fun ErrorWeather(message: String, palette: com.atmos.weather.ui.theme.AtmosPalette, retry: () -> Unit) {
    Column(Modifier.fillMaxWidth().padding(top = 90.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Text(message, color = Color.White, fontSize = 17.sp)
        Spacer(Modifier.height(12.dp))
        TextButton(onClick = retry) { Text("Try again") }
    }
}
