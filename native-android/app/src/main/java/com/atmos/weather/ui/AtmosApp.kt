package com.atmos.weather.ui

import android.Manifest
import android.view.HapticFeedbackConstants
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Air
import androidx.compose.material.icons.rounded.Cloud
import androidx.compose.material.icons.rounded.LocationOn
import androidx.compose.material.icons.rounded.NightsStay
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.BookmarkAdd
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.WaterDrop
import androidx.compose.material.icons.rounded.WbSunny
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.TextButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.navigation3.runtime.NavKey
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.runtime.rememberNavBackStack
import androidx.navigation3.runtime.rememberSaveableStateHolderNavEntryDecorator
import androidx.lifecycle.viewmodel.navigation3.rememberViewModelStoreNavEntryDecorator
import androidx.navigation3.ui.NavDisplay
import kotlinx.serialization.Serializable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.atmos.weather.data.WeatherResponse
import com.atmos.weather.data.AtmosThemeMode
import com.atmos.weather.data.WeatherUnitPreferences
import com.atmos.weather.data.TemperatureUnit
import com.atmos.weather.data.WindUnit
import com.atmos.weather.data.PressureUnit
import com.atmos.weather.data.VisibilityUnit
import com.atmos.weather.data.formatTemperature
import com.atmos.weather.data.formatWindSpeed
import com.atmos.weather.data.formatPressure
import com.atmos.weather.data.formatVisibility
import com.atmos.weather.data.airQualityLevel
import com.atmos.weather.data.weatherDescription
import kotlin.math.roundToInt

@Serializable
private data object WeatherRoute : NavKey

@Serializable
private data object RadarRoute : NavKey

@Serializable
private data object SunMoonRoute : NavKey

@Composable
fun AtmosApp(
    themeMode: AtmosThemeMode,
    onThemeModeChange: (AtmosThemeMode) -> Unit,
    reducedMotion: Boolean,
    onReducedMotionChange: (Boolean) -> Unit,
    hapticStrength: com.atmos.weather.data.HapticStrength,
    onHapticStrengthChange: (com.atmos.weather.data.HapticStrength) -> Unit
) {
    val hapticView = LocalView.current
    val backStack = rememberNavBackStack(WeatherRoute)
    val currentRoute = backStack.lastOrNull()
    val colors = MaterialTheme.colorScheme
    val weatherViewModel: WeatherViewModel = viewModel()
    val weatherState by weatherViewModel.uiState.collectAsStateWithLifecycle()

    Scaffold(
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        containerColor = colors.background,
        bottomBar = {
            Surface(
                modifier = Modifier.padding(horizontal = 18.dp, vertical = 9.dp),
                shape = RoundedCornerShape(30.dp),
                color = colors.surface.copy(alpha = 0.88f),
                contentColor = colors.onSurface,
                border = androidx.compose.foundation.BorderStroke(1.dp, colors.outlineVariant.copy(alpha = 0.42f)),
                tonalElevation = 0.dp,
                shadowElevation = 12.dp
            ) {
                NavigationBar(
                    containerColor = Color.Transparent,
                    tonalElevation = 0.dp
                ) {
                    val tabs = listOf(
                        Triple(WeatherRoute, "Weather", Icons.Rounded.Cloud),
                        Triple(RadarRoute, "Radar", Icons.Rounded.WaterDrop),
                        Triple(SunMoonRoute, "Sun & Moon", Icons.Rounded.WbSunny)
                    )
                    tabs.forEach { (route, label, icon) ->
                        NavigationBarItem(
                            selected = currentRoute == route,
                            onClick = {
                                if (currentRoute != route && backStack.isNotEmpty()) {
                                    hapticView.performAtmosHaptic(hapticStrength)
                                    backStack[backStack.lastIndex] = route
                                }
                            },
                            icon = { Icon(icon, contentDescription = null) },
                            label = { Text(label) },
                            alwaysShowLabel = false,
                            colors = NavigationBarItemDefaults.colors(
                                indicatorColor = colors.secondaryContainer,
                                selectedIconColor = colors.onSecondaryContainer,
                                selectedTextColor = colors.onSurface,
                                unselectedIconColor = colors.onSurfaceVariant,
                                unselectedTextColor = colors.onSurfaceVariant
                            )
                        )
                    }
                }
            }
        }
    ) { padding ->
        NavDisplay(
            backStack = backStack,
            onBack = { if (backStack.lastIndex > 0) backStack.removeAt(backStack.lastIndex) },
            entryDecorators = listOf(
                rememberSaveableStateHolderNavEntryDecorator(),
                rememberViewModelStoreNavEntryDecorator()
            ),
            entryProvider = entryProvider<NavKey> {
                entry<WeatherRoute> {
                    WeatherHome(
                        modifier = Modifier.padding(padding),
                        state = weatherState,
                        onRefresh = weatherViewModel::refresh,
                        onSearchCities = weatherViewModel::searchCities,
                        onSelectLocation = weatherViewModel::selectLocation,
                        onSaveLocation = weatherViewModel::saveSelectedLocation,
                        onRemoveLocation = weatherViewModel::removeSavedLocation,
                        onUseCurrentLocation = weatherViewModel::useCurrentLocation,
                        onUpdateUnits = weatherViewModel::updateUnits,
                        themeMode = themeMode,
                        onThemeModeChange = onThemeModeChange,
                        reducedMotion = reducedMotion,
                        onReducedMotionChange = onReducedMotionChange,
                        hapticStrength = hapticStrength,
                        onHapticStrengthChange = onHapticStrengthChange
                    )
                }
                entry<RadarRoute> {
                    RadarScreen(
                        location = weatherState.selectedLocation,
                        modifier = Modifier.padding(padding)
                    )
                }
                entry<SunMoonRoute> {
                    AstronomyScreen(state = weatherState, modifier = Modifier.padding(padding))
                }
            }
        )
    }
}

