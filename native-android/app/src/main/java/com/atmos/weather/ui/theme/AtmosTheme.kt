package com.atmos.weather.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import androidx.compose.ui.unit.dp

// Atmos keeps a weather-led blue/teal accent while using Material 3 tonal roles.
// Surfaces remain opaque and high-contrast so weather data stays easy to scan.
private val NightScheme = darkColorScheme(
    primary = Color(0xFFB8D7E5),
    onPrimary = Color(0xFF18313B),
    primaryContainer = Color(0xFF355866),
    onPrimaryContainer = Color(0xFFD7EEF7),
    secondary = Color(0xFFB4CBD3),
    onSecondary = Color(0xFF20343B),
    secondaryContainer = Color(0xFF354B53),
    onSecondaryContainer = Color(0xFFD0E6ED),
    tertiary = Color(0xFFC7C2E8),
    onTertiary = Color(0xFF302D4B),
    background = Color(0xFF111D22),
    onBackground = Color(0xFFE5EEF0),
    surface = Color(0xFF1B292F),
    onSurface = Color(0xFFE5EEF0),
    surfaceVariant = Color(0xFF304149),
    onSurfaceVariant = Color(0xFFC0CFD4),
    outline = Color(0xFF899BA1),
    outlineVariant = Color(0xFF465A62),
    errorContainer = Color(0xFF5B3030),
    onErrorContainer = Color(0xFFFFDAD6)
)

private val DayScheme = lightColorScheme(
    primary = Color(0xFF426D7B),
    onPrimary = Color.White,
    primaryContainer = Color(0xFFC5E7F2),
    onPrimaryContainer = Color(0xFF071F27),
    secondary = Color(0xFF567F89),
    onSecondary = Color.White,
    secondaryContainer = Color(0xFFD9EAF0),
    onSecondaryContainer = Color(0xFF102F38),
    tertiary = Color(0xFF625B83),
    onTertiary = Color.White,
    background = Color(0xFFF4F7F7),
    onBackground = Color(0xFF172A30),
    surface = Color(0xFFFFFFFF),
    onSurface = Color(0xFF172A30),
    surfaceVariant = Color(0xFFE3ECEE),
    onSurfaceVariant = Color(0xFF465D64),
    outline = Color(0xFF71858C),
    outlineVariant = Color(0xFFC4D2D6),
    errorContainer = Color(0xFFFFDAD6),
    onErrorContainer = Color(0xFF410002)
)

// A clear type hierarchy gives current conditions a strong focal point while
// keeping supporting weather data compact and consistently legible.
private val AtmosTypography = androidx.compose.material3.Typography(
    displayLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Light, fontSize = 57.sp, lineHeight = 64.sp, letterSpacing = (-0.25).sp),
    displayMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Light, fontSize = 45.sp, lineHeight = 52.sp),
    displaySmall = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Normal, fontSize = 36.sp, lineHeight = 44.sp),
    headlineLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.SemiBold, fontSize = 32.sp, lineHeight = 40.sp),
    headlineMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.SemiBold, fontSize = 28.sp, lineHeight = 36.sp),
    headlineSmall = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Medium, fontSize = 24.sp, lineHeight = 32.sp),
    titleLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.SemiBold, fontSize = 22.sp, lineHeight = 28.sp),
    titleMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Medium, fontSize = 16.sp, lineHeight = 24.sp, letterSpacing = 0.15.sp),
    titleSmall = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Medium, fontSize = 14.sp, lineHeight = 20.sp, letterSpacing = 0.1.sp),
    bodyLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Normal, fontSize = 16.sp, lineHeight = 24.sp, letterSpacing = 0.5.sp),
    bodyMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Normal, fontSize = 14.sp, lineHeight = 20.sp, letterSpacing = 0.25.sp),
    bodySmall = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Normal, fontSize = 12.sp, lineHeight = 16.sp, letterSpacing = 0.4.sp),
    labelLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Medium, fontSize = 14.sp, lineHeight = 20.sp, letterSpacing = 0.1.sp),
    labelMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Medium, fontSize = 12.sp, lineHeight = 16.sp, letterSpacing = 0.5.sp),
    labelSmall = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Medium, fontSize = 11.sp, lineHeight = 16.sp, letterSpacing = 0.5.sp)
)

// A deliberately varied shape scale gives cards and controls a more expressive
// silhouette without introducing one-off decoration throughout the UI.
private val AtmosShapes = Shapes(
    extraSmall = RoundedCornerShape(8.dp),
    small = RoundedCornerShape(14.dp),
    medium = RoundedCornerShape(20.dp),
    large = RoundedCornerShape(28.dp),
    extraLarge = RoundedCornerShape(36.dp)
)

@Composable
fun AtmosTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    MaterialTheme(
        colorScheme = if (darkTheme) NightScheme else DayScheme,
        typography = AtmosTypography,
        shapes = AtmosShapes,
        content = content
    )
}
