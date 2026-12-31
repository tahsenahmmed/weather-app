import React from 'react';
import { useNavigation } from '@react-navigation/native';
import { ForecastDetailScreen } from '../screens/ForecastDetailScreen';
import { SettingsScreen } from '../screens/SettingsScreen';
import { SunMoonScreen } from '../screens/SunMoonScreen';
import { useWeather } from '../state/WeatherProvider';
import { getWeatherPalette } from '../theme/weatherPalette';

function useWeatherPalette() {
  const { snapshot, dark } = useWeather();
  return getWeatherPalette(snapshot?.current.weatherCode ?? 2, snapshot?.current.isDay ?? true, dark);
}

export function SettingsRoute() {
  const navigation = useNavigation<any>();
  const { gpsLocation, dark, units, toggleTheme, updateUnit, selectLocation, refreshCurrentLocation } = useWeather();
  const palette = useWeatherPalette();
  return (
    <SettingsScreen
      dark={dark}
      units={units}
      accent={palette.accent}
      foreground={palette.foreground}
      muted={palette.muted}
      card={palette.card}
      secondary={palette.secondary}
      currentLocation={gpsLocation}
      onBack={() => navigation.goBack()}
      onUseCurrentLocation={() => {
        navigation.goBack();
        void refreshCurrentLocation();
      }}
      onThemeChange={toggleTheme}
      onUnitChange={updateUnit}
      onSelectLocation={selected => {
        navigation.goBack();
        void selectLocation(selected);
      }}
    />
  );
}

export function SunMoonRoute() {
  const navigation = useNavigation<any>();
  const { snapshot, dark } = useWeather();
  const palette = useWeatherPalette();
  return (
    <SunMoonScreen
      days={snapshot?.daily ?? []}
      dark={dark}
      accent={palette.accent}
      foreground={palette.foreground}
      muted={palette.muted}
      onBack={() => navigation.navigate('Home')}
    />
  );
}

export function ForecastDetailsRoute() {
  const navigation = useNavigation<any>();
  const { snapshot, location, dark, units } = useWeather();
  const palette = useWeatherPalette();
  return (
    <ForecastDetailScreen
      snapshot={snapshot}
      dark={dark}
      units={units}
      accent={palette.accent}
      foreground={palette.foreground}
      muted={palette.muted}
      card={palette.card}
      secondary={palette.secondary}
      location={location.label}
      onBack={() => navigation.goBack()}
    />
  );
}