@Composable
private fun WeatherHome(
    modifier: Modifier = Modifier,
    state: WeatherUiState,
    onRefresh: () -> Unit,
    onSearchCities: (String) -> Unit,
    onSelectLocation: (com.atmos.weather.data.CityResult) -> Unit,
    onSaveLocation: () -> Unit,
    onRemoveLocation: (com.atmos.weather.data.CityResult) -> Unit,
    onUseCurrentLocation: () -> Unit,
    onUpdateUnits: (WeatherUnitPreferences) -> Unit,
    themeMode: AtmosThemeMode,
    onThemeModeChange: (AtmosThemeMode) -> Unit,
    reducedMotion: Boolean,
    onReducedMotionChange: (Boolean) -> Unit,
    hapticStrength: com.atmos.weather.data.HapticStrength,
    onHapticStrengthChange: (com.atmos.weather.data.HapticStrength) -> Unit
) {
    val hapticView = LocalView.current
    val colors = MaterialTheme.colorScheme
    var locationPickerOpen by remember { mutableStateOf(false) }
    var cityQuery by remember { mutableStateOf("") }
    var unitsDialogOpen by remember { mutableStateOf(false) }
    val locationPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { permissions ->
        if (permissions[Manifest.permission.ACCESS_FINE_LOCATION] == true ||
            permissions[Manifest.permission.ACCESS_COARSE_LOCATION] == true
        ) onUseCurrentLocation()
    }
    val weather = state.weather
    val current = weather?.current
    val pulse = if (!com.atmos.weather.data.shouldAnimateWeatherEffects(reducedMotion)) {
        1f
    } else {
        val transition = rememberInfiniteTransition(label = "weather-atmosphere")
        val animatedPulse by transition.animateFloat(
            initialValue = 0.96f,
            targetValue = 1.035f,
            animationSpec = infiniteRepeatable(
                animation = tween(4600, easing = FastOutSlowInEasing),
                repeatMode = RepeatMode.Reverse
            ),
            label = "hero-pulse"
        )
        animatedPulse
    }

    Box(
        modifier = modifier.fillMaxSize().background(colors.background)
    ) {
        WeatherBackdrop(weatherCode = current?.weatherCode ?: 3, isDay = current?.isDay ?: 1)
        PullToRefreshBox(
            isRefreshing = state.isLoading,
            onRefresh = onRefresh,
            modifier = Modifier.fillMaxSize()
        ) {
        Column(
            modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState())
                .padding(horizontal = 22.dp).padding(top = 22.dp, bottom = 24.dp),
            horizontalAlignment = Alignment.Start
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text("YOUR WEATHER", fontSize = 10.sp, letterSpacing = 2.sp, color = colors.onSurfaceVariant, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(5.dp))
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.clickable {
                            hapticView.performAtmosHaptic(hapticStrength)
                            locationPickerOpen = true
                        }
                    ) {
                        Icon(Icons.Rounded.LocationOn, null, tint = colors.primary, modifier = Modifier.size(17.dp))
                        Spacer(Modifier.width(4.dp))
                        Text(state.selectedLocation.displayName, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold, maxLines = 1)
                        Spacer(Modifier.width(4.dp))
                        Icon(Icons.Rounded.Search, contentDescription = "Choose city", tint = colors.onSurfaceVariant, modifier = Modifier.size(17.dp))
                    }
                }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    IconButton(onClick = {
                        hapticView.performAtmosHaptic(hapticStrength)
                        unitsDialogOpen = true
                    }) {
                        Icon(Icons.Rounded.Settings, contentDescription = "App settings", tint = colors.onSurfaceVariant)
                    }
                    IconButton(onClick = {
                        hapticView.performAtmosHaptic(hapticStrength, strong = true)
                        onSaveLocation()
                    }) {
                        Icon(Icons.Rounded.BookmarkAdd, contentDescription = "Save location", tint = colors.primary)
                    }
                    Surface(shape = CircleShape, color = colors.surface, modifier = Modifier.size(44.dp)) {
                        IconButton(onClick = {
                            hapticView.performAtmosHaptic(hapticStrength, strong = true)
                            onRefresh()
                        }, enabled = !state.isLoading) {
                            Icon(Icons.Rounded.Refresh, contentDescription = "Refresh weather", tint = colors.onSurfaceVariant)
                        }
                    }
                }
            }

            Spacer(Modifier.height(24.dp))
            Box(
                modifier = Modifier.fillMaxWidth().height(350.dp)
                    .clip(RoundedCornerShape(topStart = 40.dp, topEnd = 40.dp, bottomEnd = 40.dp, bottomStart = 20.dp))
                    .background(
                        Brush.linearGradient(
                            listOf(colors.surfaceVariant, colors.surfaceVariant.copy(alpha = 0.88f), colors.primaryContainer.copy(alpha = 0.52f))
                        )
                    )
                    .padding(22.dp)
            ) {
                HeroAtmosphere(weatherCode = current?.weatherCode ?: 3, isDay = current?.isDay ?: 1)
                Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.SpaceBetween) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                        Column {
                            Text("RIGHT NOW", style = MaterialTheme.typography.labelMedium, letterSpacing = 1.8.sp, color = colors.onSurfaceVariant, fontWeight = FontWeight.Bold)
                            Spacer(Modifier.height(3.dp))
                            Text(current?.let { weatherDescription(it.weatherCode) } ?: "Current conditions", style = MaterialTheme.typography.titleMedium, color = colors.onSurface, fontWeight = FontWeight.Medium)
                        }
                        Surface(shape = CircleShape, color = colors.surface.copy(alpha = 0.72f)) {
                            Row(Modifier.padding(horizontal = 11.dp, vertical = 7.dp), verticalAlignment = Alignment.CenterVertically) {
                                Box(Modifier.size(6.dp).background(colors.primary, CircleShape))
                                Spacer(Modifier.width(6.dp))
                                Text(if (state.isLoading) "UPDATING" else "LIVE", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant, fontWeight = FontWeight.Bold, letterSpacing = 0.8.sp)
                            }
                        }
                    }
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            AnimatedContent(targetState = current?.temperature?.roundToInt(), label = "temperature") { temperature ->
                                Text(
                                    temperature?.let { formatTemperature(it.toDouble(), state.units.temperature) } ?: "--°",
                                    fontSize = 78.sp, lineHeight = 82.sp, fontWeight = FontWeight.Light, letterSpacing = (-5).sp, color = colors.onSurface
                                )
                            }
                            Spacer(Modifier.height(5.dp))
                            Text(current?.let { "Feels like ${formatTemperature(it.feelsLike, state.units.temperature)}" } ?: "Feels like —", style = MaterialTheme.typography.bodyMedium, color = colors.onSurfaceVariant)
                        }
                        Box(Modifier.size(142.dp), contentAlignment = Alignment.Center) {
                            Box(Modifier.size(136.dp).scale(pulse).border(1.dp, colors.primary.copy(alpha = 0.18f), CircleShape))
                            Box(
                                Modifier.size(108.dp).background(colors.surface.copy(alpha = 0.42f), CircleShape).border(1.dp, colors.onSurface.copy(alpha = 0.06f), CircleShape),
                                contentAlignment = Alignment.Center
                            ) {
                                AnimatedContent(targetState = current?.weatherCode ?: 3, label = "weather-condition") { weatherCode ->
                                    Icon(weatherIcon(weatherCode), contentDescription = current?.let { weatherDescription(it.weatherCode) }, tint = colors.primary, modifier = Modifier.size(62.dp))
                                }
                            }
                        }
                    }
                    Column {
                        Box(Modifier.fillMaxWidth().height(1.dp).background(colors.onSurface.copy(alpha = 0.10f)))
                        Spacer(Modifier.height(12.dp))
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                            Text(
                                when {
                                    state.isLoading && current == null -> "Connecting to Open-Meteo"
                                    state.error != null -> "Showing last available conditions"
                                    current != null -> "Weather conditions updated"
                                    else -> "Pull to refresh"
                                },
                                style = MaterialTheme.typography.bodySmall, color = colors.onSurfaceVariant
                            )
                            if (state.isLoading && current == null) CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp, color = colors.primary)
                        }
                    }
                }
            }

            if (state.error != null && current == null) {
                Spacer(Modifier.height(12.dp))
                Surface(color = colors.errorContainer, shape = RoundedCornerShape(16.dp)) {
                    Text(
                        "Weather couldn't load. Check your connection and try again.",
                        modifier = Modifier.padding(14.dp),
                        color = colors.onErrorContainer,
                        style = MaterialTheme.typography.bodySmall
                    )
                }
            }

            Spacer(Modifier.height(22.dp))
            SectionLabel("WEATHER AT A GLANCE")
            Spacer(Modifier.height(12.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                MetricCard("FEELS LIKE", current?.let { formatTemperature(it.feelsLike, state.units.temperature) } ?: "--", Icons.Rounded.Air, Modifier.weight(1f))
                MetricCard("HUMIDITY", current?.let { "${it.humidity}%" } ?: "--%", Icons.Rounded.WaterDrop, Modifier.weight(1f))
                MetricCard("WIND", current?.let { formatWindSpeed(it.windSpeed, state.units.wind) } ?: "--", Icons.Rounded.Air, Modifier.weight(1f))
            }
            Spacer(Modifier.height(10.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                MetricCard("DEW POINT", current?.dewPoint?.let { formatTemperature(it, state.units.temperature) } ?: "—", Icons.Rounded.WaterDrop, Modifier.weight(1f))
                MetricCard("PRESSURE", current?.pressure?.let { formatPressure(it, state.units.pressure) } ?: "—", Icons.Rounded.Air, Modifier.weight(1f))
                MetricCard("CLOUD COVER", current?.cloudCover?.let { "$it%" } ?: "—", Icons.Rounded.Cloud, Modifier.weight(1f))
            }
            Spacer(Modifier.height(10.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                MetricCard("VISIBILITY", current?.visibility?.let { formatVisibility(it, state.units.visibility) } ?: "—", Icons.Rounded.Cloud, Modifier.weight(1f))
                MetricCard("WIND GUST", current?.windGusts?.let { formatWindSpeed(it, state.units.wind) } ?: "—", Icons.Rounded.Air, Modifier.weight(1f))
                MetricCard("WIND DIRECTION", current?.windDirection?.let { "${windDirectionLabel(it)} $it°" } ?: "—", Icons.Rounded.Air, Modifier.weight(1f))
            }

            weather?.let { forecast ->
                Spacer(Modifier.height(22.dp))
                ForecastInsights(forecast)
            }

            weather?.let { forecast ->
                Spacer(Modifier.height(22.dp))
                SectionLabel("SUNRISE & SUNSET")
                Spacer(Modifier.height(12.dp))
                SunCycleCard(
                    sunrise = forecast.daily.sunrise.firstOrNull(),
                    sunset = forecast.daily.sunset.firstOrNull()
                )
            }

            Spacer(Modifier.height(22.dp))
            SectionLabel("AIR QUALITY")
            Spacer(Modifier.height(12.dp))
            AirQualityCard(
                state = state,
                modifier = Modifier.fillMaxWidth()
            )

            weather?.let {
                Spacer(Modifier.height(24.dp))
                SectionLabel("7-DAY FORECAST")
                Spacer(Modifier.height(12.dp))
                DailyForecast(it, state.units, hapticStrength)
                Spacer(Modifier.height(24.dp))
                SectionLabel("NEXT HOURS")
                Spacer(Modifier.height(12.dp))
                HourlyForecast(it, state.units, hapticStrength)
            }
        }
        }
        if (unitsDialogOpen) {
            AlertDialog(
                onDismissRequest = { unitsDialogOpen = false },
                title = { Text("Settings") },
                text = {
                    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text("APPEARANCE", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                        TextButton(
                            onClick = {
                                onThemeModeChange(
                                    when (themeMode) {
                                        AtmosThemeMode.SYSTEM -> AtmosThemeMode.LIGHT
                                        AtmosThemeMode.LIGHT -> AtmosThemeMode.DARK
                                        AtmosThemeMode.DARK -> AtmosThemeMode.SYSTEM
                                    }
                                )
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                "Theme · " + when (themeMode) {
                                    AtmosThemeMode.SYSTEM -> "System"
                                    AtmosThemeMode.LIGHT -> "Light"
                                    AtmosThemeMode.DARK -> "Dark"
                                },
                                modifier = Modifier.fillMaxWidth()
                            )
                        }
                        TextButton(
                            onClick = {
                                val next = when (hapticStrength) {
                                    com.atmos.weather.data.HapticStrength.OFF -> com.atmos.weather.data.HapticStrength.NORMAL
                                    com.atmos.weather.data.HapticStrength.NORMAL -> com.atmos.weather.data.HapticStrength.STRONG
                                    com.atmos.weather.data.HapticStrength.STRONG -> com.atmos.weather.data.HapticStrength.OFF
                                }
                                onHapticStrengthChange(next)
                                hapticView.performAtmosHaptic(next)
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                "Haptic feedback · " + hapticStrength.name.lowercase().replaceFirstChar { it.uppercase() },
                                modifier = Modifier.fillMaxWidth()
                            )
                        }
                        TextButton(
                            onClick = { 
                                hapticView.performAtmosHaptic(hapticStrength)
                                onReducedMotionChange(!reducedMotion)
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                "Reduced motion · " + if (reducedMotion) "On" else "Off",
                                modifier = Modifier.fillMaxWidth()
                            )
                        }
                        androidx.compose.material3.HorizontalDivider(color = colors.outlineVariant.copy(alpha = 0.5f))
                        Text("WEATHER UNITS", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                        TextButton(onClick = {
                            onUpdateUnits(state.units.copy(temperature = if (state.units.temperature == TemperatureUnit.CELSIUS) TemperatureUnit.FAHRENHEIT else TemperatureUnit.CELSIUS))
                        }, modifier = Modifier.fillMaxWidth()) {
                            Text("Temperature · ${if (state.units.temperature == TemperatureUnit.CELSIUS) "°C" else "°F"}", modifier = Modifier.fillMaxWidth())
                        }
                        TextButton(onClick = {
                            onUpdateUnits(state.units.copy(wind = if (state.units.wind == WindUnit.KILOMETERS_PER_HOUR) WindUnit.MILES_PER_HOUR else WindUnit.KILOMETERS_PER_HOUR))
                        }, modifier = Modifier.fillMaxWidth()) {
                            Text("Wind speed · ${if (state.units.wind == WindUnit.KILOMETERS_PER_HOUR) "km/h" else "mph"}", modifier = Modifier.fillMaxWidth())
                        }
                        TextButton(onClick = {
                            onUpdateUnits(state.units.copy(pressure = if (state.units.pressure == PressureUnit.HECTOPASCAL) PressureUnit.INCHES_OF_MERCURY else PressureUnit.HECTOPASCAL))
                        }, modifier = Modifier.fillMaxWidth()) {
                            Text("Pressure · ${if (state.units.pressure == PressureUnit.HECTOPASCAL) "hPa" else "inHg"}", modifier = Modifier.fillMaxWidth())
                        }
                        TextButton(onClick = {
                            onUpdateUnits(state.units.copy(visibility = if (state.units.visibility == VisibilityUnit.KILOMETERS) VisibilityUnit.MILES else VisibilityUnit.KILOMETERS))
                        }, modifier = Modifier.fillMaxWidth()) {
                            Text("Visibility · ${if (state.units.visibility == VisibilityUnit.KILOMETERS) "km" else "mi"}", modifier = Modifier.fillMaxWidth())
                        }
                    }
                },
                confirmButton = { TextButton(onClick = { unitsDialogOpen = false }) { Text("Done") } }
            )
        }
        if (locationPickerOpen) {
            AlertDialog(
                onDismissRequest = { locationPickerOpen = false },
                title = { Text("Choose a location") },
                text = {
                    Column {
                        TextButton(
                            onClick = {
                                locationPermissionLauncher.launch(
                                    arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION)
                                )
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Icon(Icons.Rounded.LocationOn, contentDescription = null)
                            Spacer(Modifier.width(8.dp))
                            Text("Use current device location")
                        }
                        OutlinedTextField(
                            value = cityQuery,
                            onValueChange = {
                                cityQuery = it
                                onSearchCities(it)
                            },
                            modifier = Modifier.fillMaxWidth(),
                            singleLine = true,
                            label = { Text("Search city") },
                            placeholder = { Text("e.g. Dhaka, Tokyo, London") }
                        )
                        if (state.isSearching) {
                            CircularProgressIndicator(modifier = Modifier.padding(12.dp).size(22.dp))
                        }
                        state.searchError?.let {
                            Text(it, color = colors.error, style = MaterialTheme.typography.bodySmall)
                        }
                        state.searchResults.forEach { city ->
                            TextButton(
                                onClick = {
                                    onSelectLocation(city)
                                    cityQuery = ""
                                    locationPickerOpen = false
                                },
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                Text(city.displayName, modifier = Modifier.fillMaxWidth())
                            }
                        }
                        if (state.savedLocations.isNotEmpty()) {
                            Spacer(Modifier.height(8.dp))
                            Text("SAVED LOCATIONS", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                            state.savedLocations.forEach { city ->
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    TextButton(
                                        onClick = {
                                            onSelectLocation(city)
                                            locationPickerOpen = false
                                        },
                                        modifier = Modifier.weight(1f)
                                    ) { Text(city.displayName, modifier = Modifier.fillMaxWidth()) }
                                    IconButton(onClick = { onRemoveLocation(city) }) {
                                        Icon(Icons.Rounded.Close, contentDescription = "Remove saved location")
                                    }
                                }
                            }
                        }
                    }
                },
                confirmButton = {
                    TextButton(onClick = { locationPickerOpen = false }) { Text("Done") }
                }
            )
        }
    }
}

