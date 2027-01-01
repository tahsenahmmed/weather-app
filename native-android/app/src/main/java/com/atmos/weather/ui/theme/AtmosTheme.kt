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
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val LightColors = lightColorScheme(
    primary = Color(0xFF315D6B), onPrimary = Color.White,
    primaryContainer = Color(0xFFD3E8EF), onPrimaryContainer = Color(0xFF102F38),
    secondary = Color(0xFF526B73), onSecondary = Color.White,
    secondaryContainer = Color(0xFFDCE8EB), onSecondaryContainer = Color(0xFF1B333A),
    tertiary = Color(0xFF625C82), onTertiary = Color.White,
    background = Color(0xFFF3F6F6), onBackground = Color(0xFF172A30),
    surface = Color(0xFFF9FBFB), onSurface = Color(0xFF172A30),
    surfaceVariant = Color(0xFFE3ECEE), onSurfaceVariant = Color(0xFF465D64)
)

private val DarkColors = darkColorScheme(
    primary = Color(0xFFB7D9E3), onPrimary = Color(0xFF18323B),
    primaryContainer = Color(0xFF355966), onPrimaryContainer = Color(0xFFD4EDF4),
    secondary = Color(0xFFB9CDD2), onSecondary = Color(0xFF20353B),
    secondaryContainer = Color(0xFF354B52), onSecondaryContainer = Color(0xFFD5E8EC),
    background = Color(0xFF111D22), onBackground = Color(0xFFE5EEF0),
    surface = Color(0xFF1B292F), onSurface = Color(0xFFE5EEF0),
    surfaceVariant = Color(0xFF304149), onSurfaceVariant = Color(0xFFC0CFD4)
)

private val AtmosShapes = Shapes(
    extraSmall = RoundedCornerShape(10.dp),
    small = RoundedCornerShape(16.dp),
    medium = RoundedCornerShape(22.dp),
    large = RoundedCornerShape(30.dp),
    extraLarge = RoundedCornerShape(38.dp)
)

private val AtmosTypography = androidx.compose.material3.Typography(
    displayLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Light, fontSize = 64.sp, lineHeight = 72.sp, letterSpacing = (-1.5).sp),
    displayMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Light, fontSize = 48.sp, lineHeight = 56.sp),
    headlineLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.SemiBold, fontSize = 32.sp, lineHeight = 40.sp),
    headlineMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.SemiBold, fontSize = 28.sp, lineHeight = 36.sp),
    titleLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.SemiBold, fontSize = 22.sp, lineHeight = 28.sp),
    titleMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Medium, fontSize = 16.sp, lineHeight = 24.sp),
    bodyLarge = TextStyle(fontFamily = FontFamily.SansSerif, fontSize = 16.sp, lineHeight = 24.sp),
    bodyMedium = TextStyle(fontFamily = FontFamily.SansSerif, fontSize = 14.sp, lineHeight = 20.sp)
)

@Composable
fun AtmosTheme(darkTheme: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = if (darkTheme) DarkColors else LightColors,
        typography = AtmosTypography,
        shapes = AtmosShapes,
        content = content
    )
}
