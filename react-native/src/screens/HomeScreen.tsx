import React, { useMemo } from 'react';
import {
  ScrollView,
  StatusBar,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { ForecastCard } from '../components/ForecastCard';
import { getWeatherPalette } from '../theme/weatherPalette';

const DEMO_WEATHER = {
  location: 'Dhaka',
  temperature: 28,
  condition: 'Partly cloudy',
  feelsLike: 31,
  weatherCode: 2,
  isDay: true,
};

export function HomeScreen() {
  const dark = true;
  const palette = useMemo(
    () => getWeatherPalette(DEMO_WEATHER.weatherCode, DEMO_WEATHER.isDay, dark),
    [dark],
  );

  return (
    <View style={[styles.screen, { backgroundColor: palette.background }]}>
      <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} backgroundColor={palette.background} />
      <ScrollView
        contentContainerStyle={styles.content}
        showsVerticalScrollIndicator={false}
      >
        <View style={styles.header}>
          <Text style={[styles.eyebrow, { color: palette.muted }]}>ATMOS WEATHER</Text>
          <Text style={[styles.location, { color: palette.foreground }]}>{DEMO_WEATHER.location}</Text>
          <Text style={[styles.condition, { color: palette.muted }]}>{DEMO_WEATHER.condition}</Text>
        </View>

        <View style={[styles.hero, { backgroundColor: palette.card }]}>
          <View style={styles.heroTop}>
            <Text style={[styles.heroLabel, { color: palette.muted }]}>CURRENT WEATHER</Text>
            <View style={[styles.weatherDot, { backgroundColor: palette.accent }]} />
          </View>
          <Text style={[styles.temperature, { color: palette.foreground }]}>
            {DEMO_WEATHER.temperature}°
          </Text>
          <Text style={[styles.feelsLike, { color: palette.muted }]}>
            Feels like {DEMO_WEATHER.feelsLike}°
          </Text>
          <View style={[styles.floatingBar, { backgroundColor: palette.accent }]}>
            <Text style={styles.floatingBarText}>{DEMO_WEATHER.condition}</Text>
            <Text style={styles.floatingBarText}>{DEMO_WEATHER.temperature}°</Text>
          </View>
        </View>

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>Your forecast</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>TODAY</Text>
        </View>

        <ForecastCard
          title="HOURLY FORECAST"
          value="30°"
          detail="Peak temperature at 2 PM"
          color={palette.secondary}
          foreground={palette.foreground}
          muted={palette.muted}
        />
        <ForecastCard
          title="RAIN OUTLOOK"
          value="20%"
          detail="Low chance of precipitation"
          color={palette.card}
          foreground={palette.foreground}
          muted={palette.muted}
        />
        <ForecastCard
          title="AIR QUALITY"
          value="Good"
          detail="Air quality index · 34"
          color={palette.tertiary}
          foreground={palette.foreground}
          muted={palette.muted}
        />
        <Text style={[styles.disclaimer, { color: palette.muted }]}>
          Migration preview · Sample weather data only
        </Text>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1 },
  content: { paddingHorizontal: 20, paddingTop: 24, paddingBottom: 48, gap: 14 },
  header: { paddingTop: 12, paddingBottom: 10, gap: 5 },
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
