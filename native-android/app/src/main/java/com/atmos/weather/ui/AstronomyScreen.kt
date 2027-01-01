package com.atmos.weather.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.unit.dp
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.sin

@Composable
fun AstronomyScreen(state: WeatherUiState, modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    val zone = state.selectedLocation.timezone?.let { value ->
        runCatching { ZoneId.of(value) }.getOrNull()
    } ?: ZoneId.systemDefault()
    val today = LocalDate.now(zone).toString()
    val daily = state.weather?.daily
    val index = daily?.time?.indexOf(today)?.takeIf { it >= 0 } ?: 0
    val sunrise = daily?.sunrise?.getOrNull(index)?.let(::parseSolarTime)
    val sunset = daily?.sunset?.getOrNull(index)?.let(::parseSolarTime)
    val now = LocalTime.now(zone)
    val daylight = if (sunrise != null && sunset != null) Duration.between(sunrise, sunset).toMinutes().takeIf { it > 0 } else null
    val progress = if (sunrise != null && daylight != null) {
        (Duration.between(sunrise, now).toMinutes().toFloat() / daylight).coerceIn(0f, 1f)
    } else 0f
    val locale = LocalConfiguration.current.locales[0]
    val formatter = DateTimeFormatter.ofPattern("h:mm a", locale)
    val phase = lunarPhase(Instant.now())
    val illumination = ((1.0 - cos(2.0 * PI * phase)) / 2.0 * 100.0).toInt()

    Column(
        modifier.fillMaxSize().background(colors.background).padding(horizontal = 22.dp)
            .padding(top = 26.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text("SKY & ASTRONOMY", style = MaterialTheme.typography.labelMedium, color = colors.primary)
            Text("Sun & Moon", style = MaterialTheme.typography.headlineLarge)
            Text(
                "Daylight and lunar conditions for ${state.selectedLocation.displayName}",
                style = MaterialTheme.typography.bodyMedium,
                color = colors.onSurfaceVariant
            )
        }
        Surface(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(topStart = 32.dp, topEnd = 32.dp, bottomEnd = 32.dp, bottomStart = 18.dp),
            color = colors.surfaceContainerHigh
        ) {
            Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("TODAY'S DAYLIGHT", style = MaterialTheme.typography.labelMedium, color = colors.onSurfaceVariant)
                SolarArc(progress, sunrise != null && sunset != null)
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    AstronomyTime("SUNRISE", sunrise?.format(formatter) ?: "—")
                    AstronomyTime("SUNSET", sunset?.format(formatter) ?: "—", end = true)
                }
                Surface(shape = RoundedCornerShape(16.dp), color = colors.secondaryContainer) {
                    Row(
                        Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 12.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Total daylight", color = colors.onSecondaryContainer)
                        Text(
                            daylight?.let { "${it / 60}h ${it % 60}m" } ?: "Unavailable",
                            style = MaterialTheme.typography.titleMedium,
                            color = colors.onSecondaryContainer
                        )
                    }
                }
            }
        }
        Surface(modifier = Modifier.fillMaxWidth(), shape = RoundedCornerShape(28.dp), color = colors.surface) {
            Row(
                Modifier.fillMaxWidth().padding(20.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(18.dp)
            ) {
                MoonGlyph(phase, Modifier.size(92.dp))
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                    Text("CURRENT MOON", style = MaterialTheme.typography.labelMedium, color = colors.onSurfaceVariant)
                    Text(lunarPhaseName(phase), style = MaterialTheme.typography.titleLarge)
                    Text("$illumination% illuminated", style = MaterialTheme.typography.bodyMedium, color = colors.primary)
                    Text("Offline lunar-cycle estimate", style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
                }
            }
        }
        Text(
            "Solar times are supplied by Open-Meteo. Lunar phase is an approximate cycle calculation, not an astronomical ephemeris.",
            style = MaterialTheme.typography.bodySmall,
            color = colors.onSurfaceVariant
        )
    }
}

@Composable
private fun SolarArc(progress: Float, active: Boolean) {
    val colors = MaterialTheme.colorScheme
    Canvas(Modifier.fillMaxWidth().height(112.dp)) {
        val stroke = 7.dp.toPx()
        val radius = (size.width / 2f - stroke).coerceAtMost(size.height - stroke)
        val arcSize = Size(radius * 2f, radius * 2f)
        val top = size.height - radius - stroke
        val left = (size.width - arcSize.width) / 2f
        drawArc(colors.outlineVariant, 180f, 180f, false, Offset(left, top), arcSize, style = Stroke(stroke, cap = StrokeCap.Round))
        if (active) {
            drawArc(colors.primary, 180f, 180f * progress, false, Offset(left, top), arcSize, style = Stroke(stroke, cap = StrokeCap.Round))
            val angle = PI.toFloat() * (1f + progress)
            val center = Offset(size.width / 2f, top + radius)
            val point = Offset(center.x + radius * cos(angle), center.y + radius * sin(angle))
            drawCircle(colors.primary.copy(alpha = 0.18f), 13.dp.toPx(), point)
            drawCircle(colors.primary, 6.dp.toPx(), point)
        }
    }
}

@Composable
private fun MoonGlyph(phase: Double, modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    val illumination = (1.0 - cos(2.0 * PI * phase)) / 2.0
    val waxing = phase < 0.5
    Canvas(modifier.background(colors.surfaceContainerHighest, CircleShape)) {
        val radius = size.minDimension / 2f - 10.dp.toPx()
        val offset = ((1.0 - illumination) * radius * 1.8).toFloat()
        val direction = if (waxing) -1f else 1f
        drawCircle(colors.onSurfaceVariant.copy(alpha = 0.18f), radius)
        drawCircle(colors.tertiary, radius, Offset(size.width / 2f + direction * offset, size.height / 2f))
    }
}

@Composable
private fun AstronomyTime(label: String, value: String, end: Boolean = false) {
    val colors = MaterialTheme.colorScheme
    Column(horizontalAlignment = if (end) Alignment.End else Alignment.Start) {
        Text(label, style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant)
        Text(value, style = MaterialTheme.typography.titleLarge)
    }
}

private fun parseSolarTime(value: String): LocalTime? =
    value.substringAfter('T').take(5).let { runCatching { LocalTime.parse(it) }.getOrNull() }

private fun lunarPhase(at: Instant): Double {
    val reference = Instant.parse("2000-01-06T18:14:00Z")
    val days = Duration.between(reference, at).toMillis() / 86_400_000.0
    val cycle = days / 29.530588853
    return cycle - floor(cycle)
}

private fun lunarPhaseName(phase: Double): String = when {
    phase < 0.035 || phase >= 0.965 -> "New moon"
    phase < 0.215 -> "Waxing crescent"
    phase < 0.285 -> "First quarter"
    phase < 0.465 -> "Waxing gibbous"
    phase < 0.535 -> "Full moon"
    phase < 0.715 -> "Waning gibbous"
    phase < 0.785 -> "Last quarter"
    else -> "Waning crescent"
}
