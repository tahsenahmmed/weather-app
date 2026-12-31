import React, { useEffect, useRef } from 'react';
import { Animated, Easing, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import type { DayForecast } from '../data/weatherApi';
import { spacing, radii, typeScale, fontWeight, layout } from '../theme/designTokens';

type Props = {
  days: DayForecast[];
  accent: string;
  foreground: string;
  muted: string;
  card: string;
  secondary: string;
  background: string;
  onBack: () => void;
};

const SYNODIC_MONTH = 29.530588853;
const NEW_MOON_EPOCH = Date.UTC(2000, 0, 6, 18, 14);

function getMoonPhase(date: Date) {
  const age = ((date.getTime() - NEW_MOON_EPOCH) / 86400000 % SYNODIC_MONTH + SYNODIC_MONTH) % SYNODIC_MONTH;
  const fraction = age / SYNODIC_MONTH;
  const illumination = (1 - Math.cos(2 * Math.PI * fraction)) / 2;
  const phases = [
    [0.03, 'New moon'], [0.22, 'Waxing crescent'], [0.28, 'First quarter'],
    [0.47, 'Waxing gibbous'], [0.53, 'Full moon'], [0.72, 'Waning gibbous'],
    [0.78, 'Last quarter'], [0.97, 'Waning crescent'], [1, 'New moon'],
  ] as const;
  const phase = phases.find(([limit]) => fraction <= limit)?.[1] ?? 'New moon';
  return { age, illumination, phase };
}

function formatTime(value: string | null) {
  if (!value) return 'Unavailable';
  const date = new Date(value);
  return Number.isNaN(date.getTime())
    ? 'Unavailable'
    : date.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' });
}

function formatDuration(seconds: number | null) {
  if (seconds == null || !Number.isFinite(seconds)) return 'Unavailable';
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.round((seconds % 3600) / 60);
  return `${hours}h ${minutes}m`;
}

function uvDescription(value: number | null) {
  if (value == null) return 'Unavailable';
  if (value < 3) return 'Low';
  if (value < 6) return 'Moderate';
  if (value < 8) return 'High';
  if (value < 11) return 'Very high';
  return 'Extreme';
}

function getDaylightProgress(sunrise: string | null | undefined, sunset: string | null | undefined, now = Date.now()) {
  if (!sunrise || !sunset) return { progress: 0, status: 'Daylight timing unavailable' };
  const start = new Date(sunrise).getTime();
  const end = new Date(sunset).getTime();
  if (!Number.isFinite(start) || !Number.isFinite(end) || end <= start) {
    return { progress: 0, status: 'Daylight timing unavailable' };
  }
  const progress = Math.min(1, Math.max(0, (now - start) / (end - start)));
  const remaining = Math.max(0, end - now);
  const untilSunrise = Math.max(0, start - now);
  const duration = (milliseconds: number) => {
    const minutes = Math.ceil(milliseconds / 60000);
    const hours = Math.floor(minutes / 60);
    return hours > 0 ? `${hours}h ${minutes % 60}m` : `${minutes}m`;
  };
  if (now < start) return { progress: 0, status: `Sunrise in ${duration(untilSunrise)}` };
  if (now >= end) return { progress: 1, status: 'Sunset has passed' };
  return { progress, status: `Daylight now · ${duration(remaining)} until sunset` };
}

export function SunMoonScreen({ days, accent, foreground, muted, card, secondary, background, onBack }: Props) {
  const today = days[0];
  const moon = getMoonPhase(new Date());
  const sunMotion = useRef(new Animated.Value(0)).current;
  const moonMotion = useRef(new Animated.Value(0)).current;

  useEffect(() => {
    const sunLoop = Animated.loop(Animated.sequence([
      Animated.timing(sunMotion, { toValue: 1, duration: 2600, easing: Easing.inOut(Easing.sin), useNativeDriver: true }),
      Animated.timing(sunMotion, { toValue: 0, duration: 2600, easing: Easing.inOut(Easing.sin), useNativeDriver: true }),
    ]));
    const moonLoop = Animated.loop(Animated.sequence([
      Animated.timing(moonMotion, { toValue: 1, duration: 4200, easing: Easing.inOut(Easing.sin), useNativeDriver: true }),
      Animated.timing(moonMotion, { toValue: 0, duration: 4200, easing: Easing.inOut(Easing.sin), useNativeDriver: true }),
    ]));
    sunLoop.start();
    moonLoop.start();
    return () => {
      sunLoop.stop();
      moonLoop.stop();
    };
  }, [sunMotion, moonMotion]);

  const sunScale = sunMotion.interpolate({ inputRange: [0, 1], outputRange: [0.94, 1.06] });
  const sunOpacity = sunMotion.interpolate({ inputRange: [0, 1], outputRange: [0.42, 0.78] });
  const moonTilt = moonMotion.interpolate({ inputRange: [0, 1], outputRange: ['-4deg', '4deg'] });
  const moonLift = moonMotion.interpolate({ inputRange: [0, 1], outputRange: [3, -3] });
  const uvDays = days.slice(0, 7);
  const daylight = getDaylightProgress(today?.sunrise, today?.sunset);

  return (
    <View style={[styles.screen, { backgroundColor: background }]}>
      <ScrollView contentContainerStyle={styles.content} showsVerticalScrollIndicator={false}>
        <View style={styles.header}>
          <Pressable accessibilityRole="button" onPress={onBack} style={[styles.back, { backgroundColor: secondary }]}>
            <Text style={[styles.backText, { color: foreground }]}>‹  Back</Text>
          </Pressable>
          <Text style={[styles.kicker, { color: muted }]}>CELESTIAL CONDITIONS</Text>
          <Text style={[styles.title, { color: foreground }]}>Sun & Moon</Text>
          <Text style={[styles.subtitle, { color: muted }]}>Daylight, ultraviolet exposure and lunar phase</Text>
        </View>

        <View style={[styles.celestialHero, { backgroundColor: card, borderColor: secondary }]}>
          <View style={styles.celestialSky}>
            <View style={[styles.skyStar, styles.skyStarOne, { backgroundColor: accent }]} />
            <View style={[styles.skyStar, styles.skyStarTwo, { backgroundColor: accent }]} />
            <View style={[styles.skyStar, styles.skyStarThree, { backgroundColor: accent }]} />
            <Animated.View style={[styles.heroSunGlow, { opacity: sunOpacity, transform: [{ scale: sunScale }] }]} />
            <View style={styles.heroSunCore} />
            <Animated.View style={[styles.heroMoon, { transform: [{ rotate: moonTilt }, { translateY: moonLift }] }]}>
              <View style={[styles.heroMoonShade, { backgroundColor: card }]} />
            </Animated.View>
            <View style={[styles.skyHorizon, { backgroundColor: secondary }]} />
          </View>
          <View style={styles.celestialHeroCopy}>
            <Text style={[styles.heroEyebrow, { color: accent }]}>YOUR SKY TODAY</Text>
            <Text style={[styles.heroTitle, { color: foreground }]}>{daylight.progress >= 1 ? 'A night sky ahead' : daylight.progress <= 0 ? 'A new day awaits' : 'The sun is in motion'}</Text>
            <Text style={[styles.heroCaption, { color: muted }]}>{daylight.status}</Text>
          </View>
        </View>

        <View style={[styles.card, { backgroundColor: card }]}>
          <Text style={[styles.cardLabel, { color: muted }]}>TODAY'S SUN</Text>
          <View style={styles.sunVisualRow}>
            <View style={styles.sunVisual}>
              <Animated.View style={[styles.sunGlow, { opacity: sunOpacity, transform: [{ scale: sunScale }] }]} />
              <View style={styles.sunCore} />
            </View>
            <View style={styles.sunVisualCopy}>
              <Text style={[styles.sunValue, { color: foreground }]}>{formatDuration(today?.daylightSeconds ?? null)}</Text>
              <Text style={[styles.sunCaption, { color: muted }]}>Total daylight</Text>
            </View>
          </View>
          <View style={styles.daylightSection}>
            <View style={styles.daylightHeading}>
              <Text style={[styles.timeLabel, { color: muted }]}>DAYLIGHT TRACK</Text>
              <Text style={[styles.daylightStatus, { color: accent }]}>{daylight.status}</Text>
            </View>
            <View
              accessible
              accessibilityLabel={`Daylight progress ${Math.round(daylight.progress * 100)} percent. ${daylight.status}`}
              style={[styles.daylightTrack, { backgroundColor: secondary }]}
            >
              <View style={[styles.daylightFill, { width: `${daylight.progress * 100}%`, backgroundColor: accent }]} />
              <View style={[styles.daylightMarker, { left: `${daylight.progress * 100}%`, borderColor: card }]} />
            </View>
          </View>
          <View style={styles.sunTimes}>
            <View style={styles.timeBlock}>
              <Text style={[styles.timeLabel, { color: muted }]}>SUNRISE</Text>
              <Text style={[styles.timeValue, { color: foreground }]}>{formatTime(today?.sunrise ?? null)}</Text>
            </View>
            <View style={[styles.sunDivider, { backgroundColor: secondary }]} />
            <View style={styles.timeBlock}>
              <Text style={[styles.timeLabel, { color: muted }]}>SUNSET</Text>
              <Text style={[styles.timeValue, { color: foreground }]}>{formatTime(today?.sunset ?? null)}</Text>
            </View>
          </View>
        </View>

        <View style={[styles.card, { backgroundColor: card }]}>
          <Text style={[styles.cardLabel, { color: muted }]}>MOON PHASE · ESTIMATE</Text>
          <View style={styles.moonRow}>
            <Animated.View
              accessible
              accessibilityLabel={`${moon.phase}, ${Math.round(moon.illumination * 100)} percent illuminated, lunar age ${moon.age.toFixed(1)} days`}
              style={[styles.moonDisc, { backgroundColor: '#E9E6D8', transform: [{ rotate: moonTilt }, { translateY: moonLift }] }]}
            >
              <View style={[
                styles.moonShade,
                {
                  backgroundColor: card,
                  left: moon.illumination < 0.5 ? 'auto' : -2,
                  right: moon.illumination < 0.5 ? -2 : 'auto',
                  width: `${Math.max(0, 1 - Math.abs(moon.illumination - 0.5) * 2) * 52}%`,
                },
              ]} />
            </Animated.View>
            <View style={styles.moonCopy}>
              <Text style={[styles.moonPhase, { color: foreground }]}>{moon.phase}</Text>
              <Text style={[styles.moonMeta, { color: muted }]}>
                {Math.round(moon.illumination * 100)}% illuminated
              </Text>
              <Text style={[styles.moonMeta, { color: muted }]}>
                Lunar age · {moon.age.toFixed(1)} days
              </Text>
            </View>
          </View>
          <Text style={[styles.note, { color: muted }]}>
            Phase and illumination are calculated locally from an approximate lunar cycle; they are not a live ephemeris.
          </Text>
        </View>

        <View style={styles.sectionHeader}>
          <Text style={[styles.sectionTitle, { color: foreground }]}>7-day UV outlook</Text>
          <Text style={[styles.sectionHint, { color: muted }]}>DAILY MAX</Text>
        </View>
        <View style={[styles.card, { backgroundColor: card }]}>
          {uvDays.map((day, index) => {
            const uv = day.uvIndexMax;
            const barWidth = uv == null ? '0%' : `${Math.min(100, Math.max(0, uv / 12 * 100))}%`;
            return (
              <View key={day.date} style={styles.uvRow}>
                <Text style={[styles.uvDay, { color: foreground }]}>{index === 0 ? 'Today' : new Date(`${day.date}T12:00:00`).toLocaleDateString([], { weekday: 'short' })}</Text>
                <View style={[styles.uvTrack, { backgroundColor: secondary }]}>
                  <View style={[styles.uvBar, { width: barWidth, backgroundColor: accent }]} />
                </View>
                <View style={styles.uvValueBlock}>
                  <Text style={[styles.uvValue, { color: foreground }]}>{uv == null ? '—' : uv.toFixed(1)}</Text>
                  <Text style={[styles.uvRisk, { color: muted }]}>{uvDescription(uv)}</Text>
                </View>
              </View>
            );
          })}
        </View>
        <Text style={[styles.footer, { color: muted }]}>Solar and UV data · Open-Meteo. UV index is a forecast, not a personal exposure measurement.</Text>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1 },
  content: { paddingHorizontal: layout.screenGutter, paddingTop: spacing.xl, paddingBottom: 44, gap: 14 },
  header: { gap: 7, paddingBottom: 8 },
  celestialHero: { borderRadius: 30, borderWidth: StyleSheet.hairlineWidth, overflow: 'hidden', paddingBottom: 20 },
  celestialSky: { height: 174, overflow: 'hidden', position: 'relative', justifyContent: 'center', alignItems: 'center' },
  skyStar: { position: 'absolute', width: 4, height: 4, borderRadius: 2, opacity: 0.65 },
  skyStarOne: { top: 34, left: '19%' },
  skyStarTwo: { top: 57, right: '18%', width: 3, height: 3 },
  skyStarThree: { top: 112, left: '35%', width: 3, height: 3 },
  heroSunGlow: { position: 'absolute', width: 124, height: 124, borderRadius: 62, backgroundColor: '#FFB52E', top: 22, left: '25%' },
  heroSunCore: { position: 'absolute', width: 78, height: 78, borderRadius: 39, backgroundColor: '#FFD166', top: 45, left: '34%' },
  heroMoon: { position: 'absolute', width: 48, height: 48, borderRadius: 24, backgroundColor: '#E9E6D8', top: 45, right: '19%', overflow: 'hidden' },
  heroMoonShade: { position: 'absolute', width: 38, height: 48, borderRadius: 24, right: -9, top: 0 },
  skyHorizon: { position: 'absolute', height: 1, bottom: 20, left: 22, right: 22, opacity: 0.8 },
  celestialHeroCopy: { paddingHorizontal: 22, gap: 5 },
  heroEyebrow: { fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 1.7 },
  heroTitle: { fontSize: 22, fontWeight: fontWeight.heavy, letterSpacing: -0.7 },
  heroCaption: { fontSize: 11, fontWeight: fontWeight.medium },
  back: { alignSelf: 'flex-start', borderRadius: radii.md, paddingHorizontal: 14, paddingVertical: spacing.sm, minHeight: layout.minimumTouchTarget, marginBottom: 12 },
  backText: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.bold },
  kicker: { fontSize: 10, letterSpacing: 1.7, fontWeight: fontWeight.heavy },
  title: { fontSize: typeScale.headline + 6, letterSpacing: -1.2, fontWeight: fontWeight.heavy },
  subtitle: { fontSize: typeScale.caption + 1 },
  card: { borderRadius: radii.xl, padding: spacing.xl, gap: spacing.md },
  cardLabel: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 1.4 },
  sunVisualRow: { flexDirection: 'row', alignItems: 'center', gap: 18, paddingVertical: 6 },
  sunVisual: { width: 88, height: 88, alignItems: 'center', justifyContent: 'center' },
  sunGlow: { position: 'absolute', width: 82, height: 82, borderRadius: 41, backgroundColor: '#FFB52E' },
  sunCore: { width: 54, height: 54, borderRadius: 27, backgroundColor: '#FFD166', borderWidth: 1, borderColor: '#FFE5A3' },
  sunVisualCopy: { flex: 1, gap: 2 },
  sunValue: { fontSize: 38, lineHeight: 44, fontWeight: fontWeight.heavy, letterSpacing: -1.5 },
  sunCaption: { fontSize: typeScale.caption + 1 },
  daylightSection: { gap: 9, marginTop: 8 },
  daylightHeading: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 8 },
  daylightStatus: { flex: 1, textAlign: 'right', fontSize: 10, fontWeight: fontWeight.bold },
  daylightTrack: { height: 7, borderRadius: 5, overflow: 'visible', position: 'relative' },
  daylightFill: { height: 7, borderRadius: 5 },
  daylightMarker: { position: 'absolute', top: -3, marginLeft: -6, width: 13, height: 13, borderRadius: 7, borderWidth: 2, backgroundColor: '#FFD166' },
  sunTimes: { flexDirection: 'row', alignItems: 'center', marginTop: 12 },
  timeBlock: { flex: 1, gap: 5 },
  timeLabel: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 1 },
  timeValue: { fontSize: 19, fontWeight: fontWeight.bold },
  sunDivider: { width: 1, height: 38, marginHorizontal: 14 },
  moonRow: { flexDirection: 'row', alignItems: 'center', gap: 18, paddingVertical: 8 },
  moonDisc: { width: 76, height: 76, borderRadius: 38, overflow: 'hidden', justifyContent: 'center' },
  moonShade: { position: 'absolute', top: 0, bottom: 0, borderRadius: 40 },
  moonCopy: { flex: 1, gap: 5 },
  moonPhase: { fontSize: typeScale.title, fontWeight: fontWeight.heavy },
  moonMeta: { fontSize: typeScale.caption, fontWeight: fontWeight.semibold },
  note: { fontSize: 11, lineHeight: 16 },
  sectionHeader: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', marginTop: 8 },
  sectionTitle: { fontSize: typeScale.title, fontWeight: fontWeight.heavy },
  sectionHint: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 1 },
  uvRow: { minHeight: 42, flexDirection: 'row', alignItems: 'center', gap: 10 },
  uvDay: { width: 43, fontSize: typeScale.caption, fontWeight: fontWeight.bold },
  uvTrack: { flex: 1, height: 8, borderRadius: 5, overflow: 'hidden' },
  uvBar: { height: 8, borderRadius: 5 },
  uvValueBlock: { width: 54, alignItems: 'flex-end', gap: 1 },
  uvValue: { fontSize: typeScale.caption + 1, fontWeight: fontWeight.heavy },
  uvRisk: { fontSize: 9, fontWeight: fontWeight.semibold },
  footer: { fontSize: 10, lineHeight: 15, textAlign: 'center', marginTop: 4 },
});
