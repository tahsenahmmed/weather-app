import React from 'react';
import { StatusBar, StyleSheet, Text, View } from 'react-native';
import { Camera, Map } from '@maplibre/maplibre-react-native';
import { useWeather } from '../state/WeatherProvider';
import { getWeatherPalette } from '../theme/weatherPalette';
import { spacing, radii, typeScale, fontWeight } from '../theme/designTokens';

const DARK_STYLE = 'https://tiles.openfreemap.org/styles/dark';
const LIGHT_STYLE = 'https://tiles.openfreemap.org/styles/bright';

export function RadarScreen() {
  const { location, dark, snapshot } = useWeather();
  const palette = getWeatherPalette(
    snapshot?.current.weatherCode ?? 2,
    snapshot?.current.isDay ?? true,
    dark,
  );

  return (
    <View style={[styles.screen, { backgroundColor: palette.background }]}>
      <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
      <Map
        style={StyleSheet.absoluteFill}
        mapStyle={dark ? DARK_STYLE : LIGHT_STYLE}
        androidView="texture"
      >
        <Camera
          initialViewState={{
            center: [location.longitude, location.latitude],
            zoom: 8,
          }}
        />
      </Map>

      <View pointerEvents="none" style={styles.headerWrap}>
        <View style={[styles.header, { backgroundColor: palette.card }]}>
          <Text style={[styles.eyebrow, { color: palette.muted }]}>ATMOS WEATHER</Text>
          <Text style={[styles.title, { color: palette.foreground }]}>Radar</Text>
          <Text style={[styles.location, { color: palette.muted }]}>{location.label}</Text>
        </View>
      </View>

      <View style={styles.footerWrap}>
        <View style={[styles.footer, { backgroundColor: palette.card }]}>
          <Text style={[styles.footerTitle, { color: palette.foreground }]}>Radar map foundation</Text>
          <Text style={[styles.footerText, { color: palette.muted }]}>
            Map is ready. Precipitation tiles, playback, and weather layers are the next implementation chunk.
          </Text>
        </View>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, overflow: 'hidden' },
  headerWrap: {
    position: 'absolute',
    top: spacing.lg,
    left: spacing.lg,
    right: spacing.lg,
  },
  header: {
    alignSelf: 'flex-start',
    minWidth: 190,
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
    borderRadius: radii.lg,
  },
  eyebrow: {
    fontSize: typeScale.label,
    fontWeight: fontWeight.bold,
    letterSpacing: 1.2,
  },
  title: {
    marginTop: spacing.xs,
    fontSize: typeScale.headline,
    fontWeight: fontWeight.bold,
  },
  location: {
    marginTop: spacing.xs,
    fontSize: typeScale.caption,
    fontWeight: fontWeight.medium,
  },
  footerWrap: {
    position: 'absolute',
    left: spacing.lg,
    right: spacing.lg,
    bottom: spacing.lg,
  },
  footer: {
    padding: spacing.lg,
    borderRadius: radii.lg,
  },
  footerTitle: {
    fontSize: typeScale.bodyLarge,
    fontWeight: fontWeight.semibold,
  },
  footerText: {
    marginTop: spacing.xs,
    fontSize: typeScale.caption,
    lineHeight: 18,
  },
});
