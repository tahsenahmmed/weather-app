import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { fetchWeather, type WeatherSnapshot } from '../data/weatherApi';
import { readWeatherCache, writeWeatherCache } from '../data/weatherCache';
import { DEFAULT_WEATHER_UNITS, type WeatherUnits } from '../data/weatherUnits';
import { resolveCurrentLocation, type WeatherLocation } from '../location/currentLocation';

type WeatherContextValue = {
  snapshot: WeatherSnapshot | null;
  error: string | null;
  refreshing: boolean;
  location: WeatherLocation;
  dark: boolean;
  units: WeatherUnits;
  loadWeather: () => Promise<void>;
  selectLocation: (location: WeatherLocation) => Promise<void>;
  toggleTheme: () => void;
  updateUnit: (key: keyof WeatherUnits) => void;
};

const WeatherContext = createContext<WeatherContextValue | null>(null);

export function WeatherProvider({ children }: { children: React.ReactNode }) {
  const [snapshot, setSnapshot] = useState<WeatherSnapshot | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [refreshing, setRefreshing] = useState(false);
  const [location, setLocation] = useState<WeatherLocation>({
    latitude: 23.8103, longitude: 90.4125, label: 'Dhaka',
  });
  const [dark, setDark] = useState(true);
  const [units, setUnits] = useState<WeatherUnits>(DEFAULT_WEATHER_UNITS);

  const loadForLocation = useCallback(async (target: WeatherLocation) => {
    setRefreshing(true);
    try {
      const result = await fetchWeather(target.latitude, target.longitude);
      await writeWeatherCache(target.latitude, target.longitude, result);
      setSnapshot(result);
      setError(null);
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Unable to load weather');
    } finally {
      setRefreshing(false);
    }
  }, []);

  const loadWeather = useCallback(() => loadForLocation(location), [loadForLocation, location]);

  const selectLocation = useCallback(async (selected: WeatherLocation) => {
    setLocation(selected);
    await loadForLocation(selected);
  }, [loadForLocation]);

  useEffect(() => {
    let active = true;
    resolveCurrentLocation().then(async resolved => {
      if (!active) return;
      setLocation(resolved);
      const cached = await readWeatherCache(resolved.latitude, resolved.longitude);
      if (active && cached) setSnapshot(cached);
      try {
        const result = await fetchWeather(resolved.latitude, resolved.longitude);
        await writeWeatherCache(resolved.latitude, resolved.longitude, result);
        if (active) { setSnapshot(result); setError(null); }
      } catch (reason) {
        if (active) setError(reason instanceof Error ? reason.message : 'Unable to load weather');
      }
    }).catch(reason => {
      if (active) setError(reason instanceof Error ? reason.message : 'Unable to resolve location');
    });
    return () => { active = false; };
  }, []);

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

  const value = useMemo(() => ({
    snapshot, error, refreshing, location, dark, units, loadWeather, selectLocation,
    toggleTheme: () => setDark(current => !current), updateUnit,
  }), [snapshot, error, refreshing, location, dark, units, loadWeather, selectLocation, updateUnit]);

  return <WeatherContext.Provider value={value}>{children}</WeatherContext.Provider>;
}

export function useWeather() {
  const value = useContext(WeatherContext);
  if (!value) throw new Error('useWeather must be used inside WeatherProvider');
  return value;
}
