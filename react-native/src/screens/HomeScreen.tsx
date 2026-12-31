import React, { useCallback, useEffect, useMemo, useState } from 'react';
import {
  ActivityIndicator,
  Pressable,
  RefreshControl,
  ScrollView,
  StatusBar,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { ForecastCard } from '../components/ForecastCard';
import { fetchWeather, describeWeather, type WeatherSnapshot } from '../data/weatherApi';
import { readWeatherCache, writeWeatherCache } from '../data/weatherCache';
import { resolveCurrentLocation, type WeatherLocation } from '../location/currentLocation';
import { selectionHaptic } from '../feedback/haptics';
import { getWeatherPalette } from '../theme/weatherPalette';

export function HomeScreen() {
  const [snapshot, setSnapshot] = useState<WeatherSnapshot | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [refreshing, setRefreshing] = useState(false);
  const [location, setLocation] = useState<WeatherLocation>({
    latitude: 23.8103,
    longitude: 90.4125,
    label: 'Dhaka',
  });
  const [dark, setDark] = useState(true);
  const [imperial, setImperial] = useState(false);

  const loadWeather = useCallback(async () => {
    setRefreshing(true);
    try {
      const result = await fetchWeather(location.latitude, location.longitude);
      await writeWeatherCache(location.latitude, location.longitude, result);
      setSnapshot(result);
      setError(null);
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Unable to load weather');
    } finally {
      setRefreshing(false);
    }
  }, [location]);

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
        if (active) {
          setSnapshot(result);
          setError(null);
        }
      } catch (reason) {
        if (active) {
          setError(reason instanceof Error ? reason.message : 'Unable to load weather');
        }
      }
    });
    return () => {
      active = false;
    };
  }, []);

  const weatherCode = snapshot?.current.weatherCode ?? 2;
  const isDay = snapshot?.current.isDay ?? true;
  const palette = useMemo(
    () => getWeatherPalette(weatherCode, isDay, dark),
    [weatherCode, isDay, dark],
  );
  const current = snapshot?.current;
  const condition = current ? describeWeather(current.weatherCode) : 'Loading conditions…';
  const nextHour = snapshot?.hourly[1] ?? snapshot?.hourly[0];
  const firstDay = snapshot?.daily[0];
  const formatTemperature = (value: number) =>
    `${Math.round(imperial ? value * 9 / 5 + 32 : value)}°${imperial ? 'F' : 'C'}`;
  const aqi = snapshot?.airQuality?.europeanAqi;
  const aqiLabel = aqi == null
    ? 'Unavailable'
    : aqi <= 20 ? 'Good' : aqi <= 40 ? 'Fair' : aqi <= 60 ? 'Moderate' : 'Poor';

  return (
    <View style={[styles.screen, { backgroundColor: palette.background }]}>
      <StatusBar
        barStyle={dark ? 'light-content' : 'dark-content'}
        backgroundColor={palette.background}
      />
      <ScrollView
        contentContainerStyle={styles.content}
        showsVerticalScrollIndicator={false}
        refreshControl={
          <RefreshControl
            refreshing={refreshing}
            onRefresh={loadWeather}
            tintColor={palette.accent}
            colors={[palette.accent]}
            progressBackgroundColor={palette.card}
          />
        }
      >
        <View style={styles.header}>
          <View style={styles.headerTop}>
            <Text style={[styles.eyebrow, { color: palette.muted }]}>ATMOS WEATHER</Text>
            <View style={styles.controls}>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Toggle temperature units"
                onPress={() => {
                  selectionHaptic();
                  setImperial(value => !value);
                }}
                style={({ pressed }) => [
                  styles.control,
                  { backgroundColor: palette.secondary, opacity: pressed ? 0.78 : 1 },
                ]}
              >
                <Text style={[styles.controlText, { color: palette.foreground }]}>
                  {imperial ? '°F' : '°C'}
                </Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Toggle light and dark theme"
                onPress={() => {
                  selectionHaptic();
                  setDark(value => !value);
                }}
                style={({ pressed }) => [
                  styles.control,
                  { backgroundColor: palette.secondary, opacity: pressed ? 0.78 : 1 },
                ]}
              >
                <Text style={[styles.controlText, { color: palette.foreground }]}>
                  {dark ? 'Dark' : 'Light'}
                </Text>
              </Pressable>
            </View>
          </View>
          <Text style={[styles.location, { color: palette.foreground }]}>{location.label}</Text>
          <Text style={[styles.condition, { color: palette.muted }]}>{condition}</Text>
        </View>

        <View style={[styles.hero, { backgroundColor: palette.card }]}>
          <View style={styles.heroTop}>
            <Text style={[styles.heroLabel, { color: palette.muted }]}>CURRENT WEATHER</Text>
            <View style={[styles.weatherDot, { backgroundColor: palette.accent }]} />
          </View>
          <Text style={[styles.temperature, { color: palette.foreground }]}>
            {current ? formatTemperature(current.temperature) : '--°'}
          </Text>
          <Text style={[styles.feelsLike, { color: palette.muted }]}>
            {current
              ? `Feels like ${formatTemperature(current.feelsLike)} · Humidity ${current.humidity}%`
              : 'Connecting to Open-Meteo…'}
          </Text>
          <View style={[styles.floatingBar, { backgroundColor: palette.accent }]}>
            <Text style={styles.floatingBarText}>{condition}</Text>
            <Text style={styles.floatingBarText}>
              {current ? formatTemperature(current.temperature) : '—'}
            </Text>
          </View>
        </View>

        {!snapshot && !error ? (
          <View style={styles.loading}>
            <ActivityIndicator color={palette.accent} />
            <Text style={[styles.loadingText, { color: palette.muted }]}>
              Fetching live forecast
            </Text>
          </View>
        ) : null}
        {error ? <Text style={styles.error}>{error}</Text> : null}

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>Your forecast</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>TODAY</Text>
        </View>

        <ForecastCard
          title="NEXT HOUR"
          value={nextHour ? formatTemperature(nextHour.temperature) : '—'}
          detail={nextHour ? `${nextHour.precipitationProbability}% chance of rain` : 'Hourly forecast'}
          color={palette.secondary}
          foreground={palette.foreground}
          muted={palette.muted}
        />
        <ForecastCard
          title="TODAY'S RANGE"
          value={firstDay
            ? `${formatTemperature(firstDay.maxTemperature)} / ${formatTemperature(firstDay.minTemperature)}`
            : '—'}
          detail="High / low temperature"
          color={palette.card}
          foreground={palette.foreground}
          muted={palette.muted}
        />
        <ForecastCard
          title="AIR QUALITY"
          value={aqiLabel}
          detail={aqi == null ? 'Air quality feed unavailable' : `European AQI · ${Math.round(aqi)}`}
          color={palette.tertiary}
          foreground={palette.foreground}
          muted={palette.muted}
        />
        <Text style={[styles.disclaimer, { color: palette.muted }]}>
          Live forecast · Open-Meteo · {location.label}
        </Text>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1 },
  content: { paddingHorizontal: 20, paddingTop: 24, paddingBottom: 48, gap: 14 },
  loading: { flexDirection: 'row', alignItems: 'center', gap: 10, paddingVertical: 8 },
  loadingText: { fontSize: 13, fontWeight: '600' },
  error: { color: '#FF8A80', fontSize: 13, fontWeight: '600', paddingVertical: 8 },
  header: { paddingTop: 12, paddingBottom: 10, gap: 5 },
  headerTop: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  controls: { flexDirection: 'row', gap: 8 },
  control: { minHeight: 34, paddingHorizontal: 12, borderRadius: 17, justifyContent: 'center' },
  controlText: { fontSize: 11, fontWeight: '800' },
  eyebrow: { fontSize: 11, fontWeight: '800', letterSpacing: 2 },
  location: { fontSize: 30, fontWeight: '800', letterSpacing: -1 },
  condition: { fontSize: 15, fontWeight: '500' },
  hero: { borderRadius: 32, padding: 22, minHeight: 280, overflow: 'hidden' },
  heroTop: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  heroLabel: { fontSize: 11, fontWeight: '800', letterSpacing: 1.4 },
  weatherDot: { width: 12, height: 12, borderRadius: 6 },
  temperature: { fontSize: 104, lineHeight: 116, fontWeight: '300', letterSpacing: -7, marginTop: 16 },
  feelsLike: { fontSize: 14, fontWeight: '500' },
  floatingBar: {
    marginTop: 24,
    minHeight: 50,
    borderRadius: 25,
    paddingHorizontal: 18,
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  floatingBarText: { color: '#101318', fontSize: 14, fontWeight: '800' },
  sectionHeading: { marginTop: 10, marginBottom: 2, flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  sectionTitle: { fontSize: 20, fontWeight: '800', letterSpacing: -0.4 },
  sectionHint: { fontSize: 11, fontWeight: '800', letterSpacing: 1.3 },
  disclaimer: { fontSize: 11, textAlign: 'center', marginTop: 10 },
});
