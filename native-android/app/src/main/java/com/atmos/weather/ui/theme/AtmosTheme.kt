package com.atmos.weather.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val NightScheme = darkColorScheme(
    primary = Color(0xFFB8D7E5),
    onPrimary = Color(0xFF18313B),
    secondary = Color(0xFF9ABCC8),
    onSecondary = Color(0xFF1B333C),
    background = Color(0xFF182329),
    onBackground = Color(0xFFE7EFF1),
    surface = Color(0xFF24333A),
    onSurface = Color(0xFFE7EFF1),
    surfaceVariant = Color(0xFF304149),
    onSurfaceVariant = Color(0xFFC0CFD4)
)

private val DayScheme = lightColorScheme(
    primary = Color(0xFF426D7B),
    onPrimary = Color.White,
    secondary = Color(0xFF567F89),
    background = Color(0xFFE8F0F1),
    onBackground = Color(0xFF1C2D33),
    surface = Color(0xFFF5F8F7),
    onSurface = Color(0xFF1C2D33),
    surfaceVariant = Color(0xFFDCE7E8),
    onSurfaceVariant = Color(0xFF52666D)
)

@Composable
fun AtmosTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    MaterialTheme(
        colorScheme = if (darkTheme) NightScheme else DayScheme,
        typography = MaterialTheme.typography,
        content = content
    )
}
