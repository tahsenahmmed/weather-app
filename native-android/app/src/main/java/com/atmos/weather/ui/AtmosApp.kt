package com.atmos.weather.ui

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.geometry.Offset
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.LocationOn
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material.icons.outlined.SystemUpdateAlt
import androidx.compose.material3.*
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import com.atmos.weather.data.CityPreferences
import com.atmos.weather.data.CurrentWeather
import com.atmos.weather.data.GeoCity
import com.atmos.weather.data.WeatherRepository
import com.atmos.weather.data.daylightDuration
import com.atmos.weather.data.uvCategory
import com.atmos.weather.data.weatherDescription
import com.atmos.weather.data.weatherGlyph
import com.atmos.weather.ui.theme.atmosColorScheme
import com.atmos.weather.ui.theme.paletteForWeather
import kotlinx.coroutines.launch

@Composable
fun AtmosApp(updateDownloaded: Boolean = false, onCompleteUpdate: () -> Unit = {}, apkUpdateMessage: String? = null, checkingApkUpdate: Boolean = false, onCheckApkUpdate: () -> Unit = {}, onDismissApkUpdate: () -> Unit = {}) {
    val repository = remember { WeatherRepository() }
    var weather by remember { mutableStateOf<CurrentWeather?>(null) }
    var city by remember { mutableStateOf(GeoCity("Dhaka", "Bangladesh", null, 23.8103, 90.4125)) }
    var cityReady by remember { mutableStateOf(false) }
    val context = LocalContext.current
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var refreshKey by remember { mutableIntStateOf(0) }
    var showCitySearch by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()

    LaunchedEffect(Unit) {
        try { city = CityPreferences.load(context) ?: city }
        catch (_: Exception) { /* Keep the default city if preferences cannot be read. */ }
        finally { cityReady = true }
    }

    LaunchedEffect(refreshKey, city, cityReady) {
        if (!cityReady) return@LaunchedEffect
        loading = true
        error = null
        try { weather = repository.loadWeather(city.latitude, city.longitude) }
        catch (exception: Exception) {
            error = when {
                exception.message?.contains("Unable to resolve host", ignoreCase = true) == true ->
                    "No internet connection. Check your network and retry."
                exception.message?.contains("timed out", ignoreCase = true) == true ->
                    "The weather service took too long to respond. Try again."
                else -> "Weather couldn't load: ${exception.message ?: "Unknown network error"}"
            }
        }
        finally { loading = false }
    }

    val darkTheme = isSystemInDarkTheme()
    val targetPalette = paletteForWeather(weather?.code ?: 2, weather?.isDay ?: true, darkTheme)
    val palette = targetPalette.copy(
        background = animateColorAsState(targetPalette.background, label = "weather-background").value,
        midBackground = animateColorAsState(targetPalette.midBackground, label = "weather-midground").value,
        surface = animateColorAsState(targetPalette.surface, label = "weather-surface").value,
        accent = animateColorAsState(targetPalette.accent, label = "weather-accent").value,
        muted = animateColorAsState(targetPalette.muted, label = "weather-muted").value,
        glow = animateColorAsState(targetPalette.glow, label = "weather-glow").value,
        foreground = animateColorAsState(targetPalette.foreground, label = "weather-foreground").value
    )
    MaterialTheme(colorScheme = atmosColorScheme(palette, darkTheme)) {
        Surface(Modifier.fillMaxSize(), color = palette.background) {
            Box(
                Modifier.fillMaxSize().background(palette.background).windowInsetsPadding(WindowInsets.safeDrawing),
                contentAlignment = Alignment.TopCenter
            ) {
            Column(
                Modifier.fillMaxWidth().widthIn(max = 600.dp).verticalScroll(rememberScrollState())
                    .padding(horizontal = 22.dp, vertical = 10.dp)
            ) {
                if (loading && weather == null) {
                    AtmosLoadingScreen(palette)
                } else {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    Column(Modifier.weight(1f)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Outlined.LocationOn, null, tint = palette.muted, modifier = Modifier.size(17.dp))
                            Text(city.displayName, color = palette.foreground, fontSize = 14.sp, fontWeight = FontWeight.Medium, maxLines = 1)
                        }
                    }
                    Surface(shape = RoundedCornerShape(50), color = palette.surface.copy(alpha = 0.82f)) {
                        IconButton(onClick = { showCitySearch = true }) {
                            Icon(Icons.Outlined.Search, "Search city", tint = palette.accent)
                        }
                    }
                    Surface(shape = RoundedCornerShape(50), color = palette.surface.copy(alpha = 0.82f)) {
                        IconButton(onClick = onCheckApkUpdate, enabled = !checkingApkUpdate) {
                            if (checkingApkUpdate) CircularProgressIndicator(Modifier.size(18.dp), strokeWidth = 2.dp)
                            else Icon(Icons.Outlined.SystemUpdateAlt, contentDescription = "Check APK updates", tint = palette.accent)
                        }
                    }
                    Surface(shape = RoundedCornerShape(50), color = palette.surface.copy(alpha = 0.82f)) {
                        IconButton(onClick = { refreshKey++ }, enabled = !loading) {
                            Icon(Icons.Outlined.Refresh, "Refresh weather", tint = palette.accent)
                        }
                    }
                }
                Spacer(Modifier.height(24.dp))
                AnimatedContent(
                    targetState = Triple(weather, loading, error),
                    transitionSpec = { fadeIn() togetherWith fadeOut() },
                    label = "weather-state"
                ) { state ->
                    when {
                        state.second && state.first != null -> WeatherContent(state.first!!, palette)
                        state.first != null -> WeatherContent(state.first!!, palette)
                        else -> ErrorWeather(state.third ?: "Weather is unavailable.", palette) { refreshKey++ }
                    }
                }
                }
            }
            }
        }
        if (apkUpdateMessage != null) {
            AlertDialog(
                onDismissRequest = onDismissApkUpdate,
                title = { Text("Atmos APK updater") },
                text = { Text(apkUpdateMessage) },
                confirmButton = { TextButton(onClick = onCheckApkUpdate) { Text("Check again") } },
                dismissButton = { TextButton(onClick = onDismissApkUpdate) { Text("Close") } }
            )
        }
        if (updateDownloaded) {
            AlertDialog(
                onDismissRequest = {},
                title = { Text("Atmos update ready") },
                text = { Text("The update has downloaded. Restart Atmos to finish installing it.") },
                confirmButton = {
                    TextButton(onClick = onCompleteUpdate) { Text("Restart now") }
                }
            )
        }
        if (showCitySearch) {
            CitySearchDialog(
                repository = repository,
                palette = palette,
                onDismiss = { showCitySearch = false },
                onSelect = { selected ->
                    city = selected
                    showCitySearch = false
                    scope.launch {
                        try { CityPreferences.save(context, selected) }
                        catch (_: Exception) { error = "City selected, but it could not be saved on this device." }
                    }
                }
            )
        }
    }
}