@Composable
private fun SectionLabel(label: String) {
    Text(label, fontSize = 10.sp, letterSpacing = 1.8.sp, color = MaterialTheme.colorScheme.onSurfaceVariant, fontWeight = FontWeight.SemiBold)
}

@Composable
private fun MetricCard(label: String, value: String, icon: androidx.compose.ui.graphics.vector.ImageVector, modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp, bottomEnd = 24.dp, bottomStart = 12.dp),
        color = colors.surfaceVariant.copy(alpha = 0.72f),
        tonalElevation = 0.dp
    ) {
        Column(Modifier.padding(horizontal = 12.dp, vertical = 13.dp)) {
            Box(Modifier.size(32.dp).background(colors.secondaryContainer.copy(alpha = 0.82f), CircleShape), contentAlignment = Alignment.Center) {
                Icon(icon, contentDescription = null, tint = colors.onSecondaryContainer, modifier = Modifier.size(17.dp))
            }
            Spacer(Modifier.height(12.dp))
            Text(value, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.SemiBold, maxLines = 1)
            Spacer(Modifier.height(3.dp))
            Text(label, style = MaterialTheme.typography.labelSmall, letterSpacing = 0.45.sp, color = colors.onSurfaceVariant, fontWeight = FontWeight.SemiBold, maxLines = 1)
        }
    }
}

