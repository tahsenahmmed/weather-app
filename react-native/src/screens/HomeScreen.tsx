import React, { useCallback, useEffect, useMemo, useState } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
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
import { SunMoonScreen } from './SunMoonScreen';
import { SettingsScreen } from './SettingsScreen';
import { ForecastDetailScreen } from './ForecastDetailScreen';
import { fetchWeather, describeWeather, type WeatherSnapshot } from '../data/weatherApi';
import { readWeatherCache, writeWeatherCache } from '../data/weatherCache';
import { resolveCurrentLocation, type WeatherLocation } from '../location/currentLocation';
import { selectionHaptic } from '../feedback/haptics';
import { getWeatherPalette } from '../theme/weatherPalette';
import { DEFAULT_WEATHER_UNITS, formatTemperature, formatWind, formatPressure, formatPrecipitation, type WeatherUnits } from '../data/weatherUnits';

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
  const [units, setUnits] = useState<WeatherUnits>(DEFAULT_WEATHER_UNITS);
  const [showSunMoon, setShowSunMoon] = useState(false);
  const [showSettings, setShowSettings] = useState(false);
  const [showForecastDetails, setShowForecastDetails] = useState(false);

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
      } catch { /* Retain defaults if stored data is invalid. */ }
    }).catch(() => undefined);
    return () => { active = false; };
  }, []);

  const updateUnit = (key: keyof WeatherUnits) => {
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
  };

  const weatherCode = snapshot?.current.weatherCode ?? 2;
  const isDay = snapshot?.current.isDay ?? true;
  const palette = useMemo(
    () => getWeatherPalette(weatherCode, isDay, dark),
    [weatherCode, isDay, dark],
  );
  const current = snapshot?.current;
  const condition = current ? describeWeather(current.weatherCode) : 'Loading conditions…';
  const hours = snapshot?.hourly ?? [];
  const days = snapshot?.daily ?? [];
  const nextHour = hours[1] ?? hours[0];
  const firstDay = days[0];
  const nextSixHours = hours.slice(0, 6);
  const rainChance = nextSixHours.length
    ? Math.max(...nextSixHours.map(hour => hour.precipitationProbability))
    : null;
  const rainWindow = nextSixHours.find(hour => hour.precipitationProbability === rainChance);
  const formatTemp = (value: number) => formatTemperature(value, units.temperature);
  const formatHour = (value: string) =>
    new Date(value).toLocaleTimeString([], { hour: 'numeric' });
  const formatDay = (value: string, index: number) =>
    index === 0 ? 'Today' : new Date(`${value}T12:00:00`).toLocaleDateString([], { weekday: 'short' });
  const weatherNotices = useMemo(() => {
    if (!snapshot) return [];
    const notices: { title: string; detail: string; level: 'severe' | 'caution' }[] = [];
    const nearHours = snapshot.hourly.slice(0, 6);
    const thunderstorm = nearHours.find(hour => [95, 96, 99].includes(hour.weatherCode));
    if ([95, 96, 99].includes(snapshot.current.weatherCode) || thunderstorm) {
      notices.push({
        title: 'Thunderstorm risk',
        detail: 'Thunderstorm conditions appear in the current or upcoming hourly forecast. Seek shelter if thunder is heard.',
        level: 'severe',
      });
    }
    const heavyRain = nearHours.find(hour =>
      [65, 67, 82].includes(hour.weatherCode) || hour.precipitationProbability >= 80,
    );
    if (heavyRain && !thunderstorm) {
      notices.push({
        title: [65, 67, 82].includes(heavyRain.weatherCode) ? 'Heavy rain possible' : 'Rain likely',
        detail: `The forecast indicates a high chance of rain around ${formatHour(heavyRain.time)}. Plan for wet conditions.`,
        level: 'caution',
      });
    }
    const peakUv = snapshot.daily.reduce((peak, day) => Math.max(peak, day.uvIndexMax ?? 0), 0);
    if (peakUv >= 11) {
      notices.push({
        title: 'Extreme UV forecast',
        detail: `UV index may reach ${Math.round(peakUv)} during the forecast period. Limit midday sun exposure and use sun protection.`,
        level: 'severe',
      });
    } else if (peakUv >= 8) {
      notices.push({
        title: 'Very high UV forecast',
        detail: `UV index may reach ${Math.round(peakUv)}. Shade and sun protection are recommended around midday.`,
        level: 'caution',
      });
    }
    const peakHeat = snapshot.daily.reduce((peak, day) => Math.max(peak, day.maxTemperature), -Infinity);
    if (peakHeat >= 40) {
      notices.push({
        title: 'Extreme heat forecast',
        detail: `Daytime temperatures may reach ${Math.round(peakHeat)}°C. Stay hydrated and reduce strenuous outdoor activity during the hottest hours.`,
        level: 'severe',
      });
    } else if (peakHeat >= 37) {
      notices.push({
        title: 'High heat forecast',
        detail: `Daytime temperatures may reach ${Math.round(peakHeat)}°C. Take breaks and stay hydrated.`,
        level: 'caution',
      });
    }
    return notices.slice(0, 4);
  }, [snapshot]);

  const aqi = snapshot?.airQuality?.europeanAqi;
  const aqiLabel = aqi == null
    ? 'Unavailable'
    : aqi <= 20 ? 'Good' : aqi <= 40 ? 'Fair' : aqi <= 60 ? 'Moderate' : aqi <= 80 ? 'Poor' : 'Very poor';

  if (showForecastDetails) {
    return (
      <>
        <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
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
          onBack={() => setShowForecastDetails(false)}
        />
      </>
    );
  }

  if (showSettings) {
    return (
      <>
        <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
        <SettingsScreen
          dark={dark}
          imperial={imperial}
          accent={palette.accent}
          foreground={palette.foreground}
          muted={palette.muted}
          card={palette.card}
          secondary={palette.secondary}
          currentLocation={location}
          onBack={() => setShowSettings(false)}
          onThemeChange={() => setDark(value => !value)}
          onUnitChange={updateUnit}
          onSelectLocation={async selected => {
            setLocation(selected);
            setShowSettings(false);
            setRefreshing(true);
            try {
              const result = await fetchWeather(selected.latitude, selected.longitude);
              await writeWeatherCache(selected.latitude, selected.longitude, result);
              setSnapshot(result);
              setError(null);
            } catch (reason) {
              setError(reason instanceof Error ? reason.message : 'Unable to load weather');
            } finally {
              setRefreshing(false);
            }
          }}
        />
      </>
    );
  }

  if (showSunMoon) {
    return (
      <>
        <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
        <SunMoonScreen
          days={days}
          dark={dark}
          accent={palette.accent}
          foreground={palette.foreground}
          muted={palette.muted}
          onBack={() => setShowSunMoon(false)}
        />
      </>
    );
  }

  return (
    <View style={[styles.screen, { backgroundColor: palette.background }]}>
      <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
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
                onPress={() => { selectionHaptic(); setImperial(value => !value); }}
                style={({ pressed }) => [
                  styles.control,
                  { backgroundColor: palette.secondary, opacity: pressed ? 0.78 : 1 },
                ]}
              >
                <Text style={[styles.controlText, { color: palette.foreground }]}>
                  {units.temperature === 'fahrenheit' ? '°F' : '°C'}
                </Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Open settings"
                onPress={() => { selectionHaptic(); setShowSettings(true); }}
                style={({ pressed }) => [
                  styles.control,
                  { backgroundColor: palette.secondary, opacity: pressed ? 0.78 : 1 },
                ]}
              >
                <Text style={[styles.controlText, { color: palette.foreground }]}>Settings</Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Open sun and moon details"
                onPress={() => { selectionHaptic(); setShowSunMoon(true); }}
                style={({ pressed }) => [
                  styles.control,
                  { backgroundColor: palette.secondary, opacity: pressed ? 0.78 : 1 },
                ]}
              >
                <Text style={[styles.controlText, { color: palette.foreground }]}>Sun & Moon</Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Toggle light and dark theme"
                onPress={() => { selectionHaptic(); setDark(value => !value); }}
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
              ? `Feels like ${formatTemp(current.feelsLike)} · Humidity ${current.humidity}%`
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
            <Text style={[styles.loadingText, { color: palette.muted }]}>Fetching live forecast</Text>
          </View>
        ) : null}
        {error ? <Text style={styles.error}>{error}</Text> : null}

        {weatherNotices.length > 0 ? (
          <View style={styles.noticeSection}>
            <View style={styles.noticeHeading}>
              <Text style={[styles.noticeSectionTitle, { color: palette.foreground }]}>Weather watches</Text>
              <Text style={[styles.noticeMeta, { color: palette.muted }]}>FORECAST-BASED</Text>
            </View>
            {weatherNotices.map(notice => {
              const warningColor = notice.level === 'severe' ? '#FF6B5F' : '#FFB547';
              return (
                <View
                  key={notice.title}
                  style={[styles.noticeCard, { backgroundColor: dark ? '#211918' : '#FFF0E9', borderLeftColor: warningColor }]}
                >
                  <View style={styles.noticeTitleRow}>
                    <View style={[styles.noticeDot, { backgroundColor: warningColor }]} />
                    <Text style={[styles.noticeTitle, { color: dark ? '#FFF2ED' : '#54241D' }]}>{notice.title}</Text>
                  </View>
                  <Text style={[styles.noticeDetail, { color: dark ? '#D8BDB7' : '#70483F' }]}>{notice.detail}</Text>
                </View>
              );
            })}
            <Text style={[styles.noticeDisclaimer, { color: palette.muted }]}>
              Based on Open-Meteo forecast data. These are not official weather alerts.
            </Text>
          </View>
        ) : null}

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>Your forecast</Text>
          <Pressable
            accessibilityRole="button"
            accessibilityLabel="Open all forecast details"
            onPress={() => { selectionHaptic(); setShowForecastDetails(true); }}
          >
            <Text style={[styles.sectionHint, { color: palette.accent }]}>ALL DETAILS  ›</Text>
          </Pressable>
        </View>

        <ForecastCard
          title="RAIN PREDICTION"
          value={rainChance == null ? '—' : `${rainChance}%`}
          detail={rainChance == null
            ? 'Precipitation probability unavailable'
            : rainChance >= 60
              ? `Rain is possible around ${rainWindow ? formatHour(rainWindow.time) : 'soon'}`
              : rainChance >= 30 ? 'A chance of showers in the next few hours' : 'Low chance of rain in the next few hours'}
          color={palette.secondary}
          foreground={palette.foreground}
          muted={palette.muted}
        />

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>Hourly</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>24 HOURS</Text>
        </View>
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.hourlyList}>
          {hours.map((hour, index) => (
            <View key={hour.time} style={[styles.hourCard, { backgroundColor: palette.card }]}>
              <Text style={[styles.hourLabel, { color: palette.muted }]}>
                {index === 0 ? 'Now' : formatHour(hour.time)}
              </Text>
              <Text style={[styles.hourTemperature, { color: palette.foreground }]}>
                {formatTemp(hour.temperature)}
              </Text>
              <Text style={[styles.hourRain, { color: palette.accent }]}>
                {hour.precipitationProbability}%
              </Text>
            </View>
          ))}
        </ScrollView>

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>7-day forecast</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>DAILY</Text>
        </View>
        <View style={[styles.dailyCard, { backgroundColor: palette.card }]}>
          {days.map((day, index) => (
            <View key={day.date} style={styles.dailyRow}>
              <Text style={[styles.dailyDay, { color: palette.foreground }]}>{formatDay(day.date, index)}</Text>
              <Text style={[styles.dailyCondition, { color: palette.muted }]} numberOfLines={1}>
                {describeWeather(day.weatherCode)}
              </Text>
              <Text style={[styles.dailyTemperature, { color: palette.foreground }]}>
                {formatTemp(day.maxTemperature)} / {formatTemp(day.minTemperature)}
              </Text>
            </View>
          ))}
        </View>

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>Air quality</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>EUROPEAN AQI</Text>
        </View>
        <ForecastCard
          title="AIR QUALITY"
          value={aqiLabel}
          detail={aqi == null
            ? 'Air quality feed unavailable'
            : `European AQI · ${Math.round(aqi)} · PM2.5 ${snapshot?.airQuality?.pm25 == null ? '—' : Math.round(snapshot.airQuality.pm25) + ' µg/m³'}`}
          color={palette.tertiary}
          foreground={palette.foreground}
          muted={palette.muted}
        />

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>At a glance</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>CURRENT</Text>
        </View>
        <View style={styles.metricsGrid}>
          <View style={[styles.metricCard, { backgroundColor: palette.card }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>WIND</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>
              {current ? formatWind(current.windSpeed, units.wind) : '—'}
            </Text>
          </View>
          <View style={[styles.metricCard, { backgroundColor: palette.secondary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>HUMIDITY</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>
              {current ? `${current.humidity}%` : '—'}
            </Text>
          </View>
          <View style={[styles.metricCard, { backgroundColor: palette.tertiary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>PRECIPITATION</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>
              {current ? formatPrecipitation(current.precipitation, units.precipitation) : '—'}
            </Text>
          </View>
          <View style={[styles.metricCard, { backgroundColor: palette.card }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>FEELS LIKE</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>
              {current ? formatTemperature(current.feelsLike) : '—'}
            </Text>
          </View>
          <View style={[styles.metricCard, { backgroundColor: palette.secondary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>PRESSURE</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>
              {current ? formatPressure(current.pressure, units.pressure) : '—'}
            </Text>
          </View>
        </View>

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
    marginTop: 24, minHeight: 50, borderRadius: 25, paddingHorizontal: 18,
    flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center',
  },
  floatingBarText: { color: '#101318', fontSize: 14, fontWeight: '800' },
  noticeSection: { gap: 9, marginTop: 4 },
  noticeHeading: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', marginBottom: 1 },
  noticeSectionTitle: { fontSize: 20, fontWeight: '800', letterSpacing: -0.4 },
  noticeMeta: { fontSize: 10, fontWeight: '800', letterSpacing: 1.1 },
  noticeCard: { borderRadius: 18, borderLeftWidth: 4, paddingHorizontal: 14, paddingVertical: 13, gap: 6 },
  noticeTitle: { fontSize: 14, fontWeight: '800' },
  noticeTitleRow: { flexDirection: 'row', alignItems: 'center', gap: 8 },
  noticeDot: { width: 8, height: 8, borderRadius: 4 },
  noticeDetail: { fontSize: 12, lineHeight: 18, fontWeight: '500' },
  noticeDisclaimer: { fontSize: 10, lineHeight: 14, paddingHorizontal: 2 },
  sectionHeading: {
    marginTop: 10, marginBottom: 2, flexDirection: 'row',
    justifyContent: 'space-between', alignItems: 'center',
  },
  sectionTitle: { fontSize: 20, fontWeight: '800', letterSpacing: -0.4 },
  sectionHint: { fontSize: 11, fontWeight: '800', letterSpacing: 1.3 },
  hourlyList: { gap: 9, paddingRight: 4 },
  hourCard: { width: 76, minHeight: 96, borderRadius: 20, padding: 12, alignItems: 'center', justifyContent: 'space-between' },
  hourLabel: { fontSize: 11, fontWeight: '700' },
  hourTemperature: { fontSize: 17, fontWeight: '800' },
  hourRain: { fontSize: 11, fontWeight: '800' },
  dailyCard: { borderRadius: 24, paddingHorizontal: 16, paddingVertical: 6 },
  dailyRow: { minHeight: 48, flexDirection: 'row', alignItems: 'center', gap: 8 },
  dailyDay: { width: 48, fontSize: 13, fontWeight: '800' },
  dailyCondition: { flex: 1, fontSize: 11, fontWeight: '500' },
  dailyTemperature: { fontSize: 12, fontWeight: '700', fontVariant: ['tabular-nums'] },
  metricsGrid: { flexDirection: 'row', flexWrap: 'wrap', gap: 10 },
  metricCard: { width: '48%', minHeight: 82, borderRadius: 20, padding: 14, justifyContent: 'center', gap: 5 },
  metricLabel: { fontSize: 10, fontWeight: '800', letterSpacing: 1 },
  metricValue: { fontSize: 17, fontWeight: '800' },
  disclaimer: { fontSize: 11, textAlign: 'center', marginTop: 10 },
});