@Composable
private fun CitySearchDialog(
    repository: WeatherRepository,
    palette: com.atmos.weather.ui.theme.AtmosPalette,
    onDismiss: () -> Unit,
    onSelect: (GeoCity) -> Unit
) {
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<GeoCity>>(emptyList()) }
    var searching by remember { mutableStateOf(false) }
    var searched by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf<String?>(null) }
    val scope = rememberCoroutineScope()

    fun search() {
        if (query.trim().length < 2 || searching) return
        scope.launch {
            searching = true
            searched = true
            message = null
            try {
                results = repository.searchCities(query)
                if (results.isEmpty()) message = "No matching cities found."
            } catch (_: Exception) {
                message = "Search failed. Check your connection and try again."
            } finally { searching = false }
        }
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("Find a city") },
        text = {
            Column {
                OutlinedTextField(
                    value = query,
                    onValueChange = { query = it },
                    modifier = Modifier.fillMaxWidth(),
                    singleLine = true,
                    placeholder = { Text("Search city or place") },
                    trailingIcon = {
                        IconButton(onClick = { search() }, enabled = query.trim().length >= 2 && !searching) {
                            Icon(Icons.Outlined.Search, "Search")
                        }
                    }
                )
                Spacer(Modifier.height(8.dp))
                if (searching) {
                    LinearProgressIndicator(Modifier.fillMaxWidth())
                } else if (message != null) {
                    Text(message!!, color = palette.muted, modifier = Modifier.padding(vertical = 12.dp))
                } else if (!searched) {
                    Text("Search worldwide by city name.", color = palette.muted, fontSize = 13.sp)
                }
                LazyColumn(Modifier.heightIn(max = 320.dp)) {
                    items(results) { result ->
                        Column(
                            Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp))
                                .clickable { onSelect(result) }.padding(vertical = 12.dp, horizontal = 8.dp)
                        ) {
                            Text(result.name, color = palette.foreground, fontWeight = FontWeight.SemiBold)
                            Text(listOfNotNull(result.admin1, result.country).distinct().joinToString(", "),
                                color = palette.muted, fontSize = 12.sp)
                        }
                    }
                }
            }
        },
        confirmButton = {
            TextButton(onClick = { search() }, enabled = query.trim().length >= 2 && !searching) { Text("Search") }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text("Close") } }
    )
}

