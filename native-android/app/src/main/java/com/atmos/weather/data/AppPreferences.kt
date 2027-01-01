package com.atmos.weather.data

import android.content.Context

enum class AtmosThemeMode { SYSTEM, LIGHT, DARK }

enum class HapticStrength { OFF, NORMAL, STRONG }

enum class HapticPattern { NONE, CONFIRM, LONG_PRESS }

fun hapticPattern(strength: HapticStrength, strong: Boolean = false): HapticPattern =
    when {
        strength == HapticStrength.OFF -> HapticPattern.NONE
        strong || strength == HapticStrength.STRONG -> HapticPattern.LONG_PRESS
        else -> HapticPattern.CONFIRM
    }

fun shouldPlayHapticFeedback(strength: HapticStrength): Boolean =
    strength != HapticStrength.OFF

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

    fun loadHapticStrength(): HapticStrength =
        preferences.getString("haptic_strength", null)?.let {
            runCatching { HapticStrength.valueOf(it.uppercase(java.util.Locale.ROOT)) }.getOrNull()
        } ?: HapticStrength.STRONG

    fun saveHapticStrength(strength: HapticStrength) {
        preferences.edit()
            .putString("haptic_strength", strength.name.lowercase(java.util.Locale.ROOT))
            .apply()
    }
}

fun shouldAnimateWeatherEffects(reducedMotion: Boolean): Boolean = !reducedMotion
