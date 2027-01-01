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

private fun palette(
    background: Long,
    middle: Long,
    surface: Long,
    accent: Long,
    muted: Long,
    glow: Long
) = AtmosPalette(
    Color(background), Color(middle), Color(surface),
    Color(accent), Color(muted), Color(glow), Color(0xFFF7F9FC)
)

private fun blend(from: Color, to: Color, amount: Float) =
    Color(
        red = from.red + (to.red - from.red) * amount,
        green = from.green + (to.green - from.green) * amount,
        blue = from.blue + (to.blue - from.blue) * amount,
        alpha = 1f
    )

/** Weather hue is selected by condition; contrast is then adapted to the system theme. */
fun paletteForWeather(code: Int, isDay: Boolean, darkTheme: Boolean = true): AtmosPalette {
    val night = !isDay
    val weatherPalette = when {
        code == 0 || code == 1 -> if (night) {
            palette(0xFF0B1425, 0xFF15243B, 0xFF21334D, 0xFFC7D8FF, 0xFFAABBD4, 0xFF536FA8)
        } else {
            palette(0xFF172B43, 0xFF29496A, 0xFF355978, 0xFFFFD28A, 0xFFD0DDED, 0xFFB77D45)
        }
        code == 2 || code == 3 -> if (night) {
            palette(0xFF111B2A, 0xFF202F43, 0xFF2B3D52, 0xFFB9CDE4, 0xFFAAB8C9, 0xFF607D9C)
        } else {
            palette(0xFF263746, 0xFF3B5365, 0xFF486477, 0xFFE1D6B9, 0xFFD0D9E0, 0xFF8BA9B9)
        }
        code == 45 || code == 48 -> if (night) {
            palette(0xFF151D29, 0xFF273442, 0xFF344452, 0xFFC0CCD5, 0xFFAAB6C0, 0xFF718795)
        } else {
            palette(0xFF344653, 0xFF4A606D, 0xFF586F7C, 0xFFE1E7E8, 0xFFD1DADD, 0xFF9BB0B8)
        }
        code in 51..57 -> if (night) {
            palette(0xFF0D1D2B, 0xFF183246, 0xFF234257, 0xFF9ED8F2, 0xFFB3C9D8, 0xFF397FA3)
        } else {
            palette(0xFF18384B, 0xFF28566B, 0xFF32677C, 0xFFB6E7F8, 0xFFD0E0E8, 0xFF5BAAC5)
        }
        code in 61..67 || code in 80..82 -> if (night) {
            palette(0xFF0A1928, 0xFF142D42, 0xFF1E3C52, 0xFF91CFF0, 0xFFAFC5D4, 0xFF347DA5)
        } else {
            palette(0xFF123247, 0xFF1E4B63, 0xFF285C73, 0xFFB4E4F6, 0xFFD0E0E8, 0xFF4E9DBD)
        }
        code in 71..77 || code in 85..86 -> if (night) {
            palette(0xFF101D31, 0xFF1C304B, 0xFF293F5C, 0xFFD5E7FF, 0xFFB8C9DF, 0xFF789AC8)
        } else {
            palette(0xFF314B63, 0xFF496985, 0xFF587995, 0xFFF0F6FF, 0xFFD9E5F0, 0xFFA8C8E8)
        }
        code in 95..99 -> if (night) {
            palette(0xFF111326, 0xFF22243F, 0xFF303354, 0xFFD2C8FF, 0xFFC1BED8, 0xFF7772C6)
        } else {
            palette(0xFF20243A, 0xFF343B5A, 0xFF41496B, 0xFFE0D5FF, 0xFFD0CDE0, 0xFF8B83D1)
        }
        else -> if (night) {
            palette(0xFF111B2A, 0xFF202F43, 0xFF2B3D52, 0xFFB9CDE4, 0xFFAAB8C9, 0xFF607D9C)
        } else {
            palette(0xFF263746, 0xFF3B5365, 0xFF486477, 0xFFE1D6B9, 0xFFD0D9E0, 0xFF8BA9B9)
        }
    }
    if (darkTheme) return weatherPalette

    // Soft tinted daylight surfaces retain each weather family's hue without sacrificing legibility.
    val paper = Color(0xFFF5F7FA)
    val lightBackground = blend(paper, weatherPalette.background, 0.10f)
    val lightMiddle = blend(paper, weatherPalette.midBackground, 0.16f)
    val lightSurface = blend(paper, weatherPalette.surface, 0.20f)
    val lightAccent = blend(weatherPalette.accent, weatherPalette.background, 0.22f)
    return weatherPalette.copy(
        background = lightBackground,
        midBackground = lightMiddle,
        surface = lightSurface,
        accent = lightAccent,
        muted = Color(0xFF536273),
        glow = blend(paper, weatherPalette.glow, 0.28f),
        foreground = Color(0xFF17212D)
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
