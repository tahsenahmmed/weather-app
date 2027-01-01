package com.atmos.weather.data

import android.content.Context

enum class AtmosThemeMode { SYSTEM, LIGHT, DARK }

fun AtmosThemeMode.isDark(systemDark: Boolean): Boolean = when (this) {
    AtmosThemeMode.SYSTEM -> systemDark
    AtmosThemeMode.LIGHT -> false
    AtmosThemeMode.DARK -> true
}

class AppPreferencesStore(context: Context) {
    private val preferences = context.getSharedPreferences("atmos_app_preferences", Context.MODE_PRIVATE)

    fun loadThemeMode(): AtmosThemeMode =
        preferences.getString("theme_mode", null)?.let {
            runCatching { AtmosThemeMode.valueOf(it) }.getOrNull()
        } ?: AtmosThemeMode.SYSTEM

    fun saveThemeMode(mode: AtmosThemeMode) {
        preferences.edit().putString("theme_mode", mode.name).apply()
    }

    fun loadReducedMotion(): Boolean =
        preferences.getBoolean("reduced_motion", false)

    fun saveReducedMotion(enabled: Boolean) {
        preferences.edit().putBoolean("reduced_motion", enabled).apply()
    }
}

fun shouldAnimateWeatherEffects(reducedMotion: Boolean): Boolean = !reducedMotion
