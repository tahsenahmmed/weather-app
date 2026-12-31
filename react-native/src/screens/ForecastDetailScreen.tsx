import React, { useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import type { WeatherSnapshot } from '../data/weatherApi';
import { describeWeather } from '../data/weatherApi';
import { formatTemperature } from '../data/weatherUnits';
import type { WeatherUnits } from '../data/weatherUnits';
import { spacing, radii, typeScale, fontWeight, layout } from '../theme/designTokens';

type Props = {
  snapshot: WeatherSnapshot | null;
  dark: boolean;
  units: WeatherUnits;
  accent: string;
  foreground: string;
  muted: string;
  card: string;
  secondary: string;
  background: string;
  location: string;
  onBack: () => void;
};

function weatherSymbol(code: number, isDay = true): string {
  if (code === 0) return isDay ? '☀' : '☾';
  if (code === 1 || code === 2) return isDay ? '⛅' : '☁';
  if (code === 3 || code === 45 || code === 48) return '☁';
  if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return '☂';
  if (code >= 71 && code <= 86) return '❄';
  if (code >= 95) return 'ϟ';
  return '☀';
}

export function ForecastDetailScreen(props: Props) {
  const [period, setPeriod] = useState<'hourly' | 'daily'>('hourly');
  const temp = (value: number) => formatTemperature(value, props.units.temperature);
  const hour = (value: string, index: number) =>
    index === 0 ? 'Now' : new Date(value).toLocaleTimeString([], { hour: 'numeric' });
  const day = (value: string, index: number) =>
    index === 0 ? 'Today' : new Date(value + 'T12:00:00').toLocaleDateString([], { weekday: 'long' });
  const uvLabel = (value: number | null) =>
    value == null ? '—' : value < 3 ? 'Low' : value < 6 ? 'Moderate' : value < 8 ? 'High' : value < 11 ? 'Very high' : 'Extreme';
  const formatTime = (value: string | null) =>
    value ? new Date(value).toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' }) : '—';
  const formatDuration = (value: number | null) => {
    if (value == null) return '—';
    const h = Math.floor(value / 3600);
    const m = Math.floor((value % 3600) / 60);
    return h + 'h ' + m + 'm';
  };

  const dailyBounds = props.snapshot?.daily.reduce(
    (bounds, item) => ({
      min: Math.min(bounds.min, item.minTemperature),
      max: Math.max(bounds.max, item.maxTemperature),
    }),
    { min: Number.POSITIVE_INFINITY, max: Number.NEGATIVE_INFINITY },
  );
  const dailySpan = dailyBounds && dailyBounds.max > dailyBounds.min
    ? dailyBounds.max - dailyBounds.min
    : 1;

  return (
    <View style={[styles.screen, { backgroundColor: props.background }]}>
      <ScrollView contentContainerStyle={styles.content} showsVerticalScrollIndicator={false}>
        <Pressable onPress={props.onBack} style={[styles.back, { backgroundColor: props.secondary }]}>
          <Text style={[styles.backText, { color: props.foreground }]}>‹  Back to weather</Text>
        </Pressable>
        <Text style={[styles.title, { color: props.foreground }]}>Forecast details</Text>
        <Text style={[styles.subtitle, { color: props.muted }]}>{props.location} · Open-Meteo</Text>

        {props.snapshot ? (
          <View style={[styles.overview, { backgroundColor: props.secondary }]}>
            <View style={styles.overviewTop}>
              <View style={{ flex: 1, gap: 5 }}>
                <Text style={[styles.overviewEyebrow, { color: props.muted }]}>CURRENT CONDITIONS</Text>
                <Text style={[styles.overviewCondition, { color: props.foreground }]}>{describeWeather(props.snapshot.current.weatherCode)}</Text>
                <Text style={[styles.overviewLocation, { color: props.muted }]}>{props.location}</Text>
              </View>
              <Text style={[styles.overviewTemperature, { color: props.foreground }]}>{temp(props.snapshot.current.temperature)}</Text>
            </View>
            <View style={[styles.overviewDivider, { backgroundColor: props.muted }]} />
            <View style={styles.overviewStats}>
              <View style={styles.overviewStat}>
                <Text style={[styles.overviewStatLabel, { color: props.muted }]}>FEELS LIKE</Text>
                <Text style={[styles.overviewStatValue, { color: props.foreground }]}>{temp(props.snapshot.current.feelsLike)}</Text>
              </View>
              <View style={styles.overviewStat}>
                <Text style={[styles.overviewStatLabel, { color: props.muted }]}>HUMIDITY</Text>
                <Text style={[styles.overviewStatValue, { color: props.foreground }]}>{props.snapshot.current.humidity}%</Text>
              </View>
              <View style={styles.overviewStat}>
                <Text style={[styles.overviewStatLabel, { color: props.muted }]}>WIND</Text>
                <Text style={[styles.overviewStatValue, { color: props.foreground }]}>{Math.round(props.snapshot.current.windSpeed)} km/h</Text>
              </View>
            </View>
          </View>
        ) : null}

        <View style={[styles.switcher, { backgroundColor: props.card }]}>
          <Pressable accessibilityRole="tab" accessibilityState={{ selected: period === 'hourly' }} onPress={() => setPeriod('hourly')} style={[styles.switch, period === 'hourly' && { backgroundColor: props.accent }]}>
            <Text style={[styles.switchText, { color: period === 'hourly' ? '#101318' : props.foreground }]}>Hourly</Text>
          </Pressable>
          <Pressable accessibilityRole="tab" accessibilityState={{ selected: period === 'daily' }} onPress={() => setPeriod('daily')} style={[styles.switch, period === 'daily' && { backgroundColor: props.accent }]}>
            <Text style={[styles.switchText, { color: period === 'daily' ? '#101318' : props.foreground }]}>7 days</Text>
          </Pressable>
        </View>

        {!props.snapshot ? (
          <View style={[styles.emptyCard, { backgroundColor: props.card }]}>
            <Text style={[styles.empty, { color: props.muted }]}>Forecast data is not available yet. Return to the home screen and refresh.</Text>
          </View>
        ) : period === 'hourly' ? (
          <View style={[styles.list, { backgroundColor: props.card }]}>
            <View style={styles.columnHeader}>
              <Text style={[styles.columnText, styles.timeColumn, { color: props.muted }]}>TIME</Text>
              <Text style={[styles.columnText, { color: props.muted }]}>TEMP</Text>
              <Text style={[styles.columnText, { color: props.muted }]}>RAIN</Text>
              <Text style={[styles.columnText, { color: props.muted }]}>UV</Text>
            </View>
            {props.snapshot.hourly.map((item, index) => (
              <View key={item.time} style={[styles.dataRow, index > 0 && { borderTopColor: props.secondary, borderTopWidth: StyleSheet.hairlineWidth }]}>
                <View style={styles.hourTimeGroup}>
                  <View style={[styles.hourGlyphWrap, { backgroundColor: props.secondary }]}>
                    <Text style={[styles.weatherGlyph, { color: props.accent }]}>{weatherSymbol(item.weatherCode, item.isDay)}</Text>
                  </View>
                  <View style={styles.timeCopy}>
                    <Text style={[styles.mainText, { color: props.foreground }]}>{hour(item.time, index)}</Text>
                    <Text style={[styles.subText, { color: props.muted }]} numberOfLines={1}>{describeWeather(item.weatherCode)}</Text>
                  </View>
                </View>
                <View style={styles.hourValueGroup}>
                  <Text style={[styles.dataText, { color: props.foreground }]}>{temp(item.temperature)}</Text>
                  <View style={[styles.rainTrack, { backgroundColor: props.secondary }]}>
                    <View style={[styles.rainFill, { width: `${Math.max(0, Math.min(100, item.precipitationProbability))}%`, backgroundColor: props.accent }]} />
                  </View>
                </View>
                <View style={styles.hourRainValue}>
                  <Text style={[styles.dataText, { color: props.accent }]}>{item.precipitationProbability}%</Text>
                  <Text style={[styles.columnSubText, { color: props.muted }]}>RAIN</Text>
                </View>
                <View style={styles.hourUvValue}>
                  <Text style={[styles.dataText, { color: props.foreground }]}>{item.uvIndex == null ? '—' : item.uvIndex.toFixed(1)}</Text>
                  <Text style={[styles.columnSubText, { color: props.muted }]}>UV</Text>
                </View>
              </View>
            ))}
          </View>
        ) : (
          <View style={[styles.list, { backgroundColor: props.card }]}>
            {props.snapshot.daily.map((item, index) => (
              <View key={item.date} style={[styles.dayBlock, index > 0 && { borderTopColor: props.secondary, borderTopWidth: StyleSheet.hairlineWidth }]}>
                <View style={styles.dayTop}>
                  <View style={styles.dayTitleGroup}>
                    <View style={[styles.dayGlyphWrap, { backgroundColor: props.secondary }]}>
                      <Text style={[styles.dayGlyph, { color: props.accent }]}>{weatherSymbol(item.weatherCode)}</Text>
                    </View>
                    <View style={styles.timeCopy}>
                      <Text style={[styles.mainText, { color: props.foreground }]}>{day(item.date, index)}</Text>
                      <Text style={[styles.subText, { color: props.muted }]}>{describeWeather(item.weatherCode)}</Text>
                    </View>
                  </View>
                  <View style={styles.dayTempGroup}>
                    <Text style={[styles.dayTemp, { color: props.foreground }]}>{temp(item.maxTemperature)}</Text>
                    <Text style={[styles.dayLowTemp, { color: props.muted }]}>{temp(item.minTemperature)}</Text>
                  </View>
                </View>
                <View
                  accessible
                  accessibilityLabel={`${day(item.date, index)} temperature range: low ${temp(item.minTemperature)}, high ${temp(item.maxTemperature)}`}
                  style={[styles.temperatureTrack, { backgroundColor: props.secondary }]}
                >
                  <View
                    style={[
                      styles.temperatureRange,
                      {
                        left: `${((item.minTemperature - (dailyBounds?.min ?? item.minTemperature)) / dailySpan) * 100}%`,
                        width: `${Math.max(4, ((item.maxTemperature - item.minTemperature) / dailySpan) * 100)}%`,
                        backgroundColor: props.accent,
                      },
                    ]}
                  />
                </View>
                <View style={styles.dayMetrics}>
                  <Text style={[styles.metric, { color: props.muted }]}>Sunrise  <Text style={{ color: props.foreground }}>{formatTime(item.sunrise)}</Text></Text>
                  <Text style={[styles.metric, { color: props.muted }]}>Sunset  <Text style={{ color: props.foreground }}>{formatTime(item.sunset)}</Text></Text>
                  <Text style={[styles.metric, { color: props.muted }]}>Daylight  <Text style={{ color: props.foreground }}>{formatDuration(item.daylightSeconds)}</Text></Text>
                  <Text style={[styles.metric, { color: props.muted }]}>Max UV  <Text style={{ color: props.foreground }}>{item.uvIndexMax == null ? '—' : item.uvIndexMax.toFixed(1) + ' · ' + uvLabel(item.uvIndexMax)}</Text></Text>
                </View>
                <View style={styles.dayRainRow}>
                  <Text style={[styles.dayRainLabel, { color: props.muted }]}>RAIN CHANCE</Text>
                  <View style={[styles.dayRainTrack, { backgroundColor: props.secondary }]}>
                    <View style={[styles.dayRainFill, { backgroundColor: props.accent, width: `${Math.max(0, Math.min(100, item.precipitationProbabilityMax ?? 0))}%` }]} />
                  </View>
                  <Text style={[styles.dayRainValue, { color: props.accent }]}>{item.precipitationProbabilityMax == null ? '—' : Math.round(item.precipitationProbabilityMax) + '%'}</Text>
                </View>
              </View>
            ))}
          </View>
        )}
        <Text style={[styles.footer, { color: props.muted }]}>Forecast values are estimates and may change as new weather data arrives.</Text>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1 },
  content: { padding: layout.screenGutter, paddingTop: 22, paddingBottom: 56, gap: 17 },
  overview: { borderRadius: 30, padding: 21, gap: 18, marginTop: 3, marginBottom: 3 },
  overviewTop: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 12 },
  overviewEyebrow: { fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 1.7 },
  overviewCondition: { fontSize: 21, fontWeight: fontWeight.heavy, letterSpacing: -0.6 },
  overviewLocation: { fontSize: 12, fontWeight: fontWeight.medium },
  overviewTemperature: { fontSize: 54, lineHeight: 60, fontWeight: '300', letterSpacing: -3 },
  overviewDivider: { height: StyleSheet.hairlineWidth, opacity: 0.35 },
  overviewStats: { flexDirection: 'row', justifyContent: 'space-between', gap: 8 },
  overviewStat: { flex: 1, gap: 5 },
  overviewStatLabel: { fontSize: 8, fontWeight: fontWeight.heavy, letterSpacing: 1 },
  overviewStatValue: { fontSize: 13, fontWeight: fontWeight.heavy },
  back: { alignSelf: 'flex-start', paddingHorizontal: spacing.md, paddingVertical: 9, minHeight: layout.minimumTouchTarget, borderRadius: radii.md },
  backText: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.bold },
  title: { fontSize: 34, fontWeight: fontWeight.heavy, letterSpacing: -1.5 },
  subtitle: { fontSize: typeScale.caption + 1 },
  switcher: { flexDirection: 'row', padding: 5, borderRadius: 19, gap: 5 },
  switch: { flex: 1, minHeight: 50, alignItems: 'center', justifyContent: 'center', borderRadius: 15 },
  switchText: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.heavy },
  list: { borderRadius: 27, overflow: 'hidden', paddingHorizontal: 18, paddingVertical: 8 },
  hourTimeGroup: { flex: 1, flexDirection: 'row', alignItems: 'center', gap: 10 },
  weatherGlyph: { width: 28, textAlign: 'center', fontSize: 20 },
  hourGlyphWrap: { width: 42, height: 42, borderRadius: 15, alignItems: 'center', justifyContent: 'center' },
  hourValueGroup: { width: 54, alignItems: 'flex-end', gap: 5 },
  hourRainValue: { width: 43, alignItems: 'flex-end', gap: 2 },
  hourUvValue: { width: 32, alignItems: 'flex-end', gap: 2 },
  columnSubText: { fontSize: 7, fontWeight: fontWeight.heavy, letterSpacing: 0.6 },
  rainTrack: { width: 42, height: 4, borderRadius: 2, overflow: 'hidden' },
  rainFill: { height: 4, borderRadius: 2 },
  dayTitleGroup: { flex: 1, flexDirection: 'row', alignItems: 'center', gap: 11 },
  dayGlyphWrap: { width: 44, height: 44, borderRadius: 16, alignItems: 'center', justifyContent: 'center' },
  dayTempGroup: { flexDirection: 'row', alignItems: 'baseline', gap: 8 },
  dayLowTemp: { fontSize: typeScale.caption, fontWeight: fontWeight.semibold, fontVariant: ['tabular-nums'] },
  dayGlyph: { width: 30, textAlign: 'center', fontSize: 23, color: '#FFFFFF' },
  columnHeader: { flexDirection: 'row', alignItems: 'center', minHeight: 38, gap: spacing.sm },
  columnText: { width: 48, fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 0.8, textAlign: 'right' },
  timeColumn: { flex: 1, width: undefined, textAlign: 'left' },
  dataRow: { minHeight: 68, flexDirection: 'row', alignItems: 'center', gap: spacing.sm, paddingVertical: 9 },
  timeCopy: { flex: 1, gap: 3 },
  mainText: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.heavy },
  subText: { fontSize: 10 },
  dataText: { width: 48, textAlign: 'right', fontSize: typeScale.caption, fontWeight: fontWeight.bold, fontVariant: ['tabular-nums'] },
  dayBlock: { paddingVertical: 20, gap: 16 },
  dayTop: { flexDirection: 'row', alignItems: 'center', gap: spacing.sm },
  dayTemp: { fontSize: 16, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  dayRainRow: { flexDirection: 'row', alignItems: 'center', gap: 9 },
  dayRainLabel: { fontSize: 8, fontWeight: fontWeight.heavy, letterSpacing: 0.8 },
  dayRainTrack: { flex: 1, height: 5, borderRadius: 3, overflow: 'hidden' },
  dayRainFill: { height: 5, borderRadius: 3 },
  dayRainValue: { width: 34, textAlign: 'right', fontSize: 10, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  temperatureTrack: { height: 6, borderRadius: 4, overflow: 'hidden', position: 'relative', marginTop: -5 },
  temperatureRange: { position: 'absolute', top: 0, bottom: 0, borderRadius: 4, minWidth: 8 },
  dayMetrics: { flexDirection: 'row', flexWrap: 'wrap', gap: 10 },
  metric: { width: '47%', fontSize: 11, fontWeight: fontWeight.semibold },
  emptyCard: { borderRadius: 20, padding: layout.screenGutter },
  empty: { fontSize: typeScale.caption + 1, lineHeight: 20 },
  footer: { fontSize: 11, lineHeight: 16, textAlign: 'center', marginTop: 8 },
});
