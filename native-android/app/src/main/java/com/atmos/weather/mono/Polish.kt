@file:OptIn(ExperimentalMaterial3Api::class)

package com.atmos.weather.mono

import android.content.Intent
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.animation.core.*
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import kotlin.math.abs
import kotlin.math.roundToInt

@Composable
internal fun RollingNumber(value: Int, suffix: String = "°") {
    AnimatedContent(
        targetState = value,
        transitionSpec = {
            val direction = if (targetState >= initialState) 1 else -1
            (slideInVertically { it * direction / 2 } + fadeIn(tween(260))) togetherWith
                (slideOutVertically { -it * direction / 2 } + fadeOut(tween(180)))
        },
        label = "rolling-temperature"
    ) { number ->
        Text("$number$suffix", fontSize = 124.sp, lineHeight = 128.sp,
            fontWeight = FontWeight.ExtraLight, letterSpacing = (-5).sp, maxLines = 1)
    }
}

@Composable
internal fun LoadingScreen(loading: Boolean, retry: () -> Unit) {
    val transition = rememberInfiniteTransition(label = "loading-shimmer")
    val phase by transition.animateFloat(0f, 1f,
        infiniteRepeatable(tween(1500, easing = LinearEasing)), label = "shimmer-phase")
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(Space.edge),
        verticalArrangement = Arrangement.spacedBy(Space.m), horizontalAlignment = Alignment.CenterHorizontally) {
        if (loading) {
            Canvas(Modifier.size(104.dp)) {
                repeat(3) { index ->
                    val progress = (phase + index / 3f) % 1f
                    drawCircle(androidx.compose.ui.graphics.Color.White.copy(alpha = 1f - progress),
                        radius = size.minDimension * progress / 2f, style = Stroke(2.dp.toPx()))
                }
                drawCircle(androidx.compose.ui.graphics.Color.White, 5.dp.toPx())
            }
            Text("Reading the sky", color = MaterialTheme.colorScheme.onSurfaceVariant)
            listOf(142, 100, 164).forEachIndexed { index, height ->
                Box(Modifier.fillMaxWidth().height(height.dp)
                    .graphicsLayer { alpha = 0.42f + 0.35f * abs(((phase + index * 0.22f) % 1f) * 2f - 1f) }
                    .clip(RoundedCornerShape(24.dp)).background(MaterialTheme.colorScheme.surfaceContainer))
            }
        } else {
            Spacer(Modifier.height(Space.xxl))
            Text("Couldn't load the weather", fontSize = 22.sp, fontWeight = FontWeight.SemiBold)
            Text("Check your connection and try again.", color = MaterialTheme.colorScheme.onSurfaceVariant)
            Button(onClick = retry, modifier = Modifier.fillMaxWidth().height(56.dp)) { Text("Try again") }
        }
    }
}

@Composable
internal fun WeatherParticles(code: Int, modifier: Modifier = Modifier) {
    val snow = code in 71..77 || code == 85 || code == 86
    val rain = code in 51..67 || code in 80..82 || code in 95..99
    if (!snow && !rain) return
    val motion = rememberInfiniteTransition(label = "weather-particles")
    val phase by motion.animateFloat(0f, 1f,
        infiniteRepeatable(tween(if (snow) 4200 else 1250, easing = LinearEasing)), label = "particle-phase")
    val ink = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.20f)
    Canvas(modifier) {
        repeat(30) { index ->
            val x = size.width * ((index * 0.618f) % 1f)
            val y = size.height * ((phase + index * 0.377f) % 1f)
            if (snow) drawCircle(ink, 2.2.dp.toPx(), Offset(x, y))
            else drawLine(ink, Offset(x, y), Offset(x - 2.dp.toPx(), y + 12.dp.toPx()),
                1.35.dp.toPx(), StrokeCap.Round)
        }
    }
}

private data class CurrentExtras(val uv: Double?, val visibilityKm: Double?, val dewPoint: Double?,
    val gust: Double?, val direction: Double?, val precipitation: Double?)

