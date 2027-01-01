package com.atmos.weather.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.atmos.weather.data.TemperatureUnit
import com.atmos.weather.data.airQualityLevel
import com.atmos.weather.data.formatTemperature
import com.atmos.weather.data.weatherDescription

@Composable
fun AtmosApp(viewModel: WeatherViewModel) {
    val state by viewModel.uiState.collectAsStateWithLifecycle()
    Scaffold(containerColor = Color(0xFFF0F4F5)) { insets ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(insets),
            contentPadding = PaddingValues(horizontal = 20.dp, vertical = 18.dp),
            verticalArrangement = Arrangement.spacedBy(18.dp)
        ) {
            item {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Column {
                        Text("ATMOS", style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.primary)
                        Text(state.location, style = MaterialTheme.typography.titleLarge)
                    }
                    IconButton(onClick = viewModel::refresh) {
                        Icon(Icons.Outlined.Refresh, contentDescription = "Refresh weather")
                    }
                }
            }
            item {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(36.dp),
                    colors = CardDefaults.cardColors(containerColor = Color(0xFFD8E9EE))
                ) {
                    Column(Modifier.fillMaxWidth().padding(24.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("CURRENT WEATHER", style = MaterialTheme.typography.labelMedium, color = Color(0xFF385762))
                        when {
                            state.weather != null -> {
                                Text(
                                    formatTemperature(state.weather!!.current.temperature, TemperatureUnit.CELSIUS),
                                    style = MaterialTheme.typography.displayLarge.copy(fontSize = 104.sp, lineHeight = 112.sp),
                                    color = Color(0xFF142F39)
                                )
                                Text(weatherDescription(state.weather!!.current.weatherCode), style = MaterialTheme.typography.headlineSmall, color = Color(0xFF244752))
                                Text(
                                    "Feels like " + formatTemperature(state.weather!!.current.feelsLike, TemperatureUnit.CELSIUS),
                                    style = MaterialTheme.typography.bodyLarge,
                                    color = Color(0xFF385762)
                                )
                            }
                            state.loading -> CircularProgressIndicator()
                            else -> Text("Weather unavailable", style = MaterialTheme.typography.headlineMedium)
                        }
                    }
                }
            }
            if (state.error != null) {
                item {
                    Card(colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.errorContainer)) {
                        Text(state.error.orEmpty(), Modifier.padding(16.dp), color = MaterialTheme.colorScheme.onErrorContainer)
                    }
                }
            }
            item {
                Text("RIGHT NOW", style = MaterialTheme.typography.titleMedium)
                val current = state.weather?.current
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    MetricCard("Humidity", current?.humidity?.toString()?.plus("%") ?: "—", Modifier.weight(1f))
                    MetricCard("Wind", current?.windSpeed?.toInt()?.toString()?.plus(" km/h") ?: "—", Modifier.weight(1f))
                    MetricCard("UV index", current?.uvIndex?.toInt()?.toString() ?: "—", Modifier.weight(1f))
                }
            }
            item {
                Text("HOURLY FORECAST", style = MaterialTheme.typography.titleMedium)
                val hourly = state.weather?.hourly
                if (hourly == null) {
                    Text("Hourly forecast appears when weather data loads.", style = MaterialTheme.typography.bodyMedium)
                } else {
                    LazyRow(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        items(hourly.time.take(12).indices.toList()) { index ->
                            Card(
                                shape = RoundedCornerShape(22.dp),
                                colors = CardDefaults.cardColors(containerColor = Color.White)
                            ) {
                                Column(
                                    Modifier.padding(horizontal = 15.dp, vertical = 16.dp),
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    verticalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Text(hourly.time[index].substringAfter("T").take(5), style = MaterialTheme.typography.labelMedium)
                                    Text(hourly.temperatures.getOrNull(index)?.toInt()?.toString()?.plus("°") ?: "—", style = MaterialTheme.typography.titleLarge)
                                    Text(hourly.precipitationProbability.getOrNull(index)?.toString()?.plus("%") ?: "—", style = MaterialTheme.typography.labelSmall)
                                }
                            }
                        }
                    }
                }
            }
            item {
                Text("AIR QUALITY", style = MaterialTheme.typography.titleMedium)
                val air = state.air?.current
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(28.dp),
                    colors = CardDefaults.cardColors(containerColor = Color(0xFFE1ECE7))
                ) {
                    Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text(air?.usAqi?.toInt()?.toString() ?: if (state.airUnavailable) "Unavailable" else "—", style = MaterialTheme.typography.headlineLarge, color = Color(0xFF1C3C35))
                        Text(air?.usAqi?.let { airQualityLevel(it)?.label } ?: "US Air Quality Index", style = MaterialTheme.typography.titleMedium, color = Color(0xFF31564D))
                        Text(air?.pm25?.let { "PM2.5 " + String.format("%.1f µg/m³", it) } ?: "Air quality loads independently of the forecast.", style = MaterialTheme.typography.bodyMedium, color = Color(0xFF42665D))
                    }
                }
            }
            item {
                Text("Weather data by Open-Meteo", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
    }
}

@Composable
private fun MetricCard(label: String, value: String, modifier: Modifier = Modifier) {
    Card(
        modifier = modifier,
        shape = RoundedCornerShape(22.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White)
    ) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(label, style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Text(value, style = MaterialTheme.typography.titleMedium)
        }
    }
}
