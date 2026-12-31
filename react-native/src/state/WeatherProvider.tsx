import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { fetchWeather, type WeatherSnapshot } from '../data/weatherApi';
import { readWeatherCache, writeWeatherCache } from '../data/weatherCache';
import { DEFAULT_WEATHER_UNITS, type WeatherUnits } from '../data/weatherUnits';
import { resolveCurrentLocation, type WeatherLocation } from '../location/currentLocation';

type WeatherDataValue = {
  snapshot: WeatherSnapshot | null;
  error: string | null;
  refreshing: boolean;
  location: WeatherLocation;
  gpsLocation: WeatherLocation;
  loadWeather: () => Promise<void>;
  selectLocation: (location: WeatherLocation) => Promise<void>;
  refreshCurrentLocation: () => Promise<void>;
};

type WeatherPreferencesValue = {
  dark: boolean;
  units: WeatherUnits;
  toggleTheme: () => void;
  updateUnit: (key: keyof WeatherUnits) => void;
};

const WeatherDataContext = createContext<WeatherDataValue | null>(null);
const WeatherPreferencesContext = createContext<WeatherPreferencesValue | null>(null);

export function WeatherProvider({ children }: { children: React.ReactNode }) {
  const [snapshot, setSnapshot] = useState<WeatherSnapshot | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [refreshing, setRefreshing] = useState(false);
  const [location, setLocation] = useState<WeatherLocation>({
    latitude: 23.8103, longitude: 90.4125, label: 'Dhaka',
  });
  const [gpsLocation, setGpsLocation] = useState<WeatherLocation>({
    latitude: 23.8103, longitude: 90.4125, label: 'Dhaka',
  });
  const [dark, setDark] = useState(true);
  const [units, setUnits] = useState<WeatherUnits>(DEFAULT_WEATHER_UNITS);
  const requestSequence = useRef(0);

  const loadForLocation = useCallback(async (target: WeatherLocation, clearPrevious = false) => {
    const requestId = ++requestSequence.current;
    if (clearPrevious) setSnapshot(null);
    setRefreshing(true);
    setError(null);
    try {
      const result = await fetchWeather(target.latitude, target.longitude);
      await writeWeatherCache(target.latitude, target.longitude, result);
      if (requestId !== requestSequence.current) return;
      setSnapshot(result);
      setError(null);
    } catch (reason) {
      if (requestId !== requestSequence.current) return;
      setError(reason instanceof Error ? reason.message : 'Unable to load weather');
    } finally {
      if (requestId === requestSequence.current) setRefreshing(false);
    }
  }, []);

  const loadWeather = useCallback(() => loadForLocation(location), [loadForLocation, location]);

  const selectLocation = useCallback(async (selected: WeatherLocation) => {
    setLocation(selected);
    await loadForLocation(selected, true);
  }, [loadForLocation]);

  const refreshCurrentLocation = useCallback(async () => {
    const refreshId = ++requestSequence.current;
    const resolved = await resolveCurrentLocation();
    if (refreshId !== requestSequence.current) return;
    setGpsLocation(resolved);
    setLocation(resolved);
    await loadForLocation(resolved, true);
  }, [loadForLocation]);

  useEffect(() => {
    let active = true;
    const startupId = ++requestSequence.current;
    resolveCurrentLocation().then(async resolved => {
      if (!active) return;
      setGpsLocation(resolved);
      setLocation(resolved);
      const cached = await readWeatherCache(resolved.latitude, resolved.longitude);
      if (!active || startupId !== requestSequence.current) return;
      if (cached) setSnapshot(cached);
      await loadForLocation(resolved);
    }).catch(reason => {
      if (active) setError(reason instanceof Error ? reason.message : 'Unable to resolve location');
    });
    return () => {
      active = false;
      requestSequence.current += 1;
    };
  }, [loadForLocation]);

  useEffect(() => {
    let active = true;
    AsyncStorage.getItem('atmos.weather-units.v1').then(raw => {
      if (!active || !raw) return;
      try {
        const parsed = JSON.parse(raw) as Partial<WeatherUnits>;
        setUnits({
          temperature: parsed.temperature === 'fahrenheit' ? 'fahrenheit' : 'celsius',
          wind: parsed.wind === 'mph' || parsed.wind === 'ms' ? parsed.wind : 'kmh',
          pressure: parsed.pressure === 'inhg' ? 'inhg' : 'hpa',
          precipitation: parsed.precipitation === 'inch' ? 'inch' : 'mm',
        });
      } catch { /* Keep defaults when stored preferences are invalid. */ }
    }).catch(() => undefined);
    return () => { active = false; };
  }, []);

  const toggleTheme = useCallback(() => setDark(current => !current), []);
  const updateUnit = useCallback((key: keyof WeatherUnits) => {
    setUnits(previous => {
      const next: WeatherUnits = {
        ...previous,
        [key]: key === 'temperature'
          ? previous.temperature === 'celsius' ? 'fahrenheit' : 'celsius'
          : key === 'wind'
            ? previous.wind === 'kmh' ? 'mph' : previous.wind === 'mph' ? 'ms' : 'kmh'
            : key === 'pressure'
              ? previous.pressure === 'hpa' ? 'inhg' : 'hpa'
              : previous.precipitation === 'mm' ? 'inch' : 'mm',
      };
      void AsyncStorage.setItem('atmos.weather-units.v1', JSON.stringify(next)).catch(() => undefined);
      return next;
    });
  }, []);

  const weatherData = useMemo(() => ({
    snapshot, error, refreshing, location, gpsLocation, loadWeather, selectLocation, refreshCurrentLocation,
  }), [snapshot, error, refreshing, location, gpsLocation, loadWeather, selectLocation, refreshCurrentLocation]);
  const preferences = useMemo(() => ({
    dark, units, toggleTheme, updateUnit,
  }), [dark, units, toggleTheme, updateUnit]);

  return (
    <WeatherDataContext.Provider value={weatherData}>
      <WeatherPreferencesContext.Provider value={preferences}>
        {children}
      </WeatherPreferencesContext.Provider>
    </WeatherDataContext.Provider>
  );
}

export function useWeatherData() {
  const value = useContext(WeatherDataContext);
  if (!value) throw new Error('useWeatherData must be used inside WeatherProvider');
  return value;
}

export function useWeatherPreferences() {
  const value = useContext(WeatherPreferencesContext);
  if (!value) throw new Error('useWeatherPreferences must be used inside WeatherProvider');
  return value;
}

export function useWeather() {
  return { ...useWeatherData(), ...useWeatherPreferences() };
}