private suspend fun loadCurrentExtras(city: City): CurrentExtras = withContext(Dispatchers.IO) {
    val query = "latitude=${city.lat}&longitude=${city.lon}&timezone=auto"
    val url = URL("https://api.open-meteo.com/v1/forecast?$query" +
        "&current=uv_index,dew_point_2m,wind_gusts_10m,wind_direction_10m,precipitation&hourly=visibility")
    val connection = (url.openConnection() as HttpURLConnection).apply {
        connectTimeout = 10_000; readTimeout = 10_000; requestMethod = "GET"
    }
    try {
        val status = connection.responseCode
        check(status in 200..299) { "Weather details returned HTTP $status" }
        val root = JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
        val current = root.getJSONObject("current")
        val hourly = root.getJSONObject("hourly")
        val currentHour = current.optString("time").take(13)
        val times = hourly.getJSONArray("time")
        val visibility = hourly.getJSONArray("visibility")
        val hourIndex = (0 until times.length()).firstOrNull { times.optString(it).take(13) == currentHour } ?: 0
        fun optional(key: String): Double? = current.optDouble(key, Double.NaN)
            .takeUnless { it.isNaN() || it.isInfinite() }
        val visible = visibility.optDouble(hourIndex, Double.NaN)
            .takeUnless { it.isNaN() || it.isInfinite() }?.div(1000.0)
        CurrentExtras(optional("uv_index"), visible, optional("dew_point_2m"),
            optional("wind_gusts_10m"), optional("wind_direction_10m"), optional("precipitation"))
    } finally { connection.disconnect() }
}

