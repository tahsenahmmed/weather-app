@file:OptIn(ExperimentalSharedTransitionApi::class, ExperimentalMaterial3Api::class)

package com.atmos.weather.mono

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.ExperimentalSharedTransitionApi
import androidx.compose.animation.SharedTransitionLayout
import androidx.compose.animation.SharedTransitionScope
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.viewmodel.compose.viewModel
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sin

private fun condition(code: Int): String = when (code) {
    0 -> "Clear"
    1 -> "Mainly clear"
    2 -> "Partly cloudy"
    3 -> "Overcast"
    45, 48 -> "Fog"
    in 51..55 -> "Drizzle"
    in 56..57 -> "Freezing drizzle"
    in 61..65 -> "Rain"
    in 66..67 -> "Freezing rain"
    in 71..77 -> "Snow"
    in 80..82 -> "Rain showers"
    85, 86 -> "Snow showers"
    in 95..99 -> "Thunderstorm"
    else -> "Current conditions"
}

private fun dayName(date: String): String =
    runCatching { LocalDate.parse(date).dayOfWeek.name.lowercase().replaceFirstChar { it.uppercase() }.take(3) }
        .getOrDefault(date)

@Composable
fun AtmosMono(vm: MonoViewModel = viewModel()) = MonoTheme(weatherCode = vm.shownWeather?.code ?: 0) {
    var tab by rememberSaveable { mutableIntStateOf(0) }
    var expandedDay by rememberSaveable { mutableStateOf<Int?>(null) }
    var pickerOpen by rememberSaveable { mutableStateOf(false) }
    val todayListState = rememberLazyListState()

    BackHandler(enabled = expandedDay != null || tab != 0 || pickerOpen) {
        when {
            pickerOpen -> pickerOpen = false
            expandedDay != null -> expandedDay = null
            else -> tab = 0
        }
    }

    val activeWeatherCode = vm.shownWeather?.code ?: 0

    Scaffold(
        containerColor = androidx.compose.ui.graphics.Color.Transparent,
        bottomBar = {
            FloatingTabs(listOf("Today", "Sky", "Details", "Radar", "More"), tab) {
                tab = it
                expandedDay = null
            }
        }
    ) { insets ->
        PullToRefreshBox(
            isRefreshing = vm.loading,
            onRefresh = vm::refresh,
            modifier = Modifier.padding(insets).fillMaxSize().background(
                androidx.compose.ui.graphics.Brush.verticalGradient(
                    listOf(weatherPalette(activeWeatherCode).sky, MaterialTheme.colorScheme.background)
                )
            )
        ) {
            Box(Modifier.fillMaxSize()) {
                WeatherGlow(activeWeatherCode, Modifier.align(Alignment.TopEnd).offset(x = 112.dp, y = 28.dp))
                WeatherGlow(activeWeatherCode, Modifier.align(Alignment.BottomStart).offset(x = (-150).dp, y = (-100).dp).graphicsLayer { alpha = 0.62f })
                Column(Modifier.fillMaxSize()) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = Space.edge, vertical = Space.s),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(Modifier.weight(1f)) {
                        Text(
                            vm.city.name,
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1
                        )
                        Label(vm.error ?: if (vm.loading) "Updating weather" else vm.freshness ?: "Local forecast")
                    }
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(Space.xs)) {
                        OptionsButton(vm)
                        FilledTonalButton(
                            onClick = { pickerOpen = true },
                            modifier = Modifier.height(48.dp)
                        ) { Text("Search") }
                    }
                }

                val weather = vm.shownWeather
                when {
                    tab == 3 -> Radar(vm.city)
                    tab == 4 -> Column(
                        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(Space.edge),
                        verticalArrangement = Arrangement.spacedBy(Space.m)
                    ) { MoreSettings(vm) }
                    weather == null -> LoadingScreen(loading = vm.loading, retry = vm::refresh)
                    else -> SharedTransitionLayout {
                        val sharedScope = this
                        AnimatedContent(
                            targetState = tab to expandedDay,
                            transitionSpec = {
                                fadeIn(tween(220, delayMillis = 35, easing = FastOutSlowInEasing)) togetherWith
                                    fadeOut(tween(130))
                            },
                            label = "Atmos Mono page"
                        ) { (page, openDay) ->
                            val transitionScope = this
                            when {
                                page == 1 -> Sky(weather)
                                page == 2 -> Conditions(vm.city, vm.fahrenheit, weather)
                                openDay != null && openDay in weather.days.indices -> {
                                    val day = weather.days[openDay]
                                    Box(
                                        Modifier
                                            .fillMaxSize()
                                            .padding(Space.edge),
                                        contentAlignment = Alignment.TopCenter
                                    ) {
                                        MonoCard(
                                            modifier = sharedScope.daySharedModifier(openDay, transitionScope),
                                            onClick = { expandedDay = null }
                                        ) {
                                            Label("Tap to close")
                                            Text(
                                                dayName(day.date),
                                                fontSize = 52.sp,
                                                fontWeight = FontWeight.Light
                                            )
                                            Text(
                                                "${condition(day.code)} · ${day.min}° to ${day.max}°",
                                                fontSize = 20.sp,
                                                fontWeight = FontWeight.Medium
                                            )
                                            Spacer(Modifier.height(Space.xl))
                                            Text("Rain chance · ${day.rain}%")
                                            Spacer(Modifier.height(Space.s))
                                            Text("Sunrise · ${day.sunrise.takeLast(5)}")
                                            Text("Sunset · ${day.sunset.takeLast(5)}")
                                        }
                                    }
                                }
                                else -> sharedScope.Today(
                                    weather = weather,
                                    listState = todayListState,
                                    visibilityScope = transitionScope,
                                    onDayClick = { expandedDay = it }
                                )
                            }
                        }
                    }
                }
                }
            }
        }
    }

    if (pickerOpen) {
        SearchSheet(
            vm = vm,
            onClose = { pickerOpen = false }
        )
    }
}

