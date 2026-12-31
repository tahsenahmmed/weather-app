import AsyncStorage from '@react-native-async-storage/async-storage';
import type { WeatherSnapshot } from './weatherApi';

const CACHE_MAX_AGE_MS = 6 * 60 * 60 * 1000;

function cacheKey(latitude: number, longitude: number): string {
  return `atmos.weather.v1.${latitude.toFixed(3)}.${longitude.toFixed(3)}`;
}

export async function readWeatherCache(
  latitude: number,
  longitude: number,
): Promise<WeatherSnapshot | null> {
  try {
    const raw = await AsyncStorage.getItem(cacheKey(latitude, longitude));
    if (!raw) return null;
    const cached = JSON.parse(raw) as { savedAt?: number; snapshot?: WeatherSnapshot };
    if (
      typeof cached.savedAt !== 'number' ||
      !cached.snapshot ||
      Date.now() - cached.savedAt > CACHE_MAX_AGE_MS ||
      Date.now() < cached.savedAt
    ) {
      return null;
    }
    if (!cached.snapshot.current || !Array.isArray(cached.snapshot.hourly) ||
        !Array.isArray(cached.snapshot.daily)) {
      return null;
    }
    return cached.snapshot;
  } catch {
    return null;
  }
}

export async function writeWeatherCache(
  latitude: number,
  longitude: number,
  snapshot: WeatherSnapshot,
): Promise<void> {
  try {
    await AsyncStorage.setItem(
      cacheKey(latitude, longitude),
      JSON.stringify({ savedAt: Date.now(), snapshot }),
    );
  } catch {
    // A storage failure must not make the live forecast unusable.
  }
}
