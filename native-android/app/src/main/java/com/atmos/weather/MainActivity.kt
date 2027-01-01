package com.atmos.weather

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import com.atmos.weather.data.AppPreferencesStore
import com.atmos.weather.data.AtmosThemeMode
import com.atmos.weather.data.isDark
import com.atmos.weather.ui.AtmosApp
import com.atmos.weather.ui.theme.AtmosTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val preferences = remember { AppPreferencesStore(applicationContext) }
            var themeMode by remember { mutableStateOf(preferences.loadThemeMode()) }
            var reducedMotion by remember { mutableStateOf(preferences.loadReducedMotion()) }
            var hapticStrength by remember { mutableStateOf(preferences.loadHapticStrength()) }
            var hapticStrength by remember { mutableStateOf(preferences.loadHapticStrength()) }
            val darkTheme = themeMode.isDark(isSystemInDarkTheme())
            AtmosTheme(darkTheme = darkTheme) {
                AtmosApp(
                    themeMode = themeMode,
                    onThemeModeChange = { mode ->
                        preferences.saveThemeMode(mode)
                        themeMode = mode
                    },
                    hapticStrength = hapticStrength,
                    onHapticStrengthChange = { strength ->
                        preferences.saveHapticStrength(strength)
                        hapticStrength = strength
                    },
                    hapticStrength = hapticStrength,
                    onHapticStrengthChange = { strength ->
                        preferences.saveHapticStrength(strength)
                        hapticStrength = strength
                    },
                    reducedMotion = reducedMotion,
                    onReducedMotionChange = { enabled ->
                        preferences.saveReducedMotion(enabled)
                        reducedMotion = enabled
                    }
                )
            }
        }
    }
}
