package com.atmos.weather.data

import java.time.LocalDateTime
import java.time.format.DateTimeFormatter

data class PrecipitationSample(
    val time: String,
    val probability: Int,
    val weatherCode: Int
)

data class WeatherInsight(
    val headline: String,
    val detail: String,
    val precipitationProbability: Int?,
    val isSevere: Boolean,
    val isSnow: Boolean
)

data class WeatherInsights(
    val warning: String?,
    val alert: WeatherInsight,
    val nextHours: List<PrecipitationSample>,
    val peakProbability: Int,
    val firstLikelyRainTime: String?
)

fun buildWeatherInsights(weather: WeatherResponse): WeatherInsights {
    val current = weather.current
    val hourly = weather.hourly
    val samples = hourly.time.indices.mapNotNull { index ->
        val probability = hourly.precipitationProbability.getOrNull(index) ?: return@mapNotNull null
        val code = hourly.weatherCodes.getOrNull(index) ?: return@mapNotNull null
        PrecipitationSample(hourly.time[index], probability.coerceIn(0, 100), code)
    }.filter { it.time >= current.time }.take(24)

    val nextHours = samples.take(12)
    val peak = nextHours.maxOfOrNull { it.probability } ?: 0
    val firstRain = nextHours.firstOrNull { it.probability >= 30 }?.time
    val storm = samples.firstOrNull { it.weatherCode in 95..99 }
    val heavyRain = samples.firstOrNull { it.weatherCode in setOf(65, 67, 82) }
    val warning = when {
        storm != null -> "Thunderstorm possible · expected around ${formatHour(storm.time)}"
        heavyRain != null -> "Heavy rain possible · expected around ${formatHour(heavyRain.time)}"
        current.temperature >= 38.0 -> "Extreme heat conditions · current temperature ${current.temperature.toInt()}°"
        else -> null
    }

    val currentStorm = current.weatherCode >= 95
    val currentSnow = isSnowCode(current.weatherCode)
    val currentWet = current.weatherCode in 51..67 || current.weatherCode in 80..82
    val snowPeak = samples.filter { isSnowCode(it.weatherCode) }.maxOfOrNull { it.probability } ?: 0
    val headline = when {
        currentStorm -> "Thunderstorm conditions are active."
        currentSnow -> "Snow is being reported now."
        currentWet -> "Wet conditions are being reported now."
        snowPeak >= 60 -> "Snow is likely within the next few hours."
        snowPeak >= 30 -> "Snow may develop within the next few hours."
        peak >= 60 -> "Rain is likely within the next few hours."
        peak >= 30 -> "A chance of showers is developing."
        else -> "No significant precipitation is expected soon."
    }
    val first = samples.firstOrNull()
    val alert = WeatherInsight(
        headline = headline,
        detail = if (first == null) "Forecast precipitation data unavailable" else "Next-hour chance: ${first.probability}%",
        precipitationProbability = first?.probability,
        isSevere = currentStorm || peak >= 60,
        isSnow = currentSnow || snowPeak >= 30
    )
    return WeatherInsights(warning, alert, nextHours, peak, firstRain)
}

private fun isSnowCode(code: Int): Boolean =
    code in 71..77 || code == 85 || code == 86

private fun formatHour(value: String): String = runCatching {
    LocalDateTime.parse(value).format(DateTimeFormatter.ofPattern("h a", java.util.Locale.US))
}.getOrDefault(value.substringAfter('T', value))
