import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Animated,
  Easing,
  Pressable,
  ScrollView,
  StatusBar,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { Camera, GeoJSONSource, Layer, Map, RasterSource } from '@maplibre/maplibre-react-native';
import { useWeather } from '../state/WeatherProvider';
import { getWeatherPalette } from '../theme/weatherPalette';
import { spacing, radii, typeScale, fontWeight } from '../theme/designTokens';
import {
  buildWeatherGridGeoJson,
  fetchWeatherGrid,
  formatWeatherLayerValue,
  weatherLayerDescription,
  weatherLayerLabel,
  weatherLayerLegend,
  WEATHER_MODEL_LAYERS,
  type WeatherGridPoint,
  type WeatherModelLayer,
} from '../data/weatherGrid';
import {
  buildRadarTileUrl,
  fetchRadarFeed,
  getLatestObservedFrameIndex,
  type RadarFeed,
} from '../data/radarApi';

const DARK_STYLE = 'https://tiles.openfreemap.org/styles/dark';
const LIGHT_STYLE = 'https://tiles.openfreemap.org/styles/bright';
const FRAME_INTERVAL_MS = 700;

function formatFrameTime(timestamp: number): string {
  return new Date(timestamp * 1000).toLocaleTimeString([], {
    hour: 'numeric',
    minute: '2-digit',
  });
}

