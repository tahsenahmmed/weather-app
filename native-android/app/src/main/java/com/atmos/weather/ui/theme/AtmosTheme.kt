package com.atmos.weather.ui.theme

import androidx.compose.material3.ColorScheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.Color

data class AtmosPalette(
    val background: Color,
    val midBackground: Color,
    val surface: Color,
    val accent: Color,
    val muted: Color,
    val glow: Color,
    val foreground: Color
)

/**
 * Atmos uses a deliberately monochrome palette. Weather conditions affect the
 * information and motion, never the app's color identity.
 */
fun paletteForWeather(code: Int, isDay: Boolean, darkTheme: Boolean = true): AtmosPalette =
    if (darkTheme) {
        AtmosPalette(
            background = Color(0xFF101010),
            midBackground = Color(0xFF191919),
            surface = Color(0xFF242424),
            accent = Color(0xFFF2F2F2),
            muted = Color(0xFFAAAAAA),
            glow = Color(0xFF777777),
            foreground = Color(0xFFFAFAFA)
        )
    } else {
        AtmosPalette(
            background = Color(0xFFF7F7F7),
            midBackground = Color(0xFFEDEDED),
            surface = Color(0xFFFFFFFF),
            accent = Color(0xFF171717),
            muted = Color(0xFF666666),
            glow = Color(0xFF999999),
            foreground = Color(0xFF171717)
        )
    }

fun atmosColorScheme(palette: AtmosPalette, darkTheme: Boolean = true): ColorScheme =
    if (darkTheme) darkColorScheme(
        primary = palette.accent,
        onPrimary = palette.background,
        background = palette.background,
        onBackground = palette.foreground,
        surface = palette.surface,
        onSurface = palette.foreground,
        secondary = palette.muted,
        onSecondary = palette.background
    ) else lightColorScheme(
        primary = palette.accent,
        onPrimary = Color.White,
        background = palette.background,
        onBackground = palette.foreground,
        surface = palette.surface,
        onSurface = palette.foreground,
        secondary = palette.muted,
        onSecondary = Color.White
    )