@Composable
private fun DailyForecast(weather: WeatherResponse, units: WeatherUnitPreferences, hapticStrength: com.atmos.weather.data.HapticStrength) {
    val hapticView = LocalView.current
    val colors = MaterialTheme.colorScheme
    val locale = LocalConfiguration.current.locales[0]
    val days = remember(weather) { com.atmos.weather.data.dailyForecastPoints(weather) }
    val weeklyMinimum = days.mapNotNull { it.minTemperature }.minOrNull()
    val weeklyMaximum = days.mapNotNull { it.maxTemperature }.maxOrNull()
    val weeklyRange = ((weeklyMaximum ?: 0.0) - (weeklyMinimum ?: 0.0)).takeIf { it > 0.0 } ?: 1.0
    var selectedDay by remember(weather) { mutableStateOf<com.atmos.weather.data.DailyForecastPoint?>(null) }

    Row(
        Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        days.forEachIndexed { index, point ->
            val day = runCatching {
                java.time.LocalDate.parse(point.date).dayOfWeek.getDisplayName(
                    java.time.format.TextStyle.SHORT, locale
                ).uppercase(locale)
            }.getOrDefault("--")
            val isToday = index == 0
            Surface(
                modifier = Modifier.width(82.dp).clickable {
                    hapticView.performAtmosHaptic(hapticStrength)
                    selectedDay = point
                },
                shape = RoundedCornerShape(
                    topStart = 24.dp,
                    topEnd = 24.dp,
                    bottomEnd = 24.dp,
                    bottomStart = 12.dp
                ),
                color = if (isToday) colors.primaryContainer else colors.surface,
                tonalElevation = if (isToday) 0.dp else 1.dp
            ) {
                Column(
                    Modifier.padding(vertical = 13.dp, horizontal = 6.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text(
                        if (isToday) "TODAY" else day,
                        style = MaterialTheme.typography.labelSmall,
                        color = if (isToday) colors.onPrimaryContainer else colors.onSurfaceVariant,
                        fontWeight = FontWeight.SemiBold
                    )
                    Spacer(Modifier.height(11.dp))
                    Icon(
                        weatherIcon(point.weatherCode ?: 3),
                        null,
                        tint = if (isToday) colors.onPrimaryContainer else colors.primary,
                        modifier = Modifier.size(25.dp)
                    )
                    Spacer(Modifier.height(11.dp))
                    Text(
                        point.maxTemperature?.let { formatTemperature(it, units.temperature) } ?: "--",
                        style = MaterialTheme.typography.titleMedium,
                        color = if (isToday) colors.onPrimaryContainer else colors.onSurface,
                        fontWeight = FontWeight.SemiBold
                    )
                    Text(
                        point.minTemperature?.let { formatTemperature(it, units.temperature) } ?: "--",
                        style = MaterialTheme.typography.bodySmall,
                        color = if (isToday) colors.onPrimaryContainer.copy(alpha = 0.76f) else colors.onSurfaceVariant
                    )
                    if (weeklyMinimum != null && weeklyMaximum != null &&
                        point.minTemperature != null && point.maxTemperature != null
                    ) {
                        Spacer(Modifier.height(7.dp))
                        Canvas(Modifier.width(54.dp).height(5.dp)) {
                            val track = colors.onSurfaceVariant.copy(alpha = if (isToday) 0.24f else 0.16f)
                            drawRoundRect(
                                color = track,
                                size = androidx.compose.ui.geometry.Size(size.width, size.height),
                                cornerRadius = androidx.compose.ui.geometry.CornerRadius(size.height / 2f)
                            )
                            val start = ((point.minTemperature - weeklyMinimum) / weeklyRange).toFloat()
                                .coerceIn(0f, 1f) * size.width
                            val end = ((point.maxTemperature - weeklyMinimum) / weeklyRange).toFloat()
                                .coerceIn(0f, 1f) * size.width
                            drawRoundRect(
                                color = if (isToday) colors.onPrimaryContainer else colors.primary,
                                topLeft = androidx.compose.ui.geometry.Offset(start, 0f),
                                size = androidx.compose.ui.geometry.Size((end - start).coerceAtLeast(2.dp.toPx()), size.height),
                                cornerRadius = androidx.compose.ui.geometry.CornerRadius(size.height / 2f)
                            )
                        }
                    }
                    Spacer(Modifier.height(7.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            Icons.Rounded.WaterDrop,
                            contentDescription = null,
                            modifier = Modifier.size(11.dp),
                            tint = if (isToday) colors.onPrimaryContainer else colors.primary
                        )
                        Spacer(Modifier.width(2.dp))
                        Text(
                            "${point.precipitationProbability?.let { "$it%" } ?: "—"}",
                            style = MaterialTheme.typography.labelSmall,
                            color = if (isToday) colors.onPrimaryContainer else colors.onSurfaceVariant
                        )
                    }
                }
            }
        }
    }

    selectedDay?.let { point ->
        DailyForecastDetailsDialog(
            point = point,
            units = units,
            locale = locale,
            onDismiss = { selectedDay = null }
        )
    }
}

@Composable
private fun DailyForecastDetailsDialog(
    point: com.atmos.weather.data.DailyForecastPoint,
    units: WeatherUnitPreferences,
    locale: java.util.Locale,
    onDismiss: () -> Unit
) {
    val colors = MaterialTheme.colorScheme
    val dateLabel = runCatching {
        java.time.LocalDate.parse(point.date).format(
            java.time.format.DateTimeFormatter.ofPattern("EEEE, MMM d", locale)
        )
    }.getOrDefault(point.date)
    val rows = listOf(
        "High" to point.maxTemperature?.let { formatTemperature(it, units.temperature) },
        "Low" to point.minTemperature?.let { formatTemperature(it, units.temperature) },
        "Feels-like high" to point.apparentMaxTemperature?.let { formatTemperature(it, units.temperature) },
        "Feels-like low" to point.apparentMinTemperature?.let { formatTemperature(it, units.temperature) },
        "Rain chance" to point.precipitationProbability?.let { "$it%" },
        "Precipitation" to point.precipitationSum?.let { String.format(locale, "%.1f mm", it) },
        "UV index" to point.uvIndexMax?.let { String.format(locale, "%.1f", it) },
        "Max wind" to point.maxWindSpeed?.let { formatWindSpeed(it, units.wind) },
        "Wind gusts" to point.maxWindGusts?.let { formatWindSpeed(it, units.wind) },
        "Sunrise" to point.sunrise?.let(::formatSolarTime),
        "Sunset" to point.sunset?.let(::formatSolarTime)
    )

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Column {
                Text(dateLabel, style = MaterialTheme.typography.titleLarge)
                Spacer(Modifier.height(3.dp))
                Text(
                    weatherDescription(point.weatherCode ?: 3),
                    style = MaterialTheme.typography.bodyMedium,
                    color = colors.onSurfaceVariant
                )
            }
        },
        text = {
            Column(
                Modifier.fillMaxWidth().heightIn(max = 420.dp).verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(0.dp)
            ) {
                Surface(
                    modifier = Modifier.fillMaxWidth().padding(bottom = 10.dp),
                    shape = RoundedCornerShape(20.dp),
                    color = colors.surfaceContainerHigh
                ) {
                    Row(
                        Modifier.padding(horizontal = 16.dp, vertical = 14.dp),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Column {
                            Text("LOW", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                            Text(
                                point.minTemperature?.let { formatTemperature(it, units.temperature) } ?: "—",
                                style = MaterialTheme.typography.headlineSmall,
                                fontWeight = FontWeight.Medium
                            )
                        }
                        Column(horizontalAlignment = Alignment.End) {
                            Text("HIGH", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                            Text(
                                point.maxTemperature?.let { formatTemperature(it, units.temperature) } ?: "—",
                                style = MaterialTheme.typography.headlineSmall,
                                fontWeight = FontWeight.Medium
                            )
                        }
                    }
                }
                rows.forEach { (label, value) ->
                    Row(
                        Modifier.fillMaxWidth().padding(vertical = 9.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(label, style = MaterialTheme.typography.bodyMedium, color = colors.onSurfaceVariant)
                        Text(value ?: "—", style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold)
                    }
                }
            }
        },
        confirmButton = {
            TextButton(onClick = onDismiss) { Text("Close") }
        }
    )
}

@Composable
private fun HourlyForecast(weather: WeatherResponse, units: WeatherUnitPreferences, hapticStrength: com.atmos.weather.data.HapticStrength) {
    val hapticView = LocalView.current
    val colors = MaterialTheme.colorScheme
    val locale = LocalConfiguration.current.locales[0]
    val points = remember(weather) { com.atmos.weather.data.hourlyForecastPoints(weather, limit = 24) }
    var selectedIndex by remember(weather.current.time, points.firstOrNull()?.sourceIndex) {
        mutableStateOf(points.firstOrNull()?.sourceIndex)
    }
    val selected = points.firstOrNull { it.sourceIndex == selectedIndex } ?: points.firstOrNull()

    if (points.isEmpty()) {
        Text(
            "No upcoming hourly forecast is available yet.",
            style = MaterialTheme.typography.bodySmall,
            color = colors.onSurfaceVariant
        )
        return
    }

    val temperatures = points.mapNotNull { it.temperature }
    if (temperatures.size >= 2) {
        val minimum = temperatures.minOrNull() ?: 0.0
        val maximum = temperatures.maxOrNull() ?: minimum + 1.0
        val range = (maximum - minimum).takeIf { it > 0.0 } ?: 1.0
        Canvas(Modifier.fillMaxWidth().height(76.dp).padding(horizontal = 6.dp)) {
            val valid = points.mapIndexedNotNull { index, point ->
                point.temperature?.let { index to it }
            }
            if (valid.size >= 2) {
                val stepX = size.width / (points.size - 1).coerceAtLeast(1)
                val path = Path()
                valid.forEachIndexed { position, entry ->
                    val x = entry.first * stepX
                    val y = size.height - (((entry.second - minimum) / range).toFloat() * (size.height - 12.dp.toPx())) - 6.dp.toPx()
                    if (position == 0) path.moveTo(x, y) else path.lineTo(x, y)
                }
                drawPath(path, colors.primary, style = androidx.compose.ui.graphics.drawscope.Stroke(width = 2.5.dp.toPx(), cap = StrokeCap.Round))
                valid.forEach { entry ->
                    val x = entry.first * stepX
                    val y = size.height - (((entry.second - minimum) / range).toFloat() * (size.height - 12.dp.toPx())) - 6.dp.toPx()
                    drawCircle(colors.primary.copy(alpha = 0.22f), radius = 5.dp.toPx(), center = androidx.compose.ui.geometry.Offset(x, y))
                    drawCircle(colors.primary, radius = 2.5.dp.toPx(), center = androidx.compose.ui.geometry.Offset(x, y))
                }
            }
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text("Temperature trend", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
            Text(
                "${formatTemperature(minimum, units.temperature)} – ${formatTemperature(maximum, units.temperature)}",
                style = MaterialTheme.typography.labelSmall,
                color = colors.onSurfaceVariant
            )
        }
        Spacer(Modifier.height(10.dp))
    }

    Row(
        Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(9.dp)
    ) {
        points.forEachIndexed { offset, point ->
            val isSelected = point.sourceIndex == selected?.sourceIndex
            val timeLabel = runCatching {
                java.time.LocalDateTime.parse(point.time).format(
                    java.time.format.DateTimeFormatter.ofPattern("h a", locale)
                )
            }.getOrDefault(point.time.substringAfter("T", "--:--").take(5))
            Surface(
                modifier = Modifier
                    .width(76.dp)
                    .clip(RoundedCornerShape(21.dp))
                    .clickable {
                        hapticView.performAtmosHaptic(hapticStrength)
                        selectedIndex = point.sourceIndex
                    },
                shape = RoundedCornerShape(21.dp),
                color = if (isSelected) colors.secondaryContainer else colors.surface,
                tonalElevation = if (isSelected) 0.dp else 1.dp,
                border = if (isSelected) androidx.compose.foundation.BorderStroke(1.dp, colors.primary.copy(alpha = 0.48f)) else null
            ) {
                Column(
                    Modifier.padding(vertical = 12.dp, horizontal = 7.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text(
                        if (offset == 0) "NOW" else timeLabel,
                        style = MaterialTheme.typography.labelSmall,
                        color = if (isSelected) colors.onSecondaryContainer else colors.onSurfaceVariant,
                        fontWeight = FontWeight.SemiBold
                    )
                    Spacer(Modifier.height(9.dp))
                    Icon(
                        weatherIcon(point.weatherCode ?: 3),
                        contentDescription = com.atmos.weather.data.weatherDescription(point.weatherCode ?: 3),
                        tint = if (isSelected) colors.onSecondaryContainer else colors.primary,
                        modifier = Modifier.size(24.dp)
                    )
                    Spacer(Modifier.height(8.dp))
                    Text(
                        point.temperature?.let { formatTemperature(it, units.temperature) } ?: "—",
                        style = MaterialTheme.typography.titleMedium,
                        color = if (isSelected) colors.onSecondaryContainer else colors.onSurface,
                        fontWeight = FontWeight.SemiBold
                    )
                    Spacer(Modifier.height(5.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            Icons.Rounded.WaterDrop,
                            contentDescription = "Precipitation chance",
                            modifier = Modifier.size(11.dp),
                            tint = if (isSelected) colors.onSecondaryContainer else colors.primary
                        )
                        Spacer(Modifier.width(2.dp))
                        Text(
                            "${point.precipitationProbability?.let { "$it%" } ?: "—"}",
                            style = MaterialTheme.typography.labelSmall,
                            color = if (isSelected) colors.onSecondaryContainer else colors.onSurfaceVariant
                        )
                    }
                }
            }
        }
    }

    selected?.let { point ->
        val selectedTime = runCatching {
            java.time.LocalDateTime.parse(point.time).format(
                java.time.format.DateTimeFormatter.ofPattern("EEEE, h:mm a", locale)
            )
        }.getOrDefault(point.time.replace('T', ' '))
        Spacer(Modifier.height(12.dp))
        Surface(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(22.dp),
            color = colors.surfaceContainer,
            contentColor = colors.onSurface
        ) {
            Column(Modifier.padding(16.dp)) {
                Row(
                    Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(Modifier.weight(1f)) {
                        Text(selectedTime, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                        Text(
                            com.atmos.weather.data.weatherDescription(point.weatherCode ?: 3),
                            style = MaterialTheme.typography.bodySmall,
                            color = colors.onSurfaceVariant
                        )
                    }
                    Text(
                        point.temperature?.let { formatTemperature(it, units.temperature) } ?: "—",
                        style = MaterialTheme.typography.headlineMedium,
                        fontWeight = FontWeight.Medium,
                        color = colors.primary
                    )
                }
                Spacer(Modifier.height(14.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    HourlyDetailValue("RAIN CHANCE", point.precipitationProbability?.let { "$it%" } ?: "—", Modifier.weight(1f))
                    HourlyDetailValue("PRECIPITATION", point.precipitation?.let { String.format(locale, "%.1f mm", it) } ?: "—", Modifier.weight(1f))
                    HourlyDetailValue("WIND", point.windSpeed?.let { formatWindSpeed(it, units.wind) } ?: "—", Modifier.weight(1f))
                }
                point.humidity?.let {
                    Spacer(Modifier.height(9.dp))
                    Text("Humidity · $it%", style = MaterialTheme.typography.labelMedium, color = colors.onSurfaceVariant)
                }
            }
        }
    }
}

@Composable
private fun HourlyDetailValue(label: String, value: String, modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    Column(
        modifier = modifier
            .background(colors.surfaceVariant, RoundedCornerShape(15.dp))
            .padding(horizontal = 9.dp, vertical = 10.dp)
    ) {
        Text(label, style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant, maxLines = 1)
        Spacer(Modifier.height(4.dp))
        Text(value, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

private fun weatherIcon(code: Int) = when (code) {
    0, 1 -> Icons.Rounded.WbSunny
    51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82, 85, 86, 95, 96, 99 -> Icons.Rounded.WaterDrop
    else -> Icons.Rounded.Cloud
}

@Composable
private fun WeatherBackdrop(weatherCode: Int, isDay: Int) {
    val colors = MaterialTheme.colorScheme
    val tint = when (weatherCode) {
        0, 1 -> Color(0xFFFFC66D)
        2, 3, 45, 48 -> Color(0xFF8FB7C7)
        51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82 -> Color(0xFF73A9D8)
        71, 73, 75, 77, 85, 86 -> Color(0xFFB8D9E8)
        95, 96, 99 -> Color(0xFF9D91D0)
        else -> colors.primary
    }
    val isClear = weatherCode <= 1
    val isPrecipitation = weatherCode in 51..67 || weatherCode in 80..82
    val isSnow = weatherCode in 71..77 || weatherCode in 85..86
    val isStorm = weatherCode >= 95
    Box(Modifier.fillMaxSize()) {
        Box(
            Modifier.fillMaxWidth().height(440.dp).align(Alignment.TopCenter)
                .background(
                    Brush.verticalGradient(
                        listOf(
                            tint.copy(alpha = if (isDay == 1) 0.105f else 0.085f),
                            tint.copy(alpha = 0.035f),
                            Color.Transparent
                        )
                    )
                )
        )
        Canvas(
            modifier = Modifier.fillMaxWidth().height(390.dp).align(Alignment.TopCenter)
        ) {
            val w = size.width
            val h = size.height
            if (isClear && isDay == 1) {
                drawCircle(
                    color = tint.copy(alpha = 0.055f),
                    radius = w * 0.23f,
                    center = androidx.compose.ui.geometry.Offset(w * 0.88f, h * 0.08f)
                )
                drawCircle(
                    color = tint.copy(alpha = 0.11f),
                    radius = w * 0.105f,
                    center = androidx.compose.ui.geometry.Offset(w * 0.88f, h * 0.08f)
                )
            } else if (isClear) {
                val moon = androidx.compose.ui.geometry.Offset(w * 0.86f, h * 0.12f)
                drawCircle(tint.copy(alpha = 0.12f), w * 0.075f, moon)
                drawCircle(colors.background, w * 0.068f, androidx.compose.ui.geometry.Offset(moon.x + w * 0.035f, moon.y - h * 0.018f))
                listOf(
                    androidx.compose.ui.geometry.Offset(w * 0.68f, h * 0.10f),
                    androidx.compose.ui.geometry.Offset(w * 0.96f, h * 0.25f),
                    androidx.compose.ui.geometry.Offset(w * 0.76f, h * 0.34f)
                ).forEach { drawCircle(colors.onSurface.copy(alpha = 0.18f), 2.2.dp.toPx(), it) }
            } else {
                val cloud = tint.copy(alpha = if (isDay == 1) 0.065f else 0.05f)
                val cx = w * 0.82f
                val cy = h * 0.10f
                drawCircle(cloud, w * 0.085f, androidx.compose.ui.geometry.Offset(cx - w * 0.075f, cy + h * 0.025f))
                drawCircle(cloud, w * 0.11f, androidx.compose.ui.geometry.Offset(cx, cy))
                drawCircle(cloud, w * 0.075f, androidx.compose.ui.geometry.Offset(cx + w * 0.085f, cy + h * 0.03f))
                drawRoundRect(
                    color = cloud,
                    topLeft = androidx.compose.ui.geometry.Offset(cx - w * 0.15f, cy + h * 0.025f),
                    size = androidx.compose.ui.geometry.Size(w * 0.30f, h * 0.085f),
                    cornerRadius = androidx.compose.ui.geometry.CornerRadius(h * 0.05f)
                )
                if (isPrecipitation || isStorm) {
                    val rain = tint.copy(alpha = 0.12f)
                    for (i in 0..5) {
                        val x = cx - w * 0.105f + i * w * 0.042f
                        drawLine(
                            rain,
                            androidx.compose.ui.geometry.Offset(x, cy + h * 0.15f),
                            androidx.compose.ui.geometry.Offset(x - w * 0.018f, cy + h * 0.205f),
                            strokeWidth = 1.5.dp.toPx()
                        )
                    }
                } else if (isSnow) {
                    for (i in 0..5) {
                        val x = cx - w * 0.105f + i * w * 0.042f
                        drawCircle(
                            tint.copy(alpha = 0.20f),
                            2.2.dp.toPx(),
                            androidx.compose.ui.geometry.Offset(x, cy + h * 0.17f + (i % 2) * h * 0.035f)
                        )
                    }
                }
                if (isStorm) {
                    drawLine(
                        Color(0xFF9D91D0).copy(alpha = 0.18f),
                        androidx.compose.ui.geometry.Offset(cx + w * 0.015f, cy + h * 0.12f),
                        androidx.compose.ui.geometry.Offset(cx - w * 0.015f, cy + h * 0.20f),
                        strokeWidth = 3.dp.toPx()
                    )
                    drawLine(
                        Color(0xFF9D91D0).copy(alpha = 0.18f),
                        androidx.compose.ui.geometry.Offset(cx - w * 0.015f, cy + h * 0.20f),
                        androidx.compose.ui.geometry.Offset(cx + w * 0.025f, cy + h * 0.20f),
                        strokeWidth = 3.dp.toPx()
                    )
                }
            }
        }
        Box(
            Modifier.align(Alignment.BottomStart).offset(x = (-210).dp, y = 210.dp)
                .size(390.dp)
                .background(
                    Brush.radialGradient(
                        listOf(colors.tertiary.copy(alpha = 0.025f), Color.Transparent)
                    ),
                    CircleShape
                )
        )
    }
}

@Composable
private fun HeroAtmosphere(
    weatherCode: Int,
    isDay: Int
) {
    val colors = MaterialTheme.colorScheme
    val weatherTint = when (weatherCode) {
        0, 1 -> Color(0xFFFFC66D)
        2, 3, 45, 48 -> Color(0xFF8FB7C7)
        51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82 -> Color(0xFF73A9D8)
        71, 73, 75, 77, 85, 86 -> Color(0xFFB8D9E8)
        95, 96, 99 -> Color(0xFF9D91D0)
        else -> colors.primary
    }
    val atmosphereScale by animateFloatAsState(
        targetValue = if (isDay == 1) 1f else 0.78f,
        animationSpec = tween(durationMillis = 900, easing = FastOutSlowInEasing),
        label = "day-night-atmosphere"
    )
    Box(Modifier.fillMaxSize()) {
        Box(
            Modifier
                .align(Alignment.TopStart)
                .offset(x = (-76).dp, y = (-88).dp)
                .size(210.dp)
                .scale(atmosphereScale)
                .background(
                    Brush.radialGradient(
                        listOf(weatherTint.copy(alpha = if (isDay == 1) 0.18f else 0.12f), Color.Transparent)
                    ),
                    CircleShape
                )
        )
        Box(
            Modifier
                .align(Alignment.BottomEnd)
                .offset(x = 66.dp, y = 78.dp)
                .size(220.dp)
                .background(
                    Brush.radialGradient(
                        listOf(colors.tertiary.copy(alpha = 0.08f), Color.Transparent)
                    ),
                    CircleShape
                )
        )
    }
}

@Composable
private fun PlaceholderScreen(title: String, description: String) {
    val colors = MaterialTheme.colorScheme
    Column(
        Modifier.fillMaxSize().background(colors.background).padding(24.dp),
        verticalArrangement = Arrangement.Center
    ) {
        Text(title, style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(10.dp))
        Text(description, style = MaterialTheme.typography.bodyLarge, color = colors.onSurfaceVariant)
    }
}


@Composable
private fun SunCycleCard(
    sunrise: String?,
    sunset: String?
) {
    val colors = MaterialTheme.colorScheme
    val sunriseTime = formatSolarTime(sunrise)
    val sunsetTime = formatSolarTime(sunset)
    val daylight = runCatching {
        val start = java.time.LocalTime.parse(sunrise?.substringAfter('T')?.take(5))
        val end = java.time.LocalTime.parse(sunset?.substringAfter('T')?.take(5))
        val minutes = java.time.Duration.between(start, end).toMinutes()
        if (minutes >= 0) "${minutes / 60}h ${minutes % 60}m" else null
    }.getOrNull()

    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(
            topStart = 28.dp,
            topEnd = 28.dp,
            bottomEnd = 28.dp,
            bottomStart = 16.dp
        ),
        color = colors.surfaceVariant,
        tonalElevation = 1.dp
    ) {
        Column(Modifier.padding(18.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Column(Modifier.weight(1f)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Rounded.WbSunny, null, tint = colors.primary, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(7.dp))
                        Text("SUNRISE", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                    }
                    Spacer(Modifier.height(7.dp))
                    Text(sunriseTime, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Medium)
                }
                Column(Modifier.weight(1f)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Rounded.NightsStay, null, tint = colors.tertiary, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(7.dp))
                        Text("SUNSET", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                    }
                    Spacer(Modifier.height(7.dp))
                    Text(sunsetTime, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Medium)
                }
            }
            if (daylight != null) {
                Spacer(Modifier.height(14.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text("DAYLIGHT", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                    Text(daylight, style = MaterialTheme.typography.titleMedium, color = colors.primary, fontWeight = FontWeight.SemiBold)
                }
            }
        }
    }
}

private fun formatSolarTime(value: String?): String {
    val time = value?.substringAfter('T')?.take(5) ?: return "—"
    return runCatching {
        java.time.LocalTime.parse(time).format(
            java.time.format.DateTimeFormatter.ofPattern("h:mm a", java.util.Locale.getDefault())
        )
    }.getOrDefault("—")
}

@Composable
private fun AirQualityCard(
    state: WeatherUiState,
    modifier: Modifier = Modifier
) {
    val colors = MaterialTheme.colorScheme
    val air = state.airQuality?.current
    val aqi = air?.usAqi
    val level = airQualityLevel(aqi)
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(24.dp),
        color = colors.surface,
        tonalElevation = 1.dp
    ) {
        Column(Modifier.padding(18.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text("US AIR QUALITY INDEX", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                    Text(
                        aqi?.roundToInt()?.toString() ?: if (state.isAirQualityLoading) "Loading…" else "—",
                        style = MaterialTheme.typography.headlineLarge,
                        fontWeight = FontWeight.Medium
                    )
                    Text(
                        level?.label ?: if (state.airQualityError != null) "Unavailable" else "Waiting for data",
                        style = MaterialTheme.typography.titleSmall,
                        color = colors.primary
                    )
                }
                Column(horizontalAlignment = Alignment.End) {
                    Text("European AQI", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                    Text(
                        air?.europeanAqi?.roundToInt()?.toString() ?: "—",
                        style = MaterialTheme.typography.titleLarge
                    )
                }
            }
            Spacer(Modifier.height(16.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                PollutantValue("PM2.5", air?.pm25, Modifier.weight(1f))
                PollutantValue("PM10", air?.pm10, Modifier.weight(1f))
                PollutantValue("O₃", air?.ozone, Modifier.weight(1f))
            }
            Spacer(Modifier.height(8.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                PollutantValue("NO₂", air?.nitrogenDioxide, Modifier.weight(1f))
                PollutantValue("SO₂", air?.sulphurDioxide, Modifier.weight(1f))
                PollutantValue("CO", air?.carbonMonoxide, Modifier.weight(1f))
            }
            if (state.airQualityError != null) {
                Spacer(Modifier.height(10.dp))
                Text(
                    "Air quality data couldn't be refreshed. Your weather forecast is still available.",
                    style = MaterialTheme.typography.bodySmall,
                    color = colors.onSurfaceVariant
                )
            }
            state.airQuality?.hourly?.let { hourly ->
                val samples = hourly.time.indices.take(24).mapNotNull { index ->
                    hourly.usAqi?.getOrNull(index)?.takeIf { it.isFinite() && it >= 0.0 }
                        ?.let { index to it }
                }
                if (samples.size >= 2) {
                    val peakIndex = samples.indices.maxByOrNull { samples[it].second } ?: 0
                    val peak = samples[peakIndex]
                    val peakTime = hourly.time.getOrNull(peak.first)?.let { raw ->
                        runCatching {
                            java.time.LocalDateTime.parse(raw)
                                .format(java.time.format.DateTimeFormatter.ofPattern("h a", java.util.Locale.US))
                        }.getOrNull()
                    }
                    Spacer(Modifier.height(18.dp))
                    Text(
                        "Next ${samples.size} hours · peak ${peak.second.roundToInt()} at ${peakTime ?: "forecast peak"}",
                        style = MaterialTheme.typography.labelSmall,
                        color = colors.onSurfaceVariant
                    )
                    Spacer(Modifier.height(9.dp))
                    androidx.compose.foundation.Canvas(
                        modifier = Modifier.fillMaxWidth().height(54.dp)
                    ) {
                        val maxValue = maxOf(100.0, samples.maxOf { it.second })
                        val slot = size.width / samples.size
                        val barWidth = (slot - 2.dp.toPx()).coerceAtLeast(1.dp.toPx())
                        samples.forEachIndexed { index, sample ->
                            val value = sample.second
                            val barColor = when {
                                value <= 50 -> androidx.compose.ui.graphics.Color(0xFF5B9A78)
                                value <= 100 -> androidx.compose.ui.graphics.Color(0xFFC2A659)
                                value <= 150 -> androidx.compose.ui.graphics.Color(0xFFC4854F)
                                value <= 200 -> androidx.compose.ui.graphics.Color(0xFFBA625E)
                                value <= 300 -> androidx.compose.ui.graphics.Color(0xFF85709E)
                                else -> androidx.compose.ui.graphics.Color(0xFF7A625A)
                            }
                            val height = (4.dp.toPx() + (size.height - 4.dp.toPx()) * (value / maxValue).toFloat())
                                .coerceAtMost(size.height)
                            val x = index * slot + (slot - barWidth) / 2f
                            drawRoundRect(
                                color = barColor,
                                topLeft = androidx.compose.ui.geometry.Offset(x, size.height - height),
                                size = androidx.compose.ui.geometry.Size(barWidth, height),
                                cornerRadius = androidx.compose.ui.geometry.CornerRadius(3.dp.toPx())
                            )
                        }
                    }
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                        Text("Now", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                        Text("Peak ${peak.second.roundToInt()}", style = MaterialTheme.typography.labelSmall, color = colors.primary, fontWeight = FontWeight.SemiBold)
                        Text("24h", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                    }
                }
            }
            Spacer(Modifier.height(8.dp))
            Text(
                "Source: Open-Meteo Air Quality",
                style = MaterialTheme.typography.labelSmall,
                color = colors.onSurfaceVariant
            )
        }
    }
}

@Composable
private fun PollutantValue(
    label: String,
    value: Double?,
    modifier: Modifier = Modifier
) {
    val colors = MaterialTheme.colorScheme
    Column(
        modifier = modifier
            .background(colors.surfaceVariant, RoundedCornerShape(18.dp))
            .padding(horizontal = 10.dp, vertical = 9.dp)
    ) {
        Text(label, style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
        Text(
            value?.let { String.format(java.util.Locale.US, "%.1f", it) } ?: "—",
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.Medium
        )
        Text("µg/m³", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
    }
}


@Composable
private fun ForecastInsights(weather: WeatherResponse) {
    val insight = remember(weather) { com.atmos.weather.data.buildWeatherInsights(weather) }
    val colors = MaterialTheme.colorScheme

    insight.warning?.let { warning ->
        Surface(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(18.dp),
            color = colors.tertiaryContainer,
            contentColor = colors.onTertiaryContainer
        ) {
            Row(Modifier.padding(horizontal = 14.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                Text("⚠", style = MaterialTheme.typography.titleMedium)
                Spacer(Modifier.width(10.dp))
                Text(warning, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.Medium)
            }
        }
        Spacer(Modifier.height(10.dp))
    }

    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(22.dp),
        color = colors.surfaceContainer,
        contentColor = colors.onSurface
    ) {
        Row(Modifier.padding(horizontal = 15.dp, vertical = 13.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(if (insight.alert.isSnow) "❄" else "☂", style = MaterialTheme.typography.titleLarge)
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f)) {
                Text(insight.alert.headline, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.Medium)
                Spacer(Modifier.height(3.dp))
                Text(insight.alert.detail, style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
            }
            Text(insight.alert.precipitationProbability?.toString()?.plus("%") ?: "—",
                style = MaterialTheme.typography.titleLarge,
                color = if (insight.alert.isSevere) colors.tertiary else colors.primary,
                fontWeight = FontWeight.SemiBold)
        }
    }

    Spacer(Modifier.height(14.dp))
    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(24.dp),
        color = colors.surfaceContainer,
        contentColor = colors.onSurface
    ) {
        Column(Modifier.padding(16.dp)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Column {
                    Text("RAIN OUTLOOK", style = MaterialTheme.typography.labelLarge, letterSpacing = 1.1.sp)
                    Spacer(Modifier.height(3.dp))
                    Text("Next 12 hours", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                }
                Text(insight.peakProbability.toString() + "% peak", style = MaterialTheme.typography.labelLarge, color = colors.primary, fontWeight = FontWeight.SemiBold)
            }
            Spacer(Modifier.height(12.dp))
            if (insight.nextHours.isEmpty()) {
                Text("Hourly precipitation forecast unavailable.", style = MaterialTheme.typography.bodySmall, color = colors.onSurfaceVariant)
            } else {
                Canvas(Modifier.fillMaxWidth().height(76.dp)) {
                    val slot = size.width / insight.nextHours.size
                    val barWidth = (slot - 3.dp.toPx()).coerceAtLeast(2.dp.toPx())
                    insight.nextHours.forEachIndexed { index, sample ->
                        val barHeight = (5.dp.toPx() + (size.height - 5.dp.toPx()) * sample.probability / 100f).coerceAtMost(size.height)
                        val left = index * slot + (slot - barWidth) / 2f
                        drawRoundRect(
                            color = colors.primary.copy(alpha = 0.18f + 0.72f * sample.probability / 100f),
                            topLeft = androidx.compose.ui.geometry.Offset(left, size.height - barHeight),
                            size = androidx.compose.ui.geometry.Size(barWidth, barHeight),
                            cornerRadius = androidx.compose.ui.geometry.CornerRadius(5.dp.toPx())
                        )
                    }
                }
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text("Now", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                    Text(
                        insight.firstLikelyRainTime?.substringAfter('T')?.take(5)?.let { "Rain from " + it } ?: "No significant rain expected",
                        style = MaterialTheme.typography.labelSmall,
                        color = colors.onSurfaceVariant
                    )
                    Text("12h", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                }
            }
        }
    }
}

private fun windDirectionLabel(degrees: Int): String {
    val directions = listOf("N", "NE", "E", "SE", "S", "SW", "W", "NW")
    return directions[((degrees % 360 + 360) % 360 + 22) / 45 % 8]
}


private fun android.view.View.performAtmosHaptic(
    strength: com.atmos.weather.data.HapticStrength,
    strong: Boolean = false
) {
    when (com.atmos.weather.data.hapticPattern(strength, strong)) {
        com.atmos.weather.data.HapticPattern.NONE -> return
        com.atmos.weather.data.HapticPattern.CONFIRM ->
            performHapticFeedback(HapticFeedbackConstants.CONFIRM)
        com.atmos.weather.data.HapticPattern.LONG_PRESS ->
            performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
    }
}