export function RadarScreen() {
  const { location, dark, snapshot } = useWeather();
  const [feed, setFeed] = useState<RadarFeed | null>(null);
  const [frameIndex, setFrameIndex] = useState(-1);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);
  const [playing, setPlaying] = useState(false);
  const [selectedLayer, setSelectedLayer] = useState<'rain' | WeatherModelLayer>('rain');
  const [weatherGrid, setWeatherGrid] = useState<WeatherGridPoint[]>([]);
  const [gridLoading, setGridLoading] = useState(false);
  const gridRequestRef = useRef<AbortController | null>(null);
  const radarRequestId = useRef(0);
  const sheetMotion = useRef(new Animated.Value(0)).current;
  const playbackPulse = useRef(new Animated.Value(0)).current;
  const palette = getWeatherPalette(
    snapshot?.current.weatherCode ?? 2,
    snapshot?.current.isDay ?? true,
    dark,
  );
  const frames = feed?.frames ?? [];
  const frame = frameIndex >= 0 ? frames[frameIndex] : undefined;

  const loadRadar = useCallback(async () => {
    const requestId = ++radarRequestId.current;
    setLoading(true);
    setError(false);
    setPlaying(false);
    try {
      const result = await fetchRadarFeed();
      if (requestId !== radarRequestId.current) return;
      const latestObservedIndex = getLatestObservedFrameIndex(
        result.frames,
        Math.floor(Date.now() / 1000),
      );
      const initialIndex = latestObservedIndex >= 0 ? latestObservedIndex : 0;
      if (!result.frames[initialIndex]) throw new Error('No radar frame is available');
      setFeed(result);
      setFrameIndex(initialIndex);
    } catch {
      if (requestId === radarRequestId.current) setError(true);
    } finally {
      if (requestId === radarRequestId.current) setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadRadar();
    return () => { radarRequestId.current += 1; };
  }, [loadRadar]);

  useEffect(() => {
    const entrance = Animated.timing(sheetMotion, {
      toValue: 1,
      duration: 420,
      easing: Easing.out(Easing.cubic),
      useNativeDriver: true,
    });
    entrance.start();
    return () => entrance.stop();
  }, [sheetMotion]);

  useEffect(() => {
    if (!playing) {
      playbackPulse.stopAnimation();
      playbackPulse.setValue(0);
      return undefined;
    }
    const pulse = Animated.loop(
      Animated.sequence([
        Animated.timing(playbackPulse, { toValue: 1, duration: 620, useNativeDriver: true, isInteraction: false }),
        Animated.timing(playbackPulse, { toValue: 0, duration: 620, useNativeDriver: true, isInteraction: false }),
      ]),
    );
    pulse.start();
    return () => pulse.stop();
  }, [playing, playbackPulse]);

  const loadModelGrid = useCallback(async () => {
    gridRequestRef.current?.abort();
    const controller = new AbortController();
    gridRequestRef.current = controller;
    setGridLoading(true);
    try {
      const points = await fetchWeatherGrid(
        location.latitude,
        location.longitude,
        controller.signal,
      );
      if (!controller.signal.aborted) setWeatherGrid(points);
    } catch {
      if (!controller.signal.aborted) setWeatherGrid([]);
    } finally {
      if (gridRequestRef.current === controller) {
        gridRequestRef.current = null;
        setGridLoading(false);
      }
    }
  }, [location.latitude, location.longitude]);

  useEffect(() => {
    void loadModelGrid();
    return () => {
      gridRequestRef.current?.abort();
      gridRequestRef.current = null;
    };
  }, [loadModelGrid]);

  useEffect(() => {
    if (!playing || frames.length < 2) return undefined;

    const timer = setInterval(() => {
      setFrameIndex(current => current < 0 || current >= frames.length - 1 ? 0 : current + 1);
    }, FRAME_INTERVAL_MS);

    return () => clearInterval(timer);
  }, [playing, frames.length]);

  const selectFrame = (index: number) => {
    setPlaying(false);
    setFrameIndex(Math.max(0, Math.min(index, frames.length - 1)));
  };

  const tileUrl = selectedLayer === 'rain' && feed && frame ? buildRadarTileUrl(feed, frame) : null;
  const weatherShape = selectedLayer === 'rain' || weatherGrid.length === 0
    ? null
    : buildWeatherGridGeoJson(weatherGrid, selectedLayer);
  const nearestSample = weatherGrid.reduce<WeatherGridPoint | null>((nearest, point) => {
    if (!nearest) return point;
    const distance = (point.latitude - location.latitude) ** 2 +
      (point.longitude - location.longitude) ** 2;
    const nearestDistance = (nearest.latitude - location.latitude) ** 2 +
      (nearest.longitude - location.longitude) ** 2;
    return distance < nearestDistance ? point : nearest;
  }, null);
  const selectedValue = selectedLayer === 'rain'
    ? null
    : nearestSample?.values[
      selectedLayer === 'clouds' ? 'cloud_cover'
        : selectedLayer === 'temperature' ? 'temperature_2m'
          : selectedLayer === 'wind' ? 'wind_speed_10m'
            : selectedLayer === 'humidity' ? 'relative_humidity_2m'
              : selectedLayer === 'uv' ? 'uv_index' : 'pressure_msl'
    ];

  return (
    <View style={[styles.screen, { backgroundColor: palette.background }]}>
      <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
      <Map
        style={StyleSheet.absoluteFill}
        mapStyle={dark ? DARK_STYLE : LIGHT_STYLE}
        androidView="texture"
      >
        <Camera
          key={`${location.latitude}:${location.longitude}`}
          initialViewState={{
            center: [location.longitude, location.latitude],
            zoom: 5.5,
          }}
        />
        {selectedLayer !== 'rain' && weatherShape ? (
          <GeoJSONSource
            id="atmos-weather-model-source"
            data={weatherShape as any}
          >
            <Layer
              id="atmos-weather-model-halo"
              type="circle"
              source="atmos-weather-model-source"
              paint={{
                'circle-color': ['get', 'color'],
                'circle-radius': ['interpolate', ['linear'], ['zoom'], 3, 34, 5, 48, 8, 66, 11, 78],
                'circle-blur': 1.8,
                'circle-opacity': 0.12,
                'circle-stroke-width': 0,
              } as any}
            />
            <Layer
              id="atmos-weather-model-glow"
              type="circle"
              source="atmos-weather-model-source"
              paint={{
                'circle-color': ['get', 'color'],
                'circle-radius': ['interpolate', ['linear'], ['zoom'], 3, 15, 5, 24, 8, 34, 11, 42],
                'circle-blur': 1.35,
                'circle-opacity': 0.28,
                'circle-stroke-width': 0,
              } as any}
            />
          </GeoJSONSource>
        ) : null}
        {tileUrl && feed ? (
          <RasterSource
            id="atmos-precipitation-source"
            tiles={[tileUrl]}
            tileSize={256}
            maxzoom={feed.maxNativeZoom}
            attribution={feed.source}
          >
            <Layer
              id="atmos-precipitation-layer"
              type="raster"
              source="atmos-precipitation-source"
              paint={{ 'raster-opacity': 0.78, 'raster-fade-duration': 180 }}
            />
          </RasterSource>
        ) : null}
      </Map>

      <Animated.View pointerEvents="box-none" style={[styles.headerWrap, { opacity: sheetMotion, transform: [{ translateY: sheetMotion.interpolate({ inputRange: [0, 1], outputRange: [-18, 0] }) }] }]}>
        <View style={[styles.header, { backgroundColor: palette.card }]}>
          <Text style={[styles.eyebrow, { color: palette.muted }]}>ATMOS WEATHER</Text>
          <Text style={[styles.title, { color: palette.foreground }]}>Weather layers</Text>
          <Text style={[styles.location, { color: palette.muted }]}>{location.label}</Text>
        </View>
      </Animated.View>

      <Animated.View style={[styles.footerWrap, { opacity: sheetMotion, transform: [{ translateY: sheetMotion.interpolate({ inputRange: [0, 1], outputRange: [36, 0] }) }] }]}>
        <View style={[styles.footer, { backgroundColor: palette.card }]}>
          <View style={styles.footerHeading}>
            <View style={styles.footerCopy}>
              <Text style={[styles.footerTitle, { color: palette.foreground }]}>
                {selectedLayer === 'rain'
                  ? loading ? 'Loading radar' : error ? 'Radar unavailable' : 'Precipitation'
                  : weatherLayerLabel(selectedLayer)}
              </Text>
              <Text style={[styles.footerText, { color: palette.muted }]}>
                {selectedLayer === 'rain' && loading
                  ? 'Fetching the latest radar frames…'
                  : selectedLayer === 'rain' && error
                    ? 'Radar imagery could not be loaded. Check your connection and retry.'
                    : selectedLayer === 'rain'
                    ? `${feed?.source ?? 'Radar'} · ${frame?.kind === 'nowcast' ? 'Forecast' : 'Observed'} · ${frame ? formatFrameTime(frame.time) : ''}`
                    : gridLoading
                      ? 'Loading local weather model…'
                      : selectedValue == null
                        ? 'Model data unavailable for this area'
                        : `${weatherLayerDescription(selectedLayer)} · Near ${formatWeatherLayerValue(selectedLayer, selectedValue)}`}
              </Text>
            </View>
            {selectedLayer === 'rain' ? (loading ? (
              <ActivityIndicator color={palette.accent} />
            ) : (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Refresh radar"
                onPress={() => {
                  if (selectedLayer === 'rain') void loadRadar();
                  else void loadModelGrid();
                }}
                style={[styles.refreshButton, { backgroundColor: translucentSurface(palette.secondary, 0.58), borderWidth: 0 }]}
              >
                <Text style={[styles.refreshText, { color: palette.foreground }]}>Refresh</Text>
              </Pressable>
            )) : gridLoading ? (
              <ActivityIndicator color={palette.accent} />
            ) : (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Refresh weather model"
                onPress={() => void loadModelGrid()}
                style={[styles.refreshButton, { backgroundColor: translucentSurface(palette.secondary, 0.58), borderWidth: 0 }]}
              >
                <Text style={[styles.refreshText, { color: palette.foreground }]}>Refresh</Text>
              </Pressable>
            )}
          </View>

          <Text style={[styles.controlEyebrow, { color: palette.muted }]}>MAP LAYERS</Text>
          <ScrollView
            horizontal
            showsHorizontalScrollIndicator={false}
            contentContainerStyle={styles.layerSelector}
          >
            {(['rain', ...WEATHER_MODEL_LAYERS] as Array<'rain' | WeatherModelLayer>).map(layer => {
              const active = selectedLayer === layer;
              const label = layer === 'rain' ? 'Rain' : weatherLayerLabel(layer);
              return (
                <Pressable
                  key={layer}
                  accessibilityRole="button"
                  accessibilityState={{ selected: active }}
                  onPress={() => {
                    setPlaying(false);
                    setSelectedLayer(layer);
                    if (layer !== 'rain' && weatherGrid.length === 0 && !gridLoading) {
                      void loadModelGrid();
                    }
                  }}
                  style={[
                    styles.layerChip,
                    { backgroundColor: active ? translucentSurface(palette.accent, 0.88) : translucentSurface(palette.secondary, 0.58), borderWidth: 0 },
                  ]}
                >
                  <Text style={[
                    styles.layerChipText,
                    { color: active ? palette.background : palette.foreground },
                  ]}>{label}</Text>
                </Pressable>
              );
            })}
          </ScrollView>

          {!loading && !error && selectedLayer === 'rain' && frames.length > 1 ? (
            <View style={styles.playback}>
              <View style={styles.playbackHeading}>
                <View style={styles.playbackStatus}>
                  <Animated.View style={[styles.playbackStatusDot, { backgroundColor: playing ? palette.accent : palette.muted, opacity: playing ? playbackPulse.interpolate({ inputRange: [0, 1], outputRange: [0.45, 1] }) : 0.7, transform: [{ scale: playing ? playbackPulse.interpolate({ inputRange: [0, 1], outputRange: [0.82, 1.2] }) : 1 }] }]} />
                  <Text style={[styles.controlEyebrow, { color: palette.muted }]}>{playing ? 'PLAYING RADAR' : 'RADAR PLAYBACK'}</Text>
                </View>
                <Text style={[styles.frameCountText, { color: palette.muted }]}>{frames.length} frames</Text>
              </View>
              <View style={styles.playbackButtons}>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel="Previous radar frame"
                  disabled={frameIndex <= 0}
                  onPress={() => selectFrame(frameIndex - 1)}
                  style={[styles.controlButton, { backgroundColor: translucentSurface(palette.secondary, 0.58), borderWidth: 0, opacity: frameIndex <= 0 ? 0.45 : 1 }]}
                >
                  <Text style={[styles.controlText, { color: palette.foreground }]}>‹</Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={playing ? 'Pause radar animation' : 'Play radar animation'}
                  onPress={() => {
                    if (playing) {
                      setPlaying(false);
                    } else {
                      if (frameIndex >= frames.length - 1) setFrameIndex(0);
                      setPlaying(true);
                    }
                  }}
                  style={[styles.playButton, { backgroundColor: palette.accent }]}
                >
                  <Text style={[styles.playText, { color: palette.background }]}>
                    {playing ? 'Pause' : 'Play'}
                  </Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel="Next radar frame"
                  disabled={frameIndex >= frames.length - 1}
                  onPress={() => selectFrame(frameIndex + 1)}
                  style={[styles.controlButton, { backgroundColor: translucentSurface(palette.secondary, 0.58), borderWidth: 0, opacity: frameIndex >= frames.length - 1 ? 0.45 : 1 }]}
                >
                  <Text style={[styles.controlText, { color: palette.foreground }]}>›</Text>
                </Pressable>
                <View style={styles.frameCount}>
                  <Text style={[styles.frameCountText, { color: palette.muted }]}>
                    {frameIndex + 1} / {frames.length}
                  </Text>
                </View>
              </View>
              <View style={[styles.playbackProgressTrack, { backgroundColor: translucentSurface(palette.secondary, 0.58), borderWidth: 0 }]}>
                <View style={[styles.playbackProgressFill, { backgroundColor: palette.accent, width: `${frames.length > 1 ? (frameIndex / (frames.length - 1)) * 100 : 0}%` }]} />
              </View>
              <ScrollView
                horizontal
                showsHorizontalScrollIndicator={false}
                contentContainerStyle={styles.timeline}
              >
                {frames.map((item, index) => (
                  <Pressable
                    key={item.time}
                    accessibilityRole="button"
                    accessibilityLabel={`Show ${item.kind === 'nowcast' ? 'forecast' : 'observed'} radar frame at ${formatFrameTime(item.time)}`}
                    onPress={() => selectFrame(index)}
                    style={[
                      styles.timelineItem,
                      { backgroundColor: index === frameIndex ? palette.accent : palette.secondary },
                    ]}
                  >
                    <Text style={[
                      styles.timelineText,
                      { color: index === frameIndex ? palette.background : palette.muted },
                    ]}>
                      {item.kind === 'nowcast' ? 'FCST' : 'OBS'} · {formatFrameTime(item.time)}
                    </Text>
                  </Pressable>
                ))}
              </ScrollView>
            </View>
          ) : null}

          {!loading && (selectedLayer !== 'rain' ? weatherGrid.length > 0 : !error) ? (
            <View style={styles.legend}>
              {(selectedLayer === 'rain'
                ? [
                    { label: 'Light', color: '#80D8FF' },
                    { label: 'Moderate', color: '#28A9E0' },
                    { label: 'Heavy', color: '#35C66B' },
                    { label: 'Very heavy', color: '#FFD43B' },
                    { label: 'Intense', color: '#FF7043' },
                    { label: 'Extreme', color: '#E53935' },
                  ]
                : weatherLayerLegend(selectedLayer)
              ).map(({ label, color }) => (
                <View key={label} style={styles.legendItem}>
                  <View style={[styles.legendSwatch, { backgroundColor: color }]} />
                  <Text style={[styles.legendLabel, { color: palette.muted }]}>{label}</Text>
                </View>
              ))}
            </View>
          ) : null}
        </View>
      </Animated.View>
    </View>
  );
}

