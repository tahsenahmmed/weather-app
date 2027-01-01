package com.atmos.weather.ui.theme

import androidx.compose.material3.ColorScheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.ui.graphics.Color

data class AtmosPalette(
    val background: Color,
    val midBackground: Color,
    val surface: Color,
    val accent: Color,
    val muted: Color,
    val glow: Color
)

fun paletteForWeather(code: Int, isDay: Boolean): AtmosPalette {
    val night = !isDay
    return when (code) {
        0, 1 -> if (night) AtmosPalette(Color(0xFF101827), Color(0xFF18283B), Color(0xFF25364B), Color(0xFFC6D9FF), Color(0xFFB5C3D8), Color(0xFF425B88))
            else AtmosPalette(Color(0xFF172B43), Color(0xFF29496A), Color(0xFF355978), Color(0xFFFFD28A), Color(0xFFD0DDED), Color(0xFFB77D45))
        2, 3, 45, 48 -> AtmosPalette(Color(0xFF17232F), Color(0xFF263847), Color(0xFF344958), Color(0xFFBBD7E8), Color(0xFFC0CDD7), Color(0xFF63849A))
        in 95..99 -> AtmosPalette(Color(0xFF15172D), Color(0xFF29294A), Color(0xFF38395C), Color(0xFFD0C7FF), Color(0xFFC5C3D8), Color(0xFF7771C2))
        in 51..67, in 80..82 -> AtmosPalette(Color(0xFF101F2D), Color(0xFF1C3548), Color(0xFF29475B), Color(0xFF9DD7F2), Color(0xFFB9CEDB), Color(0xFF4B9BC0))
        else -> AtmosPalette(Color(0xFF17232F), Color(0xFF263847), Color(0xFF344958), Color(0xFFBBD7E8), Color(0xFFC0CDD7), Color(0xFF63849A))
    }
}

fun atmosColorScheme(palette: AtmosPalette): ColorScheme = darkColorScheme(
    primary = palette.accent,
    onPrimary = palette.background,
    background = palette.background,
    onBackground = Color(0xFFF7F9FC),
    surface = palette.surface,
    onSurface = Color(0xFFF7F9FC),
    secondary = palette.muted,
    onSecondary = palette.background
)
