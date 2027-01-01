package com.atmos.weather.data

import android.content.Context
import java.util.Locale
import kotlin.math.roundToInt

enum class TemperatureUnit { CELSIUS, FAHRENHEIT }
enum class WindUnit { KILOMETERS_PER_HOUR, MILES_PER_HOUR }
enum class PressureUnit { HECTOPASCAL, INCHES_OF_MERCURY }
enum class VisibilityUnit { KILOMETERS, MILES }

data class WeatherUnitPreferences(
    val temperature: TemperatureUnit = TemperatureUnit.CELSIUS,
    val wind: WindUnit = WindUnit.KILOMETERS_PER_HOUR,
    val pressure: PressureUnit = PressureUnit.HECTOPASCAL,
    val visibility: VisibilityUnit = VisibilityUnit.KILOMETERS
)

class WeatherUnitStore(context: Context) {
    private val preferences = context.getSharedPreferences("atmos_weather_units", Context.MODE_PRIVATE)

    fun load(): WeatherUnitPreferences = WeatherUnitPreferences(
        temperature = enumValue(preferences.getString("temperature", null), TemperatureUnit.CELSIUS),
        wind = enumValue(preferences.getString("wind", null), WindUnit.KILOMETERS_PER_HOUR),
        pressure = enumValue(preferences.getString("pressure", null), PressureUnit.HECTOPASCAL),
        visibility = enumValue(preferences.getString("visibility", null), VisibilityUnit.KILOMETERS)
    )

    fun save(units: WeatherUnitPreferences) {
        preferences.edit()
            .putString("temperature", units.temperature.name)
            .putString("wind", units.wind.name)
            .putString("pressure", units.pressure.name)
            .putString("visibility", units.visibility.name)
            .apply()
    }

    private inline fun <reified T : Enum<T>> enumValue(value: String?, fallback: T): T =
        value?.let { runCatching { enumValueOf<T>(it) }.getOrNull() } ?: fallback
}

fun formatTemperature(celsius: Double, unit: TemperatureUnit): String {
    val value = if (unit == TemperatureUnit.FAHRENHEIT) celsius * 9.0 / 5.0 + 32.0 else celsius
    return "${value.roundToInt()}°${if (unit == TemperatureUnit.FAHRENHEIT) "F" else "C"}"
}

fun formatWindSpeed(kilometersPerHour: Double, unit: WindUnit): String {
    val value = if (unit == WindUnit.MILES_PER_HOUR) kilometersPerHour / 1.609344 else kilometersPerHour
    val suffix = if (unit == WindUnit.MILES_PER_HOUR) "mph" else "km/h"
    return "${value.roundToInt()} $suffix"
}

fun formatPressure(hectopascals: Double, unit: PressureUnit): String {
    val value = if (unit == PressureUnit.INCHES_OF_MERCURY) hectopascals * 0.0295299830714 else hectopascals
    val formatted = if (unit == PressureUnit.INCHES_OF_MERCURY) String.format(Locale.getDefault(), "%.2f", value) else value.roundToInt().toString()
    return if (unit == PressureUnit.INCHES_OF_MERCURY) "$formatted inHg" else "$formatted hPa"
}

fun formatVisibility(meters: Double, unit: VisibilityUnit): String {
    val value = if (unit == VisibilityUnit.MILES) meters / 1609.344 else meters / 1000.0
    val suffix = if (unit == VisibilityUnit.MILES) "mi" else "km"
    return "${value.roundToInt()} $suffix"
}