@Composable
private fun WeatherContent(weather: CurrentWeather, palette: com.atmos.weather.ui.theme.AtmosPalette) {
    val weekLow = weather.daily.minOfOrNull { it.low } ?: 0
    val weekHigh = weather.daily.maxOfOrNull { it.high } ?: 1
    val weekSpan = (weekHigh - weekLow).coerceAtLeast(1).toFloat()
    var selectedHourTime by remember { mutableStateOf<String?>(null) }
    Column(Modifier.fillMaxWidth()) {
        // Expressive temperature hero: the temperature remains the primary visual anchor.
        val configuration = LocalConfiguration.current
        val heroHeight = (configuration.screenHeightDp.dp * 0.48f).coerceIn(390.dp, 520.dp)
        Box(
            Modifier.fillMaxWidth().heightIn(min = heroHeight)
                .animateContentSize().padding(horizontal = 4.dp, vertical = 22.dp)
        ) {
            Column(
                Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                AnimatedContent(targetState = weather.code, label = "hero-weather-icon") { code ->
                    WeatherIcon(code, palette.foreground, Modifier.size(76.dp))
                }
                Spacer(Modifier.height(12.dp))
                AnimatedContent(targetState = weather.temperature, label = "hero-temperature") { temperature ->
                    Text(
                        "$temperature°",
                        fontSize = 104.sp,
                        lineHeight = 108.sp,
                        fontWeight = FontWeight.Light,
                        color = palette.foreground,
                        letterSpacing = (-7).sp,
                        maxLines = 1
                    )
                }
                Text(
                    weatherDescription(weather.code),
                    color = palette.foreground,
                    fontSize = 21.sp,
                    fontWeight = FontWeight.SemiBold
                )
                Spacer(Modifier.height(8.dp))
                Text(
                    "Feels like ${weather.feelsLike}°",
                    color = palette.muted,
                    fontSize = 14.sp
                )
                weather.daily.firstOrNull()?.let { today ->
                    Spacer(Modifier.height(20.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(24.dp)) {
                        Text("H ${today.high}°", color = palette.foreground, fontSize = 14.sp, fontWeight = FontWeight.Medium)
                        Text("L ${today.low}°", color = palette.muted, fontSize = 14.sp)
                    }
                }
            }
        }
        Spacer(Modifier.height(24.dp))
        SectionLabel("HOURLY", palette.muted)
        Spacer(Modifier.height(12.dp))
        LazyRow(horizontalArrangement = Arrangement.spacedBy(10.dp), contentPadding = PaddingValues(end = 4.dp)) {
            items(weather.hourly) { hour ->
                val selected = selectedHourTime == hour.time
                Column(
                    Modifier.width(64.dp)
                        .clickable { selectedHourTime = if (selected) null else hour.time }
                        .animateContentSize()
                        .padding(vertical = 12.dp, horizontal = 5.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(Modifier.height(14.dp), contentAlignment = Alignment.Center) {
                        Text(
                            hour.dayLabel.ifBlank { " " },
                            color = palette.accent,
                            fontSize = 10.sp,
                            fontWeight = FontWeight.SemiBold,
                            maxLines = 1
                        )
                    }
                    Text(hour.time, color = palette.muted, fontSize = 12.sp)
                    Spacer(Modifier.height(12.dp))
                    WeatherIcon(hour.code, if (selected) palette.foreground else palette.muted, Modifier.size(26.dp))
                    Spacer(Modifier.height(10.dp))
                    Text("${hour.temperature}°", color = palette.foreground, fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(5.dp))
                    Text("${hour.rainChance}%", color = palette.muted, fontSize = 11.sp)
                }
            }
        }
        selectedHourTime?.let { selectedTime ->
            weather.hourly.firstOrNull { it.time == selectedTime }?.let { selected ->
                Column(
                    Modifier.fillMaxWidth().padding(top = 12.dp).animateContentSize()
                ) {
                    Row(
                        Modifier.padding(vertical = 12.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Column {
                            Text(selected.time, color = palette.muted, fontSize = 12.sp)
                            Text(weatherDescription(selected.code), color = palette.foreground, fontSize = 14.sp, fontWeight = FontWeight.Medium)
                        }
                        WeatherIcon(selected.code, palette.foreground, Modifier.size(28.dp))
                        Text("${selected.temperature}°", color = palette.foreground, fontSize = 22.sp, fontWeight = FontWeight.Medium)
                        Text("${selected.rainChance}% rain", color = palette.accent, fontSize = 12.sp)
                    }
                }
            }
        }
        Spacer(Modifier.height(24.dp))
        SectionLabel("7 DAYS", palette.muted)
        Spacer(Modifier.height(12.dp))
        Column(verticalArrangement = Arrangement.spacedBy(9.dp)) {
            weather.daily.forEachIndexed { index, day ->
                Row(
                    Modifier.fillMaxWidth().clip(
                        RoundedCornerShape(
                            topStart = if (index == 0) 30.dp else 22.dp,
                            topEnd = if (index == 0) 30.dp else 22.dp,
                            bottomEnd = if (index == 0) 30.dp else 22.dp,
                            bottomStart = if (index == 0) 30.dp else 22.dp
                        )
                    ).padding(horizontal = 2.dp, vertical = 15.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(Modifier.width(62.dp)) {
                        Text(day.day, color = palette.foreground, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                        Text("${day.rainChance}% rain", color = palette.accent, fontSize = 10.sp)
                    }
                    WeatherIcon(day.code, palette.foreground, Modifier.width(42.dp).height(28.dp))
                    Spacer(Modifier.weight(1f))
                    Text("${day.low}°", color = palette.muted, fontSize = 14.sp, modifier = Modifier.width(38.dp))
                    BoxWithConstraints(
                        Modifier.width(62.dp).height(6.dp).clip(RoundedCornerShape(50))
                            .background(palette.muted.copy(alpha = 0.20f))
                    ) {
                        val rangeStart = ((day.low - weekLow) / weekSpan).coerceIn(0f, 1f)
                        val rangeEnd = ((day.high - weekLow) / weekSpan).coerceIn(rangeStart, 1f)
                        Box(
                            Modifier
                                .offset(x = maxWidth * rangeStart)
                                .width((maxWidth * (rangeEnd - rangeStart)).coerceAtLeast(4.dp))
                                .fillMaxHeight()
                                .clip(RoundedCornerShape(50))
                                .background(palette.accent)
                        )
                    }
                    Spacer(Modifier.width(10.dp))
                    Text("${day.high}°", color = palette.foreground, fontSize = 15.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
        Spacer(Modifier.height(28.dp))
        SectionLabel("DETAILS", palette.muted)
        Spacer(Modifier.height(12.dp))
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                MetricCard("FEELS LIKE", "${weather.feelsLike}°", Modifier.weight(1f), palette)
                MetricCard("HUMIDITY", "${weather.humidity}%", Modifier.weight(1f), palette)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                MetricCard("WIND", "${weather.windKph} km/h", Modifier.weight(1f), palette)
                MetricCard("PRECIPITATION", "${weather.precipitation} mm", Modifier.weight(1f), palette)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                MetricCard("UV INDEX · ${uvCategory(weather.uvIndex)}", String.format("%.1f", weather.uvIndex), Modifier.weight(1f), palette)
                MetricCard("SUNRISE", weather.sunrise, Modifier.weight(1f), palette)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                MetricCard("SUNSET", weather.sunset, Modifier.weight(1f), palette)
                MetricCard("DAYLIGHT", daylightDuration(weather.sunrise, weather.sunset), Modifier.weight(1f), palette)
            }
        }
        Spacer(Modifier.height(26.dp))
        
        Spacer(Modifier.height(12.dp))
    }
}

@Composable
private fun SectionLabel(label: String, muted: Color) {
    Text(label, color = muted, fontSize = 12.sp, letterSpacing = 1.6.sp, fontWeight = FontWeight.SemiBold)
}

@Composable
private fun MetricCard(label: String, value: String, modifier: Modifier, palette: com.atmos.weather.ui.theme.AtmosPalette) {
    Column(modifier.animateContentSize().padding(horizontal = 4.dp, vertical = 14.dp)) {
        Text(label, color = palette.muted, fontSize = 10.sp, letterSpacing = 0.55.sp, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(10.dp))
        Text(value, color = palette.foreground, fontSize = 20.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

@Composable
private fun AtmosLoadingScreen(palette: com.atmos.weather.ui.theme.AtmosPalette) {
    Box(
        Modifier.fillMaxWidth().heightIn(min = 360.dp),
        contentAlignment = Alignment.Center
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Surface(
                shape = RoundedCornerShape(28.dp),
                color = palette.surface,
                tonalElevation = 3.dp,
                modifier = Modifier.size(76.dp)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Text(
                        "A",
                        color = palette.accent,
                        fontSize = 38.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
            Spacer(Modifier.height(28.dp))
            Text(
                "ATMOS",
                color = palette.foreground,
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold,
                letterSpacing = 3.sp
            )
            Spacer(Modifier.height(8.dp))
            Spacer(Modifier.height(20.dp))
            CircularProgressIndicator(
                modifier = Modifier.size(28.dp),
                color = palette.accent,
                strokeWidth = 2.5.dp,
                trackColor = palette.accent.copy(alpha = 0.14f)
            )
        }
    }
}

@Composable
private fun WeatherIcon(code: Int, tint: Color, modifier: Modifier = Modifier) {
    Canvas(modifier) {
        val unit = minOf(size.width, size.height) / 48f
        fun p(x: Float, y: Float) = Offset(x * size.width / 48f, y * size.height / 48f)
        val line = Stroke(width = 2.3f * unit, cap = StrokeCap.Round)
        when (code) {
            0 -> {
                drawCircle(tint, 8f * unit, p(24f, 24f), style = line)
                for (i in 0 until 8) {
                    val a = Math.PI * i / 4.0
                    drawLine(tint, p(24f + kotlin.math.cos(a).toFloat() * 14f, 24f + kotlin.math.sin(a).toFloat() * 14f),
                        p(24f + kotlin.math.cos(a).toFloat() * 19f, 24f + kotlin.math.sin(a).toFloat() * 19f),
                        line.width, cap = StrokeCap.Round)
                }
            }
            else -> {
                val cloud = Path().apply {
                    moveTo(p(8f, 31f))
                    quadraticTo(p(4f, 31f).x, p(4f, 31f).y, p(5f, 24f).x, p(5f, 24f).y)
                    quadraticTo(p(7f, 17f).x, p(7f, 17f).y, p(14f, 17f).x, p(14f, 17f).y)
                    quadraticTo(p(17f, 6f).x, p(17f, 6f).y, p(28f, 9f).x, p(28f, 9f).y)
                    quadraticTo(p(36f, 10f).x, p(36f, 10f).y, p(37f, 19f).x, p(37f, 19f).y)
                    quadraticTo(p(45f, 18f).x, p(45f, 18f).y, p(45f, 25f).x, p(45f, 25f).y)
                    quadraticTo(p(45f, 31f).x, p(45f, 31f).y, p(38f, 31f).x, p(38f, 31f).y)
                    close()
                }
                drawPath(cloud, tint, style = line)
                when (code) {
                    in 51..67, in 80..82 -> listOf(15f, 25f, 35f).forEach { x ->
                        drawLine(tint, p(x, 35f), p(x - 3f, 42f), line.width, cap = StrokeCap.Round)
                    }
                    in 71..77, in 85..86 -> {
                        drawLine(tint, p(17f, 35f), p(17f, 43f), line.width)
                        drawLine(tint, p(13f, 39f), p(21f, 39f), line.width)
                        drawLine(tint, p(14f, 36f), p(20f, 42f), line.width)
                        drawLine(tint, p(20f, 36f), p(14f, 42f), line.width)
                    }
                    in 95..99 -> {
                        val bolt = Path().apply { moveTo(p(27f, 33f)); lineTo(p(20f, 42f)); lineTo(p(26f, 42f)); lineTo(p(23f, 48f)); lineTo(p(34f, 38f)); lineTo(p(28f, 38f)); close() }
                        drawPath(bolt, tint)
                    }
                    45, 48 -> listOf(37f, 43f).forEach { y -> drawLine(tint, p(9f, y), p(39f, y), line.width, cap = StrokeCap.Round) }
                }
            }
        }
    }
}

@Composable
private fun ErrorWeather(message: String, palette: com.atmos.weather.ui.theme.AtmosPalette, retry: () -> Unit) {
    Column(Modifier.fillMaxWidth().padding(top = 90.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Text(message, color = palette.foreground, fontSize = 17.sp)
        Spacer(Modifier.height(12.dp))
        TextButton(onClick = retry) { Text("Try again") }
    }
}
