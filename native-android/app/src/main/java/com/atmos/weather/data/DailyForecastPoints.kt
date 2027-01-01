package com.atmos.weather.data

/**
 * A safely aligned day from the seven-day forecast. Optional API series may be shorter
 * than the date series, so missing values remain null instead of shifting day alignment.
 */
data class DailyForecastPoint(
    val date: String,
    val weatherCode: Int?,
    val maxTemperature: Double?,
    val minTemperature: Double?,
    val apparentMaxTemperature: Double?,
    val apparentMinTemperature: Double?,
    val precipitationProbability: Int?,
    val precipitationSum: Double?,
    val uvIndexMax: Double?,
    val maxWindSpeed: Double?,
    val maxWindGusts: Double?,
    val sunrise: String?,
    val sunset: String?
)

fun dailyForecastPoints(weather: WeatherResponse, limit: Int = 7): List<DailyForecastPoint> {
    if (limit <= 0) return emptyList()
    val daily = weather.daily
    return daily.time.take(limit).mapIndexed { index, date ->
        DailyForecastPoint(
            date = date,
            weatherCode = daily.weatherCodes.getOrNull(index),
            maxTemperature = daily.maxTemperatures.getOrNull(index),
            minTemperature = daily.minTemperatures.getOrNull(index),
            apparentMaxTemperature = daily.apparentMaxTemperatures?.getOrNull(index),
            apparentMinTemperature = daily.apparentMinTemperatures?.getOrNull(index),
            precipitationProbability = daily.precipitationProbability.getOrNull(index)?.coerceIn(0, 100),
            precipitationSum = daily.precipitationSum?.getOrNull(index),
            uvIndexMax = daily.uvIndexMax?.getOrNull(index),
            maxWindSpeed = daily.maxWindSpeed?.getOrNull(index),
            maxWindGusts = daily.maxWindGusts?.getOrNull(index),
            sunrise = daily.sunrise.getOrNull(index),
            sunset = daily.sunset.getOrNull(index)
        )
    }
}