function translucentSurface(color: string, opacity = 0.68): string {
  const value = color.replace('#', '');
  const normalized = value.length === 3 ? value.split('').map(part => part + part).join('') : value;
  const numeric = parseInt(normalized, 16);
  return `rgba(${(numeric >> 16) & 255}, ${(numeric >> 8) & 255}, ${numeric & 255}, ${opacity})`;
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
    borderRadius: radii.xl,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: 'rgba(150, 170, 190, 0.22)',
    elevation: 5,
    shadowColor: '#000000',
    shadowOpacity: 0.12,
    shadowRadius: 14,
    shadowOffset: { width: 0, height: 5 },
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
    borderRadius: 30,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: 'rgba(128, 145, 165, 0.24)',
    elevation: 12,
    shadowColor: '#000000',
    shadowOpacity: 0.18,
    shadowRadius: 22,
    shadowOffset: { width: 0, height: 8 },
  },
  footerHeading: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
  },
  footerCopy: { flex: 1 },
  footerTitle: {
    fontSize: typeScale.bodyLarge,
    fontWeight: fontWeight.semibold,
  },
  footerText: {
    marginTop: spacing.xs,
    fontSize: typeScale.caption,
    lineHeight: 18,
  },
  refreshButton: {
    minHeight: 40,
    paddingHorizontal: spacing.md,
    justifyContent: 'center',
    borderRadius: radii.pill,
  },
  refreshText: { fontSize: typeScale.caption, fontWeight: fontWeight.semibold },
  controlEyebrow: {
    fontSize: 9,
    fontWeight: fontWeight.bold,
    letterSpacing: 1.4,
    marginTop: spacing.md,
  },
  layerSelector: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.xs,
    paddingTop: spacing.sm,
    paddingBottom: spacing.xs,
  },
  layerChip: {
    minHeight: 40,
    paddingHorizontal: spacing.md,
    borderRadius: radii.pill,
    justifyContent: 'center',
  },
  layerChipText: { fontSize: typeScale.caption, fontWeight: fontWeight.semibold },
  playback: { marginTop: spacing.md },
  playbackHeading: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', marginBottom: spacing.sm },
  playbackStatus: { flexDirection: 'row', alignItems: 'center', gap: spacing.sm },
  playbackStatusDot: { width: 7, height: 7, borderRadius: 4 },
  playbackProgressTrack: { height: 4, borderRadius: 3, overflow: 'hidden', marginTop: spacing.md },
  playbackProgressFill: { height: 4, borderRadius: 3 },
  playbackButtons: { flexDirection: 'row', alignItems: 'center', gap: spacing.sm },
  controlButton: {
    width: 42,
    height: 42,
    borderRadius: radii.pill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  controlText: { fontSize: 26, lineHeight: 30, fontWeight: fontWeight.medium },
  playButton: {
    minWidth: 76,
    height: 42,
    paddingHorizontal: spacing.md,
    borderRadius: radii.pill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  playText: { fontSize: typeScale.caption, fontWeight: fontWeight.bold },
  frameCount: { flex: 1, alignItems: 'flex-end' },
  frameCountText: { fontSize: typeScale.caption, fontWeight: fontWeight.medium },
  timeline: { gap: spacing.xs, paddingTop: spacing.sm, paddingBottom: spacing.xs },
  timelineItem: {
    minHeight: 32,
    paddingHorizontal: spacing.sm,
    borderRadius: radii.pill,
    justifyContent: 'center',
  },
  timelineText: { fontSize: typeScale.label, fontWeight: fontWeight.semibold },
  legend: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    columnGap: spacing.md,
    rowGap: spacing.sm,
    marginTop: spacing.md,
  },
  legendItem: { flexDirection: 'row', alignItems: 'center', gap: spacing.xs },
  legendSwatch: { width: 10, height: 10, borderRadius: radii.pill },
  legendLabel: { fontSize: typeScale.label, fontWeight: fontWeight.medium },
});
