package com.atmos.weather.data

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AppPreferencesTest {
    @Test
    fun systemThemeFollowsDeviceSetting() {
        assertTrue(AtmosThemeMode.SYSTEM.isDark(systemDark = true))
        assertFalse(AtmosThemeMode.SYSTEM.isDark(systemDark = false))
    }

    @Test
    fun reducedMotionDisablesContinuousWeatherPulse() {
        assertFalse(shouldAnimateWeatherEffects(reducedMotion = true))
        assertTrue(shouldAnimateWeatherEffects(reducedMotion = false))
    }

    @Test
    fun hapticsAreEnabledByDefaultAndCanBeDisabled() {
        assertTrue(shouldPlayHapticFeedback(HapticStrength.STRONG))
        assertTrue(shouldPlayHapticFeedback(HapticStrength.NORMAL))
        assertFalse(shouldPlayHapticFeedback(HapticStrength.OFF))
    }

    @Test
    fun explicitThemeOverridesDeviceSetting() {
        assertFalse(AtmosThemeMode.LIGHT.isDark(systemDark = true))
        assertTrue(AtmosThemeMode.DARK.isDark(systemDark = false))
    }
}
