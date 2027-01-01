package com.atmos.weather.data

data class HourlyForecastPoint(
    val sourceIndex: Int,
    val time: String,
    val temperature: Double?,
    val precipitationProbability: Int?,
    val weatherCode: Int?,
    val precipitation: Double?,
    val windSpeed: Double?,
    val humidity: Int?
)

/**
 * Returns a bounded, time-aligned forecast window beginning at the current
 * forecast hour. Optional series are read defensively because API arrays can
 * be shorter than the timestamp series.
 */
fun hourlyForecastPoints(
    weather: WeatherResponse,
    limit: Int = 24
): List<HourlyForecastPoint> {
    if (limit <= 0) return emptyList()
    val times = weather.hourly.time
    if (times.isEmpty()) return emptyList()
    val start = weather.current.time.takeIf { it.isNotBlank() }
        ?.let { current -> times.indexOfFirst { it >= current } }
        ?: 0
    if (start < 0) return emptyList()

    return (start until minOf(times.size, start + limit)).map { index ->
        HourlyForecastPoint(
            sourceIndex = index,
            time = times[index],
            temperature = weather.hourly.temperatures.getOrNull(index),
            precipitationProbability = weather.hourly.precipitationProbability.getOrNull(index)?.coerceIn(0, 100),
            weatherCode = weather.hourly.weatherCodes.getOrNull(index),
            precipitation = weather.hourly.precipitation?.getOrNull(index),
            windSpeed = weather.hourly.windSpeed?.getOrNull(index),
            humidity = weather.hourly.humidity?.getOrNull(index)
        )
    }
}