@Composable
private fun SharedTransitionScope.daySharedModifier(
    index: Int,
    visibilityScope: androidx.compose.animation.AnimatedVisibilityScope
): Modifier = Modifier.sharedBounds(
    rememberSharedContentState("forecast-day-$index"),
    visibilityScope
)

@Composable
private fun SharedTransitionScope.Today(
    weather: Weather,
    listState: androidx.compose.foundation.lazy.LazyListState,
    visibilityScope: androidx.compose.animation.AnimatedVisibilityScope,
    onDayClick: (Int) -> Unit
) {
    LazyColumn(
        state = listState,
        contentPadding = PaddingValues(
            start = Space.edge,
            end = Space.edge,
            top = Space.s,
            bottom = Space.xl
        ),
        verticalArrangement = Arrangement.spacedBy(Space.m)
    ) {
        item(key = "hero") {
            val today = weather.days.firstOrNull()
            val heroInk = MaterialTheme.colorScheme.onSurface
            MonoCard(
                modifier = Modifier.fillMaxWidth().padding(top = Space.xs)
            ) {
                Box(
                    Modifier.fillMaxWidth().height(286.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Canvas(Modifier.matchParentSize()) {
                        val center = Offset(size.width / 2f, size.height * 0.43f)
                        drawCircle(heroInk.copy(alpha = 0.035f), size.minDimension * 0.43f, center)
                        drawCircle(heroInk.copy(alpha = 0.045f), size.minDimension * 0.31f, center)
                        drawCircle(heroInk.copy(alpha = 0.055f), size.minDimension * 0.19f, center)
                    }
                    WeatherParticles(weather.code, Modifier.matchParentSize())
                    Column(
                        Modifier.fillMaxWidth(),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.Center
                    ) {
                        WeatherIcon(weather.code, Modifier.size(104.dp))
                        Label("CURRENT CONDITIONS")
                        Spacer(Modifier.height(Space.s))
                        RollingNumber(weather.temp)
                        Text(
                            condition(weather.code),
                            fontSize = 21.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                        Spacer(Modifier.height(Space.xs))
                        Text(
                            "Feels like ${weather.feels}°",
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            fontSize = 14.sp
                        )
                        if (today != null) {
                            Spacer(Modifier.height(Space.l))
                            Row(
                                horizontalArrangement = Arrangement.spacedBy(Space.xl),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    "H  ${today.max}°",
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    fontSize = 13.sp,
                                    fontWeight = FontWeight.Medium
                                )
                                Box(
                                    Modifier.width(1.dp).height(14.dp)
                                        .background(MaterialTheme.colorScheme.onSurface.copy(alpha = 0.18f))
                                )
                                Text(
                                    "L  ${today.min}°",
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    fontSize = 13.sp,
                                    fontWeight = FontWeight.Medium
                                )
                            }
                        }
                    }
                }
            }
        }

        if (weather.hours.isNotEmpty()) {
            item(key = "hour-curve") { HourCurve(weather.hours, Modifier.appear(0)) }
        }
        rainAlert(weather.hours)?.let { alert ->
            item(key = "weather-alert") {
                MonoCard(modifier = Modifier.appear(1)) {
                    Label("Heads up")
                    Text(alert, fontWeight = FontWeight.Medium)
                }
            }
        }
        item(key = "air-quality") { AirCard(weather, Modifier.appear(2)) }
        item(key = "week-heading") {
            Label("This week")
        }

        val low = weather.days.minOfOrNull { it.min } ?: 0
        val high = weather.days.maxOfOrNull { it.max } ?: (low + 1)
        val span = (high - low).coerceAtLeast(1)

        itemsIndexed(
            items = weather.days,
            key = { index, day -> "forecast-${day.date}-$index" }
        ) { index, day ->
            MonoCard(
                modifier = Modifier
                    .appear(index + 2)
                    .sharedBounds(
                        rememberSharedContentState("forecast-day-$index"),
                        visibilityScope
                    ),
                onClick = { onDayClick(index) }
            ) {
                Row(
                    Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    WeatherIcon(day.code, Modifier.size(36.dp))
                    Text(
                        if (index == 0) "Today" else dayName(day.date),
                        modifier = Modifier.weight(1f),
                        fontWeight = FontWeight.SemiBold
                    )
                    Text(
                        condition(day.code),
                        modifier = Modifier.padding(end = Space.m),
                        fontSize = 11.sp,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Text(
                        "${day.max}°",
                        fontWeight = FontWeight.SemiBold,
                        fontSize = 16.sp
                    )
                }
                Row(
                    Modifier.fillMaxWidth().padding(top = Space.m),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(Space.m)
                ) {
                    Text(
                        "${day.min}°",
                        modifier = Modifier.width(30.dp),
                        fontSize = 13.sp,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    val ink = MaterialTheme.colorScheme.onSurface
                    Canvas(Modifier.weight(1f).height(7.dp)) {
                        val y = size.height / 2f
                        drawLine(
                            color = ink.copy(alpha = 0.13f),
                            start = Offset(0f, y),
                            end = Offset(size.width, y),
                            strokeWidth = size.height,
                            cap = StrokeCap.Round
                        )
                        val start = size.width * (day.min - low).toFloat() / span
                        val end = size.width * (day.max - low).toFloat() / span
                        drawLine(
                            color = ink.copy(alpha = 0.92f),
                            start = Offset(start, y),
                            end = Offset(end.coerceAtLeast(start + 3f), y),
                            strokeWidth = size.height,
                            cap = StrokeCap.Round
                        )
                    }
                    Text(
                        "${day.rain}% rain",
                        modifier = Modifier.widthIn(min = 56.dp),
                        fontSize = 11.sp,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }

        item(key = "attribution") {
            Text(
                "Weather data by Open-Meteo",
                modifier = Modifier.padding(vertical = Space.s),
                fontSize = 11.sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
    }
}

@Composable
private fun HourCurve(hours: List<Hour>, modifier: Modifier = Modifier) {
    if (hours.isEmpty()) return
    var selectedIndex by remember(hours) { mutableIntStateOf(0) }
    val haptic = LocalHapticFeedback.current
    val safeIndex = selectedIndex.coerceIn(hours.indices)
    val selected = hours[safeIndex]
    val ink = MaterialTheme.colorScheme.onSurface
    val surface = MaterialTheme.colorScheme.surfaceContainer

    MonoCard(modifier = modifier) {
        Row(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Label("Hourly forecast")
            Label("24 HOURS")
        }
        Text(
            if (safeIndex == 0) "Now" else selected.time.takeLast(5),
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            fontSize = 12.sp,
            fontWeight = FontWeight.Medium
        )
        WeatherIcon(selected.code, Modifier.size(68.dp))
        Text(
            "${selected.temp}°",
            fontSize = 34.sp,
            fontWeight = FontWeight.Light
        )
        Text(
            "${condition(selected.code)} · ${selected.rain}% chance of rain",
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            fontSize = 13.sp
        )

        Row(
            Modifier
                .fillMaxWidth()
                .padding(top = Space.l, bottom = Space.xs)
                .horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(Space.xs)
        ) {
            hours.forEachIndexed { index, hour ->
                val chosen = index == safeIndex
                Column(
                    Modifier
                        .width(62.dp)
                        .clip(RoundedCornerShape(18.dp))
                        .background(
                            if (chosen) MaterialTheme.colorScheme.onSurface.copy(alpha = 0.12f)
                            else MaterialTheme.colorScheme.surfaceContainerHigh.copy(alpha = 0.55f)
                        )
                        .clickable {
                            if (index != selectedIndex) {
                                selectedIndex = index
                                haptic.performHapticFeedback(HapticFeedbackType.SegmentTick)
                            }
                        }
                        .padding(vertical = Space.m, horizontal = Space.xs),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(Space.xs)
                ) {
                    Text(
                        if (index == 0) "Now" else hour.time.takeLast(5),
                        fontSize = 10.sp,
                        color = if (chosen) MaterialTheme.colorScheme.onSurface
                            else MaterialTheme.colorScheme.onSurfaceVariant,
                        fontWeight = if (chosen) FontWeight.Bold else FontWeight.Medium
                    )
                    WeatherIcon(hour.code, Modifier.size(28.dp))
                    Text(
                        "${hour.temp}°",
                        fontSize = 17.sp,
                        fontWeight = if (chosen) FontWeight.Bold else FontWeight.Medium
                    )
                    Text(
                        "${hour.rain}%",
                        fontSize = 10.sp,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }

        Canvas(
            Modifier
                .fillMaxWidth()
                .height(118.dp)
                .padding(top = Space.l)
                .semantics { contentDescription = "Scrub the temperature curve to explore the hourly forecast" }
                .pointerInput(hours) {
                    fun selectAt(x: Float) {
                        val next = if (hours.size <= 1) 0 else
                            (x / size.width * (hours.lastIndex)).roundToInt().coerceIn(hours.indices)
                        if (next != selectedIndex) {
                            selectedIndex = next
                            haptic.performHapticFeedback(HapticFeedbackType.SegmentTick)
                        }
                    }
                    detectHorizontalDragGestures(
                        onHorizontalDrag = { change, _ -> selectAt(change.position.x) }
                    )
                }
                .pointerInput(hours) {
                    detectTapGestures { position ->
                        val next = if (hours.size <= 1) 0 else
                            (position.x / size.width * hours.lastIndex).roundToInt().coerceIn(hours.indices)
                        if (next != selectedIndex) {
                            selectedIndex = next
                            haptic.performHapticFeedback(HapticFeedbackType.SegmentTick)
                        }
                    }
                }
        ) {
            val minimum = hours.minOf { it.temp }
            val range = (hours.maxOf { it.temp } - minimum).coerceAtLeast(1)
            val horizontalPadding = 8.dp.toPx()
            val verticalPadding = 10.dp.toPx()
            fun point(index: Int): Offset {
                val x = horizontalPadding +
                    (size.width - horizontalPadding * 2) * index / hours.lastIndex.coerceAtLeast(1)
                val y = verticalPadding +
                    (size.height - verticalPadding * 2) *
                    (1f - (hours[index].temp - minimum).toFloat() / range)
                return Offset(x, y)
            }
            val path = Path().apply {
                moveTo(point(0).x, point(0).y)
                for (index in 1..hours.lastIndex) {
                    val previous = point(index - 1)
                    val current = point(index)
                    val middle = (previous.x + current.x) / 2f
                    cubicTo(middle, previous.y, middle, current.y, current.x, current.y)
                }
            }
            drawPath(path, ink, style = Stroke(width = 3.dp.toPx(), cap = StrokeCap.Round))
            val marker = point(safeIndex)
            drawLine(
                ink.copy(alpha = 0.24f),
                Offset(marker.x, 0f),
                Offset(marker.x, size.height),
                strokeWidth = 1.dp.toPx()
            )
            drawCircle(ink, 8.dp.toPx(), marker)
            drawCircle(surface, 4.dp.toPx(), marker)
        }
        Row(
            Modifier.fillMaxWidth().padding(top = Space.xs),
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(hours.first().time.takeLast(5), fontSize = 10.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Text(hours.getOrNull(hours.size / 2)?.time?.takeLast(5).orEmpty(), fontSize = 10.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Text(hours.last().time.takeLast(5), fontSize = 10.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

@Composable
private fun AirCard(weather: Weather, modifier: Modifier = Modifier) {
    MonoCard(modifier = modifier) {
        Label("Air quality")
        val aqi = weather.aqi
        if (aqi == null) {
            Text("Air quality unavailable", fontSize = 18.sp)
            Text(
                "The weather forecast is still available.",
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                fontSize = 12.sp
            )
        } else {
            val level = listOf(50, 100, 150, 200, 300).count { aqi > it }
            val category = listOf(
                "Good", "Moderate", "Unhealthy for sensitive groups",
                "Unhealthy", "Very unhealthy", "Hazardous"
            )[level]
            Text("$aqi", fontSize = 48.sp, fontWeight = FontWeight.Light)
            Text("$category · US AQI", fontWeight = FontWeight.Medium)
            Row(
                Modifier.fillMaxWidth().padding(vertical = Space.m),
                horizontalArrangement = Arrangement.spacedBy(Space.xs)
            ) {
                repeat(6) { segment ->
                    val alpha by androidx.compose.animation.core.animateFloatAsState(
                        targetValue = if (segment <= level) 1f else 0.13f,
                        animationSpec = tween(420, delayMillis = segment * 45),
                        label = "AQI segment"
                    )
                    Box(
                        Modifier
                            .weight(1f)
                            .height(9.dp)
                            .clip(CircleShape)
                            .background(MaterialTheme.colorScheme.onSurface.copy(alpha = alpha))
                    )
                }
            }
            Text(
                "PM2.5  ${weather.pm25?.let { "%.1f".format(it) } ?: "—"}     PM10  ${weather.pm10?.let { "%.1f".format(it) } ?: "—"} µg/m³",
                fontSize = 12.sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
    }
}

@Composable
private fun Sky(weather: Weather) {
    val today = weather.days.firstOrNull()
    if (today == null) {
        LoadingState(loading = false, error = "Sun data is unavailable.")
        return
    }
    Column(
        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(Space.edge),
        verticalArrangement = Arrangement.spacedBy(Space.m)
    ) {
        SunCard(today, weather.hours.firstOrNull()?.time)
        MoonCard()
    }
}

@Composable
private fun SunCard(day: Day, currentTime: String?) {
    val progressTarget = remember(day, currentTime) {
        runCatching {
            val sunrise = LocalDateTime.parse(day.sunrise)
            val sunset = LocalDateTime.parse(day.sunset)
            val now = currentTime?.let(LocalDateTime::parse) ?: sunrise
            val duration = Duration.between(sunrise, sunset).toMinutes().toFloat().coerceAtLeast(1f)
            (Duration.between(sunrise, now).toMinutes().toFloat() / duration).coerceIn(0f, 1f)
        }.getOrDefault(0f)
    }
    val sun = remember { Animatable(0f) }
    LaunchedEffect(progressTarget) {
        sun.animateTo(progressTarget, tween(900, easing = FastOutSlowInEasing))
    }

    val sunTrackColor = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.16f)
    val sunActiveColor = MaterialTheme.colorScheme.onSurface

    MonoCard(modifier = Modifier.appear(0)) {
        Label("Sun path")
        Canvas(Modifier.fillMaxWidth().height(174.dp).padding(top = Space.l)) {
            val radius = (size.width / 2f).coerceAtMost(size.height - 18.dp.toPx()).coerceAtLeast(1f)
            val center = Offset(size.width / 2f, size.height - 10.dp.toPx())
            val arcSize = Size(radius * 2f, radius * 2f)
            val topLeft = Offset(center.x - radius, center.y - radius)
            drawArc(
                color = sunTrackColor,
                startAngle = 180f,
                sweepAngle = 180f,
                useCenter = false,
                topLeft = topLeft,
                size = arcSize,
                style = Stroke(3.dp.toPx(), cap = StrokeCap.Round)
            )
            drawArc(
                color = sunActiveColor,
                startAngle = 180f,
                sweepAngle = 180f * sun.value,
                useCenter = false,
                topLeft = topLeft,
                size = arcSize,
                style = Stroke(3.dp.toPx(), cap = StrokeCap.Round)
            )
            val angle = PI.toFloat() * sun.value
            drawCircle(
                sunActiveColor,
                10.dp.toPx(),
                Offset(center.x - radius * cos(angle), center.y - radius * sin(angle))
            )
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text("Sunrise · ${day.sunrise.takeLast(5)}", fontSize = 12.sp)
            Text("Sunset · ${day.sunset.takeLast(5)}", fontSize = 12.sp)
        }
    }
}

@Composable
private fun MoonCard() {
    val phase = remember {
        val elapsedDays = Duration.between(
            Instant.parse("2000-01-06T18:14:00Z"),
            Instant.now()
        ).toMillis() / 86_400_000.0
        (elapsedDays / 29.530588853).let { it - floor(it) }
    }
    val names = listOf(
        "New moon", "Waxing crescent", "First quarter", "Waxing gibbous",
        "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"
    )
    val index = (floor(phase * 8.0 + 0.5).toInt() % 8)
    val illumination = ((1.0 - cos(2.0 * PI * phase)) * 50.0).roundToInt()
    MonoCard(modifier = Modifier.appear(1)) {
        Label("Moon · calculated estimate")
        Text(names[index], fontSize = 27.sp, fontWeight = FontWeight.Light)
        Text(
            "$illumination% illuminated",
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
        Text(
            "Approximate phase based on the synodic month; not an astronomical ephemeris.",
            fontSize = 11.sp,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}

@Composable
private fun Details(weather: Weather) {
    val metrics = listOf(
        "Feels like" to "${weather.feels}°",
        "Humidity" to "${weather.humidity}%",
        "Wind speed" to "${weather.wind} km/h",
        "Pressure" to "${weather.pressure} hPa"
    )
    LazyColumn(
        contentPadding = PaddingValues(Space.edge),
        verticalArrangement = Arrangement.spacedBy(Space.m)
    ) {
        item { Label("Current conditions") }
        itemsIndexed(metrics.chunked(2)) { index, pair ->
            Row(
                Modifier.appear(index),
                horizontalArrangement = Arrangement.spacedBy(Space.m)
            ) {
                pair.forEach { (name, value) ->
                    MonoCard(
                        modifier = Modifier.weight(1f).heightIn(min = 142.dp)
                    ) {
                        Label(name)
                        Spacer(Modifier.height(Space.l))
                        Text(value, fontSize = 27.sp, fontWeight = FontWeight.Light)
                    }
                }
                if (pair.size == 1) Spacer(Modifier.weight(1f))
            }
        }
    }
}

@Composable
private fun LoadingState(loading: Boolean, error: String?) {
    Column(
        Modifier.fillMaxWidth().padding(Space.edge),
        verticalArrangement = Arrangement.spacedBy(Space.m)
    ) {
        if (loading) {
            LinearProgressIndicator(
                modifier = Modifier.fillMaxWidth(),
                color = MaterialTheme.colorScheme.onSurface,
                trackColor = MaterialTheme.colorScheme.surfaceContainerHighest
            )
            MonoCard(Modifier.height(155.dp)) {}
            MonoCard(Modifier.height(116.dp)) {}
        } else {
            Text(error ?: "No weather yet. Check your connection, then pull to retry.")
        }
    }
}

@Composable
private fun SearchSheet(vm: MonoViewModel, onClose: () -> Unit) {
    var query by rememberSaveable { mutableStateOf("") }
    ModalBottomSheet(
        onDismissRequest = {
            vm.clearSearch()
            onClose()
        },
        containerColor = MaterialTheme.colorScheme.surfaceContainer
    ) {
        Column(
            Modifier
                .fillMaxWidth()
                .padding(horizontal = Space.edge)
                .imePadding()
        ) {
            Label("Find a city")
            OutlinedTextField(
                value = query,
                onValueChange = {
                    query = it
                    vm.search(it)
                },
                modifier = Modifier.fillMaxWidth().padding(top = Space.s),
                singleLine = true,
                shape = CircleShape,
                label = { Text("City or place") }
            )
            Spacer(Modifier.height(Space.m))
            when {
                vm.searching -> LinearProgressIndicator(Modifier.fillMaxWidth())
                vm.searchError != null -> Text(
                    vm.searchError.orEmpty(),
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                query.trim().length < 2 -> Text(
                    "Enter at least two characters.",
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            LazyColumn(
                Modifier.heightIn(min = 80.dp, max = 390.dp),
                contentPadding = PaddingValues(bottom = Space.xl)
            ) {
                items(vm.searchResults, key = { "${it.name}-${it.lat}-${it.lon}" }) { city ->
                    Column(
                        Modifier
                            .fillMaxWidth()
                            .clickable {
                                vm.select(city)
                                vm.clearSearch()
                                onClose()
                            }
                            .padding(vertical = Space.l)
                    ) {
                        Text(city.name, fontWeight = FontWeight.Medium)
                        Text(
                            "%.3f, %.3f".format(city.lat, city.lon),
                            fontSize = 11.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
                }
            }
        }
    }
}
