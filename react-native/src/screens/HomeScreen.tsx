import React, { useMemo } from 'react';
import { useNavigation } from '@react-navigation/native';
import {
  ActivityIndicator,
  FlatList,
  Pressable,
  RefreshControl,
  ScrollView,
  StatusBar,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { ForecastCard } from '../components/ForecastCard';
import { describeWeather } from '../data/weatherApi';
import { useWeather } from '../state/WeatherProvider';
import { selectionHaptic } from '../feedback/haptics';
import { getWeatherPalette } from '../theme/weatherPalette';
import { formatTemperature, formatWind, formatPressure, formatPrecipitation } from '../data/weatherUnits';

function weatherSymbol(code: number, isDay: boolean): string {
  if (code === 0) return isDay ? '☀' : '☾';
  if (code === 1 || code === 2) return isDay ? '⛅' : '☁';
  if (code === 3 || code === 45 || code === 48) return '☁';
  if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return '☂';
  if (code >= 71 && code <= 86) return '❄';
  if (code >= 95) return 'ϟ';
  return '☀';
}

export function HomeScreen() {
  const {
    snapshot, error, refreshing, location, dark, units,
    loadWeather, toggleTheme, updateUnit,
  } = useWeather();
  const navigation = useNavigation<any>();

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
  const forecastMin = days.length ? Math.min(...days.map(day => day.minTemperature)) : 0;
  const forecastSpan = days.length ? Math.max(1, Math.max(...days.map(day => day.maxTemperature)) - forecastMin) : 1;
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
            <Text style={[styles.eyebrow, { color: palette.muted }]}>ATMOS</Text>
            <View style={styles.topActions}>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Open sun and moon details"
                onPress={() => { selectionHaptic(); navigation.navigate('SunMoon'); }}
                style={({ pressed }) => [styles.iconControl, { backgroundColor: palette.secondary, opacity: pressed ? 0.72 : 1 }]}
              >
                <Text style={[styles.iconControlText, { color: palette.foreground }]}>☼</Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Open settings"
                onPress={() => { selectionHaptic(); navigation.navigate('Settings'); }}
                style={({ pressed }) => [styles.iconControl, { backgroundColor: palette.secondary, opacity: pressed ? 0.72 : 1 }]}
              >
                <Text style={[styles.iconControlText, { color: palette.foreground }]}>···</Text>
              </Pressable>
            </View>
          </View>
          <Text style={[styles.location, { color: palette.foreground }]}>{location.label}</Text>
          <Text style={[styles.condition, { color: palette.muted }]}>{condition}</Text>
        </View>

        <View style={[styles.hero, { backgroundColor: palette.card }]}>
          <View style={styles.heroTop}>
            <View style={styles.heroHeading}>
              <Text style={[styles.heroLabel, { color: palette.muted }]}>RIGHT NOW</Text>
              <Text style={[styles.heroCondition, { color: palette.foreground }]}>{condition}</Text>
            </View>
            <Text style={styles.heroSymbol}>{weatherSymbol(weatherCode, isDay)}</Text>
          </View>
          <Text style={[styles.temperature, { color: palette.foreground }]}>
            {current ? formatTemp(current.temperature) : '--°'}
          </Text>
          <Text style={[styles.feelsLike, { color: palette.muted }]}>
            {current ? `Feels like ${formatTemp(current.feelsLike)}` : 'Connecting to Open-Meteo…'}
          </Text>
          <View style={styles.heroDivider} />
          <View style={styles.heroStats}>
            <View style={styles.heroStat}>
              <Text style={[styles.heroStatLabel, { color: palette.muted }]}>FEELS LIKE</Text>
              <Text style={[styles.heroStatValue, { color: palette.foreground }]}>{current ? formatTemp(current.feelsLike) : '—'}</Text>
            </View>
            <View style={[styles.heroStatDivider, { backgroundColor: palette.muted }]} />
            <View style={styles.heroStat}>
              <Text style={[styles.heroStatLabel, { color: palette.muted }]}>HUMIDITY</Text>
              <Text style={[styles.heroStatValue, { color: palette.foreground }]}>{current ? `${current.humidity}%` : '—'}</Text>
            </View>
            <View style={[styles.heroStatDivider, { backgroundColor: palette.muted }]} />
            <View style={styles.heroStat}>
              <Text style={[styles.heroStatLabel, { color: palette.muted }]}>WIND</Text>
              <Text style={[styles.heroStatValue, { color: palette.foreground }]}>{current ? formatWind(current.windSpeed, units.wind) : '—'}</Text>
            </View>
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
            onPress={() => { selectionHaptic(); navigation.navigate('ForecastDetails'); }}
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
        <FlatList
          horizontal
          data={hours}
          keyExtractor={hour => hour.time}
          showsHorizontalScrollIndicator={false}
          contentContainerStyle={styles.hourlyList}
          initialNumToRender={8}
          maxToRenderPerBatch={6}
          windowSize={3}
          removeClippedSubviews
          renderItem={({ item: hour, index }) => (
            <View style={[styles.hourCard, { backgroundColor: palette.card }]}>
              <Text style={[styles.hourLabel, { color: palette.muted }]}>
                {index === 0 ? 'Now' : formatHour(hour.time)}
              </Text>
              <Text style={styles.hourSymbol}>{weatherSymbol(hour.weatherCode, isDay)}</Text>
              <Text style={[styles.hourTemperature, { color: palette.foreground }]}>
                {formatTemp(hour.temperature)}
              </Text>
              <Text style={[styles.hourRain, { color: palette.accent }]}>
                {hour.precipitationProbability}%
              </Text>
            </View>
          )}
        />

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>7-day forecast</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>DAILY</Text>
        </View>
        <View style={[styles.dailyCard, { backgroundColor: palette.card }]}>
          {days.map((day, index) => {
            const rangeStart = ((day.minTemperature - forecastMin) / forecastSpan) * 100;
            const rangeWidth = Math.max(5, ((day.maxTemperature - day.minTemperature) / forecastSpan) * 100);
            return (
              <View key={day.date} style={styles.dailyItem}>
                <View style={styles.dailyMain}>
                  <Text style={[styles.dailyDay, { color: palette.foreground }]}>{formatDay(day.date, index)}</Text>
                  <Text style={styles.dailySymbol}>{weatherSymbol(day.weatherCode, true)}</Text>
                  <Text style={[styles.dailyCondition, { color: palette.muted }]} numberOfLines={1}>
                    {describeWeather(day.weatherCode)}
                  </Text>
                  <Text style={[styles.dailyTemperature, { color: palette.foreground }]}>
                    {formatTemp(day.maxTemperature)} <Text style={{ color: palette.muted, fontWeight: '600' }}>{formatTemp(day.minTemperature)}</Text>
                  </Text>
                </View>
                <View style={[styles.dailyRangeTrack, { backgroundColor: palette.secondary }]}>
                  <View style={[styles.dailyRangeFill, { left: `${rangeStart}%`, width: `${rangeWidth}%`, backgroundColor: palette.accent }]} />
                </View>
              </View>
            );
          })}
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
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>More conditions</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>CURRENT</Text>
        </View>
        <View style={styles.metricsGrid}>
          <View style={[styles.metricCard, { backgroundColor: palette.secondary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>PRECIPITATION</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>
              {current ? formatPrecipitation(current.precipitation, units.precipitation) : '—'}
            </Text>
          </View>
          <View style={[styles.metricCard, { backgroundColor: palette.tertiary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>PRESSURE</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>
              {current ? formatPressure(current.pressure, units.pressure) : '—'}
            </Text>
          </View>
        </View>         <View style={[styles.metricCard, { backgroundColor: palette.secondary }]}>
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
              {current ? formatTemp(current.feelsLike) : '—'}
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
  topActions: { flexDirection: 'row', gap: 8 },
  iconControl: { width: 38, height: 38, borderRadius: 19, alignItems: 'center', justifyContent: 'center' },
  iconControlText: { fontSize: 19, fontWeight: '700' },
  eyebrow: { fontSize: 11, fontWeight: '800', letterSpacing: 2 },
  location: { fontSize: 30, fontWeight: '800', letterSpacing: -1 },
  condition: { fontSize: 15, fontWeight: '500' },
  hero: { borderRadius: 30, padding: 22, minHeight: 292, overflow: 'hidden' },
  heroTop: { minHeight: 78, flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  heroHeading: { flex: 1, gap: 6 },
  heroLabel: { fontSize: 10, fontWeight: '900', letterSpacing: 1.8 },
  heroCondition: { fontSize: 18, fontWeight: '700', letterSpacing: -0.3 },
  heroSymbol: { fontSize: 68, lineHeight: 78, marginRight: 4, color: '#FFFFFF' },
  temperature: { fontSize: 88, lineHeight: 94, fontWeight: '300', letterSpacing: -5, marginTop: 2 },
  feelsLike: { fontSize: 13, fontWeight: '600', marginTop: 1 },
  heroDivider: { height: StyleSheet.hairlineWidth, backgroundColor: 'rgba(255,255,255,0.22)', marginTop: 19, marginBottom: 14 },
  heroStats: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  heroStat: { flex: 1, gap: 4 },
  heroStatLabel: { fontSize: 9, fontWeight: '800', letterSpacing: 1 },
  heroStatValue: { fontSize: 14, fontWeight: '800' },
  heroStatDivider: { width: 1, height: 28, opacity: 0.35, marginHorizontal: 10 },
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
  hourSymbol: { fontSize: 22, lineHeight: 26, color: '#FFFFFF' },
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
