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

  return (
    <View style={[styles.screen, { backgroundColor: props.background }]}>
      <ScrollView contentContainerStyle={styles.content} showsVerticalScrollIndicator={false}>
        <Pressable onPress={props.onBack} style={[styles.back, { backgroundColor: props.secondary }]}>
          <Text style={[styles.backText, { color: props.foreground }]}>‹  Back to weather</Text>
        </Pressable>
        <Text style={[styles.title, { color: props.foreground }]}>Forecast details</Text>
        <Text style={[styles.subtitle, { color: props.muted }]}>{props.location} · Open-Meteo</Text>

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
                <View style={styles.timeCopy}>
                  <Text style={[styles.mainText, { color: props.foreground }]}>{hour(item.time, index)}</Text>
                  <Text style={[styles.subText, { color: props.muted }]}>{describeWeather(item.weatherCode)}</Text>
                </View>
                <Text style={[styles.dataText, { color: props.foreground }]}>{temp(item.temperature)}</Text>
                <Text style={[styles.dataText, { color: props.accent }]}>{item.precipitationProbability}%</Text>
                <Text style={[styles.dataText, { color: props.foreground }]}>{item.uvIndex == null ? '—' : item.uvIndex.toFixed(1)}</Text>
              </View>
            ))}
          </View>
        ) : (
          <View style={[styles.list, { backgroundColor: props.card }]}>
            {props.snapshot.daily.map((item, index) => (
              <View key={item.date} style={[styles.dayBlock, index > 0 && { borderTopColor: props.secondary, borderTopWidth: StyleSheet.hairlineWidth }]}>
                <View style={styles.dayTop}>
                  <View style={styles.timeCopy}>
                    <Text style={[styles.mainText, { color: props.foreground }]}>{day(item.date, index)}</Text>
                    <Text style={[styles.subText, { color: props.muted }]}>{describeWeather(item.weatherCode)}</Text>
                  </View>
                  <Text style={[styles.dayTemp, { color: props.foreground }]}>{temp(item.maxTemperature)} / {temp(item.minTemperature)}</Text>
                </View>
                <View style={styles.dayMetrics}>
                  <Text style={[styles.metric, { color: props.muted }]}>Sunrise  <Text style={{ color: props.foreground }}>{formatTime(item.sunrise)}</Text></Text>
                  <Text style={[styles.metric, { color: props.muted }]}>Sunset  <Text style={{ color: props.foreground }}>{formatTime(item.sunset)}</Text></Text>
                  <Text style={[styles.metric, { color: props.muted }]}>Daylight  <Text style={{ color: props.foreground }}>{formatDuration(item.daylightSeconds)}</Text></Text>
                  <Text style={[styles.metric, { color: props.muted }]}>Max UV  <Text style={{ color: props.foreground }}>{item.uvIndexMax == null ? '—' : item.uvIndexMax.toFixed(1) + ' · ' + uvLabel(item.uvIndexMax)}</Text></Text>
                  <Text style={[styles.metric, { color: props.muted }]}>Rain chance  <Text style={{ color: props.foreground }}>{item.precipitationProbabilityMax == null ? '—' : Math.round(item.precipitationProbabilityMax) + '%'}</Text></Text>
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
  content: { padding: layout.screenGutter, paddingTop: 28, paddingBottom: 48, gap: 14 },
  back: { alignSelf: 'flex-start', paddingHorizontal: spacing.md, paddingVertical: 9, minHeight: layout.minimumTouchTarget, borderRadius: radii.md },
  backText: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.bold },
  title: { fontSize: typeScale.headline + 4, fontWeight: fontWeight.heavy, letterSpacing: -1 },
  subtitle: { fontSize: typeScale.caption + 1 },
  switcher: { flexDirection: 'row', padding: spacing.xs, borderRadius: radii.md, gap: spacing.xs },
  switch: { flex: 1, minHeight: layout.minimumTouchTarget, alignItems: 'center', justifyContent: 'center', borderRadius: radii.sm },
  switchText: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.heavy },
  list: { borderRadius: radii.xl, overflow: 'hidden', paddingHorizontal: spacing.md },
  columnHeader: { flexDirection: 'row', alignItems: 'center', minHeight: 38, gap: spacing.sm },
  columnText: { width: 48, fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 0.8, textAlign: 'right' },
  timeColumn: { flex: 1, width: undefined, textAlign: 'left' },
  dataRow: { minHeight: 62, flexDirection: 'row', alignItems: 'center', gap: spacing.sm, paddingVertical: spacing.xs },
  timeCopy: { flex: 1, gap: 3 },
  mainText: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.heavy },
  subText: { fontSize: 10 },
  dataText: { width: 48, textAlign: 'right', fontSize: typeScale.caption, fontWeight: fontWeight.bold, fontVariant: ['tabular-nums'] },
  dayBlock: { paddingVertical: 17, gap: 14 },
  dayTop: { flexDirection: 'row', alignItems: 'center', gap: spacing.sm },
  dayTemp: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.heavy },
  dayMetrics: { flexDirection: 'row', flexWrap: 'wrap', gap: 10 },
  metric: { width: '47%', fontSize: 11, fontWeight: fontWeight.semibold },
  emptyCard: { borderRadius: 20, padding: layout.screenGutter },
  empty: { fontSize: typeScale.caption + 1, lineHeight: 20 },
  footer: { fontSize: 11, lineHeight: 16, textAlign: 'center', marginTop: 8 },
});
