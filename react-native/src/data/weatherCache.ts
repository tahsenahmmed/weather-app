import AsyncStorage from '@react-native-async-storage/async-storage';
import type { WeatherSnapshot } from './weatherApi';

export const WEATHER_CACHE_STALE_AFTER_MS = 60 * 60 * 1000;

export type WeatherCacheEntry = {
  snapshot: WeatherSnapshot;
  savedAt: number;
  ageMs: number;
  isStale: boolean;
};

function cacheKey(latitude: number, longitude: number): string {
  return `atmos.weather.v1.${latitude.toFixed(3)}.${longitude.toFixed(3)}`;
}

export async function readWeatherCacheEntry(
  latitude: number,
  longitude: number,
): Promise<WeatherCacheEntry | null> {
  try {
    const raw = await AsyncStorage.getItem(cacheKey(latitude, longitude));
    if (!raw) return null;
    const cached = JSON.parse(raw) as { savedAt?: number; snapshot?: WeatherSnapshot };
    const now = Date.now();
    if (typeof cached.savedAt !== 'number' || cached.savedAt > now ||
        !cached.snapshot?.current || !Array.isArray(cached.snapshot.hourly) ||
        !Array.isArray(cached.snapshot.daily)) return null;
    const ageMs = Math.max(0, now - cached.savedAt);
    return {
      snapshot: cached.snapshot,
      savedAt: cached.savedAt,
      ageMs,
      isStale: ageMs > WEATHER_CACHE_STALE_AFTER_MS,
    };
  } catch {
    return null;
  }
}

// Kept for callers that only need the cached forecast payload.
export async function readWeatherCache(
  latitude: number,
  longitude: number,
): Promise<WeatherSnapshot | null> {
  return (await readWeatherCacheEntry(latitude, longitude))?.snapshot ?? null;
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
