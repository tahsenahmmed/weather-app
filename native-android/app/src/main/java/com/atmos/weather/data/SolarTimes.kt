package com.atmos.weather.data

fun daylightDuration(sunrise: String, sunset: String): String {
    fun minutes(value: String): Int {
        val parts = value.split(":")
        val hour = parts.getOrNull(0)?.toIntOrNull() ?: return 0
        val minute = parts.getOrNull(1)?.toIntOrNull() ?: return 0
        return hour * 60 + minute
    }
    val duration = (minutes(sunset) - minutes(sunrise)).coerceAtLeast(0)
    return "${duration / 60}h ${duration % 60}m"
}

fun uvCategory(index: Double): String = when {
    index < 3 -> "Low"
    index < 6 -> "Moderate"
    index < 8 -> "High"
    index < 11 -> "Very high"
    else -> "Extreme"
}
