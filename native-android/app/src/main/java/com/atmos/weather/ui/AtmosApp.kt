package com.atmos.weather.ui

import com.atmos.weather.R

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.Image
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.ui.graphics.ColorFilter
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
import androidx.compose.runtime.*
import androidx.compose.runtime.produceState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalUriHandler
import com.atmos.weather.data.CityPreferences
import com.atmos.weather.data.CurrentWeather
import com.atmos.weather.data.GeoCity
import com.atmos.weather.data.WeatherRepository
import com.atmos.weather.data.daylightDuration
import com.atmos.weather.data.uvCategory
import com.atmos.weather.data.weatherDescription
import com.atmos.weather.ui.theme.atmosColorScheme
import com.atmos.weather.ui.theme.paletteForWeather
import kotlinx.coroutines.launch
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import android.graphics.BitmapFactory
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import java.net.URL
import java.util.concurrent.ConcurrentHashMap

@Composable
fun AtmosApp(updateDownloaded: Boolean = false, onCompleteUpdate: () -> Unit = {}, apkUpdateMessage: String? = null, checkingApkUpdate: Boolean = false, onCheckApkUpdate: () -> Unit = {}, onDismissApkUpdate: () -> Unit = {}) {
    val repository = remember { WeatherRepository() }
    var weather by remember { mutableStateOf<CurrentWeather?>(null) }
    var city by remember { mutableStateOf(GeoCity("Dhaka", "Bangladesh", null, 23.8103, 90.4125)) }
    var cityReady by remember { mutableStateOf(false) }
    var savedCities by remember { mutableStateOf(listOf(city)) }
    val context = LocalContext.current
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var refreshKey by remember { mutableIntStateOf(0) }
    var showCitySearch by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val homeScrollState = rememberScrollState()
    val scrollProgress = (homeScrollState.value / 300f).coerceIn(0f, 1f)

    LaunchedEffect(Unit) {
        try {
            val restoredCity = CityPreferences.load(context) ?: city
            city = restoredCity
            savedCities = CityPreferences.loadSavedCities(context, restoredCity)
        } catch (_: Exception) {
            savedCities = listOf(city)
        } finally { cityReady = true }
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

    val darkTheme = true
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
                WeatherScene(
                    weatherCode = weather?.code ?: 3,
                    isDay = weather?.isDay ?: true,
                    modifier = Modifier.matchParentSize()
                )
            Column(
                Modifier.widthIn(max = 600.dp).fillMaxWidth().verticalScroll(homeScrollState)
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
                    IconButton(onClick = { showCitySearch = true }) {
                        Icon(Icons.Outlined.Search, "Search city", tint = palette.foreground)
                    }
                    IconButton(onClick = onCheckApkUpdate, enabled = !checkingApkUpdate) {
                        if (checkingApkUpdate) CircularProgressIndicator(Modifier.size(18.dp), strokeWidth = 2.dp)
                        else Icon(Icons.Outlined.SystemUpdateAlt, contentDescription = "Check APK updates", tint = palette.foreground)
                    }
                    IconButton(onClick = { refreshKey++ }, enabled = !loading) {
                        Icon(Icons.Outlined.Refresh, "Refresh weather", tint = palette.foreground)
                    }
                }
                if (savedCities.size > 1) {
                    Spacer(Modifier.height(4.dp))
                    LazyRow(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        contentPadding = PaddingValues(start = 2.dp, end = 4.dp)
                    ) {
                        items(savedCities, key = { "${it.latitude},${it.longitude}" }) { saved ->
                            val selected = saved.latitude == city.latitude && saved.longitude == city.longitude
                            Column(
                                Modifier.clip(RoundedCornerShape(18.dp))
                                    .clickable {
                                        city = saved
                                        scope.launch {
                                            try { CityPreferences.save(context, saved) }
                                            catch (_: Exception) { error = "City selected, but it could not be saved." }
                                        }
                                    }
                                    .padding(horizontal = 10.dp, vertical = 7.dp),
                                horizontalAlignment = Alignment.CenterHorizontally
                            ) {
                                Text(
                                    saved.name,
                                    color = if (selected) palette.foreground else palette.muted,
                                    fontSize = 12.sp,
                                    fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
                                    maxLines = 1
                                )
                                Spacer(Modifier.height(4.dp))
                                Box(
                                    Modifier.width(if (selected) 16.dp else 4.dp)
                                        .height(2.dp)
                                        .clip(RoundedCornerShape(2.dp))
                                        .background(if (selected) palette.foreground else palette.muted.copy(alpha = 0.35f))
                                )
                            }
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
                        state.second && state.first != null -> WeatherContent(state.first!!, palette, scrollProgress)
                        state.first != null -> WeatherContent(state.first!!, palette, scrollProgress)
                        else -> ErrorWeather(state.third ?: "Weather is unavailable.", palette) { refreshKey++ }
                    }
                }
                }
            }
                val barMorph by animateFloatAsState(
                    targetValue = if (weather != null) ((scrollProgress - 0.58f) / 0.42f).coerceIn(0f, 1f) else 0f,
                    animationSpec = androidx.compose.animation.core.spring(dampingRatio = 0.82f, stiffness = 260f),
                    label = "hero-temperature-to-floating-bar"
                )
                AnimatedVisibility(
                    visible = scrollProgress > 0.58f && weather != null,
                    enter = fadeIn(animationSpec = androidx.compose.animation.core.tween(180)) +
                        androidx.compose.animation.slideInVertically(
                            animationSpec = androidx.compose.animation.core.spring(dampingRatio = 0.82f, stiffness = 280f),
                            initialOffsetY = { -it / 2 }
                        ),
                    exit = fadeOut(animationSpec = androidx.compose.animation.core.tween(120)),
                    modifier = Modifier.align(Alignment.TopCenter).padding(top = 8.dp)
                ) {
                    Row(
                        Modifier.graphicsLayer {
                            alpha = barMorph
                            scaleX = 0.94f + 0.06f * barMorph
                            scaleY = 0.94f + 0.06f * barMorph
                        }.clip(RoundedCornerShape(28.dp))
                            .background(Color(0xE6101010))
                            .clickable { scope.launch { homeScrollState.animateScrollTo(0) } }
                            .padding(horizontal = 18.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        weather?.let { current ->
                            WeatherIcon(current.code, Color.White, Modifier.size(20.dp), current.isDay)
                            Text(
                                "${current.temperature}°",
                                color = Color.White,
                                fontSize = (104f - 87f * barMorph).sp,
                                fontWeight = FontWeight.SemiBold,
                                letterSpacing = (-1.2f * barMorph).sp,
                                maxLines = 1
                            )
                            Text(weatherDescription(current.code), color = Color(0xFFBDBDBD), fontSize = 12.sp)
                        }
                        Icon(Icons.Outlined.LocationOn, contentDescription = "Back to current weather", tint = Color(0xFFBDBDBD), modifier = Modifier.size(16.dp))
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
                    val previousCity = city
                    city = selected
                    showCitySearch = false
                    scope.launch {
                        try {
                            CityPreferences.save(context, previousCity)
                            CityPreferences.save(context, selected)
                            savedCities = CityPreferences.loadSavedCities(context, selected)
                        } catch (_: Exception) {
                            error = "City selected, but it could not be saved on this device."
                        }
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
private fun WeatherContent(weather: CurrentWeather, palette: com.atmos.weather.ui.theme.AtmosPalette, scrollProgress: Float) {
    val weekLow = weather.daily.minOfOrNull { it.low } ?: 0
    val weekHigh = weather.daily.maxOfOrNull { it.high } ?: 1
    val weekSpan = (weekHigh - weekLow).coerceAtLeast(1).toFloat()
    var selectedHourTime by remember { mutableStateOf<String?>(null) }
    var selectedDayIndex by remember { mutableIntStateOf(-1) }
    val heroProgress by animateFloatAsState(scrollProgress, label = "hero-collapse-progress")
    Column(Modifier.fillMaxWidth()) {
        // Expressive temperature hero: the temperature remains the primary visual anchor.
        val configuration = LocalConfiguration.current
        val heroHeight = (configuration.screenHeightDp.dp * 0.48f).coerceIn(390.dp, 520.dp)
        Box(
            Modifier.fillMaxWidth().heightIn(min = heroHeight - 72.dp * heroProgress)
                .animateContentSize().padding(horizontal = 4.dp, vertical = 22.dp)
        ) {
            Column(
                Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                AnimatedContent(targetState = weather.code, label = "hero-weather-icon") { code ->
                    WeatherIcon(code, palette.foreground, Modifier.size(76.dp - 14.dp * heroProgress), weather.isDay)
                }
                Spacer(Modifier.height(12.dp))
                AnimatedContent(targetState = weather.temperature, label = "hero-temperature") { temperature ->
                    Text(
                        "$temperature°",
                        fontSize = (104f - 18f * heroProgress).sp,
                        lineHeight = (108f - 18f * heroProgress).sp,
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
        Canvas(Modifier.fillMaxWidth().height(34.dp).padding(horizontal = 6.dp)) {
            val values = weather.hourly.take(12).map { it.temperature.toFloat() }
            if (values.size > 1) {
                val low = (values.minOrNull() ?: 0f) - 1f
                val span = ((values.maxOrNull() ?: 1f) - low).coerceAtLeast(1f)
                val points = values.mapIndexed { index, value ->
                    androidx.compose.ui.geometry.Offset(
                        x = size.width * index / (values.size - 1),
                        y = size.height - ((value - low) / span) * (size.height * 0.72f) - size.height * 0.14f
                    )
                }
                for (index in 0 until points.lastIndex) drawLine(Color(0xFF777777), points[index], points[index + 1], strokeWidth = 1.6.dp.toPx())
                points.forEach { drawCircle(Color(0xFFBDBDBD), radius = 2.dp.toPx(), center = it) }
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
                    ).clickable { selectedDayIndex = if (selectedDayIndex == index) -1 else index }
                        .padding(horizontal = 2.dp, vertical = 15.dp),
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
                if (selectedDayIndex == index) {
                    Column(Modifier.fillMaxWidth().padding(start = 62.dp, top = 0.dp, bottom = 12.dp).animateContentSize()) {
                        Text(weatherDescription(day.code), color = palette.foreground, fontSize = 13.sp)
                        Spacer(Modifier.height(5.dp))
                        Text("High ${day.high}°  ·  Low ${day.low}°  ·  ${day.rainChance}% chance of rain", color = palette.muted, fontSize = 12.sp)
                    }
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
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                MetricCard("PRESSURE", if (weather.pressureHpa > 0) "${weather.pressureHpa} hPa" else "—", Modifier.weight(1f), palette)
                MetricCard("CLOUD COVER", "${weather.cloudCover}%", Modifier.weight(1f), palette)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                MetricCard("VISIBILITY", if (weather.visibilityKm > 0) String.format("%.1f km", weather.visibilityKm) else "—", Modifier.weight(1f), palette)
                MetricCard("WIND GUSTS", "${weather.windGustKph} km/h", Modifier.weight(1f), palette)
            }
        }
        Spacer(Modifier.height(26.dp))
        val uriHandler = LocalUriHandler.current
        Text(
            "Weather icons by Icons8",
            color = palette.muted,
            fontSize = 10.sp,
            modifier = Modifier.clickable {
                uriHandler.openUri("https://icons8.com/icons/set/weather--style-pulsar-line")
            }.padding(vertical = 8.dp)
        )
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
            CircularProgressIndicator(
                modifier = Modifier.size(28.dp),
                color = palette.accent,
                strokeWidth = 2.5.dp,
                trackColor = palette.accent.copy(alpha = 0.14f)
            )
        }
    }
}


private object PulsarIconCache {
    private val cache = ConcurrentHashMap<String, ImageBitmap>()

    suspend fun load(name: String): ImageBitmap? {
        cache[name]?.let { return it }
        return withContext(Dispatchers.IO) {
            cache[name] ?: runCatching {
                URL("https://img.icons8.com/pulsar-line/100/$name.png")
                    .openStream().use { BitmapFactory.decodeStream(it)?.asImageBitmap() }
            }.getOrNull()?.also { cache[name] = it }
        }
    }
}

@Composable
private fun WeatherIcon(code: Int, tint: Color, modifier: Modifier = Modifier, isDay: Boolean = true) {
    val iconName = when {
        code == 0 -> if (isDay) "sun" else "partly-cloudy-night"
        code in 1..2 -> if (isDay) "partly-cloudy-day" else "partly-cloudy-night"
        code == 3 -> "cloud"
        code in 45..48 -> "fog-night"
        code in 51..67 || code in 80..82 -> "rain"
        code in 71..77 || code in 85..86 -> "snow"
        code in 95..99 -> "cloud-lightning"
        else -> "cloud"
    }
    val fallbackRes = when {
        code == 0 -> if (isDay) R.drawable.weather_sun else R.drawable.weather_moon
        code in 1..2 -> if (isDay) R.drawable.weather_partly_cloudy else R.drawable.weather_cloud_night
        code == 3 -> R.drawable.weather_cloud
        code in 45..48 -> R.drawable.weather_wind
        code in 51..67 || code in 80..82 -> R.drawable.weather_rain
        code in 71..77 || code in 85..86 -> R.drawable.weather_snow
        code in 95..99 -> R.drawable.weather_thunderstorm
        else -> R.drawable.weather_cloud
    }
    val imageBitmap by produceState<ImageBitmap?>(initialValue = null, iconName) {
        value = PulsarIconCache.load(iconName)
    }
    if (imageBitmap != null) {
        Image(
            bitmap = imageBitmap!!,
            contentDescription = null,
            modifier = modifier,
            colorFilter = ColorFilter.tint(tint)
        )
    } else {
        Image(
            painter = painterResource(fallbackRes),
            contentDescription = null,
            modifier = modifier,
            colorFilter = ColorFilter.tint(tint)
        )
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