@Composable
private fun DetailMetric(title: String, value: String, note: String, modifier: Modifier = Modifier) {
    MonoCard(modifier.heightIn(min = 128.dp)) {
        Label(title); Spacer(Modifier.height(Space.l))
        Text(value, fontSize = 26.sp, fontWeight = FontWeight.Light)
        Text(note, fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
private fun GaugeMetric(title: String, value: String, note: String, fraction: Float, modifier: Modifier = Modifier) {
    val fill = remember { Animatable(0f) }
    LaunchedEffect(fraction) { fill.animateTo(fraction.coerceIn(0f, 1f), tween(850, easing = FastOutSlowInEasing)) }
    MonoCard(modifier.heightIn(min = 128.dp)) {
        Label(title)
        Box(Modifier.fillMaxWidth().padding(vertical = Space.s), contentAlignment = Alignment.Center) {
            val ink = MaterialTheme.colorScheme.onSurface
            Canvas(Modifier.size(76.dp)) {
                val stroke = Stroke(6.dp.toPx(), cap = StrokeCap.Round)
                drawArc(ink.copy(alpha = 0.14f), 135f, 270f, false, style = stroke)
                drawArc(ink, 135f, 270f * fill.value, false, style = stroke)
            }
            Text(value, fontSize = 20.sp, fontWeight = FontWeight.SemiBold)
        }
        Text(note, fontSize = 11.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
private fun WindDirectionMetric(speed: Int, gust: Double?, direction: Double?, modifier: Modifier = Modifier) {
    val angle by animateFloatAsState(
        targetValue = (direction ?: 0.0).toFloat(),
        animationSpec = spring(dampingRatio = 0.72f, stiffness = 360f),
        label = "wind-compass"
    )
    MonoCard(modifier.heightIn(min = 128.dp)) {
        Label("Wind")
        Text("$speed km/h", fontSize = 25.sp, fontWeight = FontWeight.Light)
        Text("Gusts ${gust?.let { "${it.roundToInt()} km/h" } ?: "—"}",
            fontSize = 11.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
        val ink = MaterialTheme.colorScheme.onSurface
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
            Canvas(Modifier.size(58.dp)) {
                drawCircle(ink.copy(alpha = 0.16f), style = Stroke(1.5.dp.toPx()))
                rotate(angle) {
                    drawLine(ink, Offset(center.x, size.height - 8.dp.toPx()),
                        Offset(center.x, 8.dp.toPx()), 2.5.dp.toPx(), StrokeCap.Round)
                    drawCircle(ink, 4.dp.toPx(), Offset(center.x, 8.dp.toPx()))
                }
            }
        }
        Text(direction?.let {
            "From " + listOf("N", "NE", "E", "SE", "S", "SW", "W", "NW")[((it + 22.5) / 45).toInt() % 8]
        } ?: "Direction unavailable", fontSize = 11.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
internal fun Conditions(city: City, useFahrenheit: Boolean, weather: Weather) {
    var retry by remember(city) { mutableIntStateOf(0) }
    val result by produceState<Result<CurrentExtras>?>(initialValue = null, city, retry) {
        value = runCatching { loadCurrentExtras(city) }
    }
    val extras = result?.getOrNull()
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(Space.edge),
        verticalArrangement = Arrangement.spacedBy(Space.m)) {
        if (extras == null) {
            if (result == null) {
                LinearProgressIndicator(Modifier.fillMaxWidth())
                Text("Loading current conditions…", color = MaterialTheme.colorScheme.onSurfaceVariant)
            } else {
                Text("Some current details are unavailable.", color = MaterialTheme.colorScheme.onSurfaceVariant)
                OutlinedButton(onClick = { retry++ }, modifier = Modifier.fillMaxWidth().height(48.dp)) {
                    Text("Retry details")
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(Space.m)) {
                DetailMetric("Feels like", "${weather.feels}°", "Apparent temperature", Modifier.weight(1f))
                DetailMetric("Humidity", "${weather.humidity}%", "Relative humidity", Modifier.weight(1f))
            }
            Row(horizontalArrangement = Arrangement.spacedBy(Space.m)) {
                DetailMetric("Wind", "${weather.wind} km/h", "Current wind speed", Modifier.weight(1f))
                DetailMetric("Pressure", "${weather.pressure} hPa", "Mean sea-level pressure", Modifier.weight(1f))
            }
            return@Column
        }
        val dew = extras.dewPoint?.let { "${if (useFahrenheit) fahrenheit(it.roundToInt()) else it.roundToInt()}°" } ?: "—"
        val direction = extras.direction?.let {
            listOf("N", "NE", "E", "SE", "S", "SW", "W", "NW")[((it + 22.5) / 45).toInt() % 8]
        } ?: "—"
        Row(horizontalArrangement = Arrangement.spacedBy(Space.m)) {
            WindDirectionMetric(weather.wind, extras.gust, extras.direction, Modifier.weight(1f))
            DetailMetric("Gusts", extras.gust?.let { "${it.roundToInt()} km/h" } ?: "—", "Peak wind", Modifier.weight(1f))
        }
        Row(horizontalArrangement = Arrangement.spacedBy(Space.m)) {
            GaugeMetric("UV index", extras.uv?.let { it.roundToInt().toString() } ?: "—",
                extras.uv?.let { if (it >= 6) "High · protection advised" else if (it >= 3) "Moderate" else "Low" } ?: "Not reported", ((extras.uv ?: 0.0) / 11.0).toFloat(), Modifier.weight(1f))
            GaugeMetric("Humidity", "${weather.humidity}%", "Dew point $dew", weather.humidity / 100f, Modifier.weight(1f))
        }
        Row(horizontalArrangement = Arrangement.spacedBy(Space.m)) {
            DetailMetric("Visibility", extras.visibilityKm?.let { "%.1f km".format(it) } ?: "—", "Hourly observation", Modifier.weight(1f))
            DetailMetric("Pressure", "${weather.pressure} hPa", "Mean sea-level pressure", Modifier.weight(1f))
        }
        DetailMetric("Precipitation now", extras.precipitation?.let { "%.1f mm".format(it) } ?: "—", "Current precipitation")
    }
}

@Composable
internal fun OptionsButton(vm: MonoViewModel) {
    var open by remember { mutableStateOf(false) }
    val context = LocalContext.current
    TextButton(onClick = { open = true }, modifier = Modifier.height(48.dp)) { Text("Options") }
    if (open) ModalBottomSheet(onDismissRequest = { open = false },
        containerColor = MaterialTheme.colorScheme.surfaceContainer) {
        Column(Modifier.fillMaxWidth().padding(horizontal = Space.edge).padding(bottom = Space.xl),
            verticalArrangement = Arrangement.spacedBy(Space.m)) {
            Text(vm.city.name, fontSize = 22.sp, fontWeight = FontWeight.Bold)
            Label("Temperature unit")
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(Space.s)) {
                listOf(false to "Celsius", true to "Fahrenheit").forEach { (isF, label) ->
                    val selected = vm.fahrenheit == isF
                    if (selected) FilledTonalButton(onClick = { vm.useFahrenheit(isF) },
                        modifier = Modifier.weight(1f).height(48.dp)) { Text(label) }
                    else OutlinedButton(onClick = { vm.useFahrenheit(isF) },
                        modifier = Modifier.weight(1f).height(48.dp)) { Text(label) }
                }
            }
            OutlinedButton(onClick = vm::toggleSavedCity,
                modifier = Modifier.fillMaxWidth().height(48.dp)) {
                Text(if (vm.city in vm.savedCities) "Remove saved city" else "Save city")
            }
            OutlinedButton(onClick = {
                vm.shownWeather?.let { weather ->
                    val share = "${vm.city.name}: ${weather.temp}°, feels like ${weather.feels}°."
                    val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, share)
                    context.startActivity(Intent.createChooser(send, "Share weather"))
                }
            }, modifier = Modifier.fillMaxWidth().height(48.dp), enabled = vm.shownWeather != null) {
                Text("Share weather")
            }
            Button(onClick = { vm.refresh(); open = false },
                modifier = Modifier.fillMaxWidth().height(56.dp)) { Text("Refresh now") }
        }
    }
}
