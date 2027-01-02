import React, { useEffect, useMemo, useRef, useState } from 'react';
import { useNavigation } from '@react-navigation/native';
import {
  ActivityIndicator,
  Animated,
  Dimensions,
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
import { summarizeRainWindow } from '../data/rainSummary';
import { getEuropeanAqiInfo } from '../data/airQuality';
import { buildWeatherNotices } from '../data/weatherNotices';
import { useWeather } from '../state/WeatherProvider';
import { selectionHaptic } from '../feedback/haptics';
import { getWeatherPalette } from '../theme/weatherPalette';
import { GlassBackdrop } from '../components/GlassBackdrop';
import { WeatherScene } from '../components/WeatherScene';
import { LinearGradient } from 'expo-linear-gradient';
import { formatTemperature, formatWind, formatPressure, formatPrecipitation, formatWindDirection, formatVisibility } from '../data/weatherUnits';
import { spacing, radii, typeScale, fontWeight, layout } from '../theme/designTokens';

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
    loadWeather, toggleTheme, updateUnit, locationNotice, cacheAgeMs, cacheIsStale,
  } = useWeather();
  const navigation = useNavigation<any>();
  const scrollY = useRef(new Animated.Value(0)).current;
  const ambientPulse = useRef(new Animated.Value(0)).current;
  const scrollViewRef = useRef<React.ElementRef<typeof ScrollView>>(null);
  const [isBarCompact, setIsBarCompact] = useState(false);
  useEffect(() => {
    const pulse = Animated.loop(
      Animated.sequence([
        Animated.timing(ambientPulse, { toValue: 1, duration: 4200, useNativeDriver: true, isInteraction: false }),
        Animated.timing(ambientPulse, { toValue: 0, duration: 4200, useNativeDriver: true, isInteraction: false }),
      ]),
    );
    pulse.start();
    return () => pulse.stop();
  }, [ambientPulse]);
  useEffect(() => {
    const listenerId = scrollY.addListener(({ value }) => {
      const compact = value >= 220;
      setIsBarCompact(previous => previous === compact ? previous : compact);
    });
    return () => scrollY.removeListener(listenerId);
  }, [scrollY]);
  const screenWidth = Dimensions.get('window').width;
  const collapse = scrollY.interpolate({ inputRange: [0, 280], outputRange: [0, 1], extrapolate: 'clamp' });
  const barScaleX = collapse.interpolate({ inputRange: [0, 1], outputRange: [1, Math.min(270, screenWidth - 72) / Math.max(1, screenWidth - 40)] });
  const barScaleY = collapse.interpolate({ inputRange: [0, 1], outputRange: [1, 56 / 210] });
  const barOffsetY = collapse.interpolate({ inputRange: [0, 1], outputRange: [0, -159] });
  const barSurfaceOpacity = collapse.interpolate({ inputRange: [0, 0.35, 1], outputRange: [0, 0, 1] });
  // Typography is cross-faded between thin glass lettering and a bold compact face.
  // Opacity is native-driver compatible and keeps the morph continuous on Android.
  const thinTemperatureOpacity = collapse.interpolate({ inputRange: [0, 0.42, 0.78], outputRange: [1, 1, 0], extrapolate: 'clamp' });
  const boldTemperatureOpacity = collapse.interpolate({ inputRange: [0.28, 0.62, 0.82], outputRange: [0, 1, 1], extrapolate: 'clamp' });
  const heroTemperatureOpacity = collapse.interpolate({ inputRange: [0, 0.18, 0.5], outputRange: [0.58, 0.42, 0], extrapolate: 'clamp' });
  const expandedContentOpacity = collapse.interpolate({ inputRange: [0, 0.58, 0.82], outputRange: [1, 1, 0], extrapolate: 'clamp' });
  const compactBarOpacity = collapse.interpolate({ inputRange: [0.58, 0.82, 1], outputRange: [0, 1, 1], extrapolate: 'clamp' });
  const compactBarScale = collapse.interpolate({ inputRange: [0.58, 0.82, 1], outputRange: [0.96, 1, 1], extrapolate: 'clamp' });
  const compactBarTranslateY = collapse.interpolate({ inputRange: [0.58, 0.82, 1], outputRange: [10, 0, 0], extrapolate: 'clamp' });

  const weatherCode = snapshot?.current.weatherCode ?? 2;
  const isDay = snapshot?.current.isDay ?? true;
  const palette = useMemo(
    () => getWeatherPalette(weatherCode, isDay, dark),
    [weatherCode, isDay, dark],
  );
  const current = snapshot?.current;
  const days = snapshot?.daily ?? [];
  const today = days[0];
  const todayLow = today?.minTemperature ?? null;
  const todayHigh = today?.maxTemperature ?? null;
  const todayRange = todayLow != null && todayHigh != null ? Math.max(1, todayHigh - todayLow) : 1;
  const currentRangeProgress = current && todayLow != null && todayHigh != null
    ? Math.max(0, Math.min(1, (current.temperature - todayLow) / todayRange))
    : 0.5;
  const condition = current ? describeWeather(current.weatherCode) : 'Loading conditions…';
  const hours = snapshot?.hourly ?? [];
  const forecastMin = days.length ? Math.min(...days.map(day => day.minTemperature)) : 0;
  const forecastSpan = days.length ? Math.max(1, Math.max(...days.map(day => day.maxTemperature)) - forecastMin) : 1;
  const nextSixHours = hours.slice(0, 6);
  const nextThreeHours = hours.slice(0, 3);
  const rainSummary = summarizeRainWindow(nextSixHours);
  const rainChance = rainSummary?.peakProbability ?? null;
  const formatTemp = (value: number) => formatTemperature(value, units.temperature);
  const formatHour = (value: string) =>
    new Date(value).toLocaleTimeString([], { hour: 'numeric' });
  const formatClock = (value?: string | null) => {
    if (!value) return '—';
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? '—' : date.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' });
  };
  const daylightLabel = today?.daylightSeconds != null
    ? `${Math.floor(today.daylightSeconds / 3600)}h ${Math.round((today.daylightSeconds % 3600) / 60)}m`
    : '—';
  const formatDay = (value: string, index: number) =>
    index === 0 ? 'Today' : new Date(`${value}T12:00:00`).toLocaleDateString([], { weekday: 'short' });
  const weatherNotices = useMemo(() => buildWeatherNotices(snapshot, units), [snapshot, units]);
  const translucentSurface = (color: string, opacity = 0.72) => {
    const value = color.replace('#', '');
    const normalized = value.length === 3 ? value.split('').map(part => part + part).join('') : value;
    const numeric = parseInt(normalized, 16);
    return `rgba(${(numeric >> 16) & 255}, ${(numeric >> 8) & 255}, ${numeric & 255}, ${opacity})`;
  };

  const airQuality = snapshot?.airQuality;
  const aqi = airQuality?.europeanAqi ?? null;
  const aqiInfo = getEuropeanAqiInfo(aqi);
  const pm25 = airQuality?.pm25 ?? null;
  const airQualityTime = airQuality?.time
    ? new Date(airQuality.time).toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })
    : null;

  return (
    <LinearGradient
      colors={[palette.background, translucentSurface(palette.accent, dark ? 0.11 : 0.075), palette.background]}
      locations={[0, 0.48, 1]}
      start={{ x: 0, y: 0 }}
      end={{ x: 1, y: 1 }}
      style={styles.screen}
    >
      <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
      <Animated.ScrollView
        ref={scrollViewRef}
        onScroll={Animated.event([{ nativeEvent: { contentOffset: { y: scrollY } } }], { useNativeDriver: true })}
        scrollEventThrottle={16}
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
                style={({ pressed }) => [styles.iconControl, { backgroundColor: translucentSurface(palette.secondary, 0.58), opacity: pressed ? 0.72 : 1 }]}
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

        <View style={[styles.hero, { backgroundColor: translucentSurface(palette.card, 0.42), borderColor: translucentSurface(palette.accent, 0.34), borderWidth: StyleSheet.hairlineWidth }]}>
          <GlassBackdrop accent={palette.accent} intensity={46} />
          <View pointerEvents="none" style={[styles.heroOrbit, { borderColor: palette.accent + '20' }]} />
          <View pointerEvents="none" style={[styles.heroOrbitInner, { borderColor: palette.accent + '28' }]} />
          <Animated.View pointerEvents="none" style={[styles.heroAura, { backgroundColor: palette.accent, opacity: ambientPulse.interpolate({ inputRange: [0, 1], outputRange: [0.055, 0.15] }), transform: [{ scale: ambientPulse.interpolate({ inputRange: [0, 1], outputRange: [0.88, 1.12] }) }, { translateX: ambientPulse.interpolate({ inputRange: [0, 1], outputRange: [18, -10] }) }] }]} />
          <View pointerEvents="none" style={[styles.heroAuraCore, { backgroundColor: palette.secondary }]} />
          <View style={styles.heroTop}>
            <View style={styles.heroHeading}>
              <View style={[styles.liveConditionPill, { backgroundColor: palette.secondary }]}>
                <View style={[styles.liveConditionDot, { backgroundColor: palette.accent }]} />
                <Text style={[styles.liveConditionText, { color: palette.foreground }]}>LIVE CONDITIONS</Text>
              </View>
              <Text style={[styles.heroCondition, { color: palette.foreground }]}>{condition}</Text>
            </View>
            <WeatherScene weatherCode={weatherCode} isDay={isDay} accent={palette.accent} muted={palette.muted} />
          </View>
          <Animated.Text style={[styles.temperature, { color: translucentSurface(palette.foreground, 0.72), opacity: heroTemperatureOpacity }]}>
            {current ? formatTemp(current.temperature) : '--°'}
          </Animated.Text>
          <Text style={[styles.feelsLike, { color: palette.muted }]}>
            {current ? `Feels like ${formatTemp(current.feelsLike)}` : 'Connecting to Open-Meteo…'}
          </Text>
          {todayLow != null && todayHigh != null ? (
            <View style={styles.todayRange}>
              <View style={styles.todayRangeLabels}>
                <Text style={[styles.todayRangeLabel, { color: palette.muted }]}>LOW <Text style={{ color: palette.foreground }}>{formatTemp(todayLow)}</Text></Text>
                <Text style={[styles.todayRangeCaption, { color: palette.muted }]}>TODAY'S RANGE</Text>
                <Text style={[styles.todayRangeLabel, { color: palette.muted }]}>HIGH <Text style={{ color: palette.foreground }}>{formatTemp(todayHigh)}</Text></Text>
              </View>
              <View style={[styles.todayRangeTrack, { backgroundColor: palette.secondary }]}>
                <View style={[styles.todayRangeFill, { backgroundColor: palette.accent }]} />
                <View style={[styles.todayRangeMarker, { left: `${currentRangeProgress * 100}%`, backgroundColor: palette.foreground, borderColor: palette.card }]} />
              </View>
            </View>
          ) : null}
          <View style={[styles.heroDivider, { backgroundColor: palette.muted }]} />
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
              <Text style={[styles.heroStatValue, { color: palette.foreground }]}>{current ? formatWindDirection(current.windDirection) + ' · ' + formatWind(current.windSpeed, units.wind) : '—'}</Text>
            </View>
          </View>
        </View>

        <View style={[styles.daylightCard, { backgroundColor: translucentSurface(palette.card, 0.38), borderColor: translucentSurface(palette.accent, 0.34) }]}>
          <GlassBackdrop accent={palette.accent} intensity={34} />
          <View style={styles.daylightCardHeader}>
            <View style={styles.daylightCardHeading}>
              <Text style={[styles.daylightEyebrow, { color: palette.accent }]}>DAYLIGHT</Text>
              <Text style={[styles.daylightTitle, { color: palette.foreground }]}>The shape of today</Text>
            </View>
            <View style={[styles.daylightGlyph, { backgroundColor: palette.secondary }]}>
              <Text style={[styles.daylightGlyphText, { color: palette.accent }]}>☼</Text>
            </View>
          </View>
          <View style={styles.daylightTimeline}>
            <View style={styles.daylightPoint}>
              <View style={[styles.daylightPointDot, { backgroundColor: palette.accent }]} />
              <Text style={[styles.daylightPointLabel, { color: palette.muted }]}>SUNRISE</Text>
              <Text style={[styles.daylightPointValue, { color: palette.foreground }]}>{formatClock(today?.sunrise)}</Text>
            </View>
            <View style={[styles.daylightTrack, { backgroundColor: palette.secondary }]}>
              <View style={[styles.daylightTrackFill, { backgroundColor: palette.accent }]} />
            </View>
            <View style={[styles.daylightPoint, styles.daylightPointEnd]}>
              <View style={[styles.daylightPointDot, { backgroundColor: palette.accent }]} />
              <Text style={[styles.daylightPointLabel, { color: palette.muted }]}>SUNSET</Text>
              <Text style={[styles.daylightPointValue, { color: palette.foreground }]}>{formatClock(today?.sunset)}</Text>
            </View>
          </View>
          <View style={[styles.daylightDuration, { backgroundColor: palette.secondary }]}>
            <Text style={[styles.daylightDurationLabel, { color: palette.muted }]}>TOTAL DAYLIGHT</Text>
            <Text style={[styles.daylightDurationValue, { color: palette.foreground }]}>{daylightLabel}</Text>
          </View>
        </View>

        {!snapshot && !error ? (
          <View style={styles.loading}>
            <ActivityIndicator color={palette.accent} />
            <Text style={[styles.loadingText, { color: palette.muted }]}>Fetching live forecast</Text>
          </View>
        ) : null}
        {error ? (
          <View style={styles.errorRow}>
            <Text style={styles.error}>{error}</Text>
            <Pressable onPress={() => { void loadWeather(); }} disabled={refreshing} style={styles.retryButton}>
              <Text style={styles.retryText}>{refreshing ? 'Retrying…' : 'Retry'}</Text>
            </Pressable>
          </View>
        ) : null}
        {locationNotice ? (
          <View style={[styles.statusNotice, { backgroundColor: palette.secondary }]}>
            <Text style={[styles.statusNoticeText, { color: palette.foreground }]}>{locationNotice}</Text>
          </View>
        ) : null}
        {snapshot && cacheAgeMs != null && cacheAgeMs > 0 && (cacheIsStale || refreshing) ? (
          <View style={[styles.statusNotice, { backgroundColor: palette.secondary }]}>
            <Text style={[styles.statusNoticeText, { color: palette.muted }]}>
              {refreshing ? 'Updating forecast · showing saved weather' : 'Showing saved weather'} · updated {Math.max(1, Math.round(cacheAgeMs / 60000))} min ago
            </Text>
          </View>
        ) : null}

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
          detail={rainSummary == null
            ? 'Precipitation probability unavailable'
            : rainSummary.peakProbability < 30
              ? 'Low chance of rain through the next 6 hours'
              : rainSummary.windowStart === rainSummary.windowEnd
                ? `Rain is possible around ${formatHour(rainSummary.windowStart)} · peak chance`
                : `Rain is possible ${formatHour(rainSummary.windowStart)}–${formatHour(rainSummary.windowEnd)} · highest chance ${rainSummary.peakProbability}%`}
          color={palette.secondary}
          iconBackground={palette.card}
          foreground={palette.foreground}
          muted={palette.muted}
        />

        <View style={[styles.outlookCard, { backgroundColor: translucentSurface(palette.card, 0.76), borderColor: translucentSurface(palette.accent, 0.32) }]}>
          <LinearGradient pointerEvents="none" colors={[translucentSurface(palette.accent, 0.20), 'rgba(255,255,255,0.045)', translucentSurface(palette.secondary, 0.20)]} locations={[0, 0.52, 1]} style={StyleSheet.absoluteFill} />
          <View style={styles.outlookHeader}>
            <View style={styles.outlookHeadingGroup}>
              <Text style={[styles.outlookEyebrow, { color: palette.accent }]}>COMING UP</Text>
              <Text style={[styles.outlookTitle, { color: palette.foreground }]}>The next few hours</Text>
            </View>
            <View style={[styles.outlookLiveDot, { backgroundColor: palette.accent }]} />
          </View>
          <View style={styles.outlookTimeline}>
            {nextThreeHours.map((hour, index) => (
              <View key={hour.time} style={[styles.outlookHour, index > 0 && { borderLeftColor: palette.secondary, borderLeftWidth: 1 }]}>
                <Text style={[styles.outlookTime, { color: palette.muted }]}>{index === 0 ? 'NOW' : formatHour(hour.time)}</Text>
                <Text style={[styles.outlookSymbol, { color: palette.accent }]}>{weatherSymbol(hour.weatherCode, hour.isDay)}</Text>
                <Text style={[styles.outlookTemperature, { color: palette.foreground }]}>{formatTemp(hour.temperature)}</Text>
                <View style={styles.outlookRainRow}>
                  <Text style={[styles.outlookRainValue, { color: palette.accent }]}>{Math.round(hour.precipitationProbability)}%</Text>
                  <View style={[styles.outlookRainTrack, { backgroundColor: palette.secondary }]}>
                    <View style={[styles.outlookRainFill, { width: `${Math.max(0, Math.min(100, hour.precipitationProbability))}%`, backgroundColor: palette.accent }]} />
                  </View>
                </View>
              </View>
            ))}
            {nextThreeHours.length === 0 ? (
              <Text style={[styles.outlookEmpty, { color: palette.muted }]}>Hourly outlook is not available yet.</Text>
            ) : null}
          </View>
          <Text style={[styles.outlookFootnote, { color: palette.muted }]}>Temperature and precipitation chance · hourly forecast</Text>
        </View>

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
            <View style={[styles.hourCard, { backgroundColor: palette.secondary, borderColor: palette.accent + '35' }]}>
              <View style={styles.hourCardTop}>
                <Text style={[styles.hourLabel, { color: palette.muted }]}>
                  {index === 0 ? 'NOW' : formatHour(hour.time)}
                </Text>
                {index === 0 ? <View style={[styles.hourNowDot, { backgroundColor: palette.accent }]} /> : null}
              </View>
              <View style={[styles.hourSymbolWrap, { backgroundColor: palette.card }]}>
                <Text style={[styles.hourSymbol, { color: palette.accent }]}>{weatherSymbol(hour.weatherCode, hour.isDay)}</Text>
              </View>
              <Text style={[styles.hourTemperature, { color: palette.foreground }]}>
                {formatTemp(hour.temperature)}
              </Text>
              <View style={styles.hourMeta}>
                <View style={styles.hourRainHeading}>
                  <Text style={[styles.hourMetaLabel, { color: palette.muted }]}>RAIN</Text>
                  <Text style={[styles.hourRain, { color: palette.accent }]}>{Math.round(hour.precipitationProbability)}%</Text>
                </View>
                <View style={[styles.hourRainTrack, { backgroundColor: palette.card }]}>
                  <View style={[styles.hourRainFill, { width: `${Math.max(0, Math.min(100, hour.precipitationProbability))}%`, backgroundColor: palette.accent }]} />
                </View>
                <Text style={[styles.hourUv, { color: palette.muted }]}>UV {hour.uvIndex == null ? '—' : hour.uvIndex.toFixed(1)}</Text>
              </View>
            </View>
          )}
        />

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>7-day forecast</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>DAILY</Text>
        </View>
        <View style={[styles.dailyCard, { backgroundColor: translucentSurface(palette.card, 0.78), borderColor: translucentSurface(palette.accent, 0.28) }]}>
          <LinearGradient pointerEvents="none" colors={[translucentSurface(palette.accent, 0.16), 'rgba(255,255,255,0.035)', translucentSurface(palette.secondary, 0.18)]} locations={[0, 0.5, 1]} style={StyleSheet.absoluteFill} />
          {days.map((day, index) => {
            const rangeStart = ((day.minTemperature - forecastMin) / forecastSpan) * 100;
            const rangeWidth = Math.max(5, ((day.maxTemperature - day.minTemperature) / forecastSpan) * 100);
            const rainProbability = Math.max(0, Math.min(100, day.precipitationProbabilityMax ?? 0));
            return (
              <View key={day.date} style={[styles.dailyItem, index > 0 && { borderTopColor: palette.secondary, borderTopWidth: StyleSheet.hairlineWidth }]}>
                <View style={styles.dailyMain}>
                  <View style={styles.dailyIdentity}>
                    <Text style={[styles.dailyDay, { color: palette.foreground }]}>{formatDay(day.date, index)}</Text>
                    <View style={[styles.dailySymbolWrap, { backgroundColor: palette.secondary }]}>
                      <Text style={[styles.dailySymbol, { color: palette.accent }]}>{weatherSymbol(day.weatherCode, true)}</Text>
                    </View>
                    <Text style={[styles.dailyCondition, { color: palette.muted }]} numberOfLines={1}>
                      {describeWeather(day.weatherCode)}
                    </Text>
                  </View>
                  <View style={styles.dailyTemperatureGroup}>
                    <Text style={[styles.dailyTemperature, { color: palette.foreground }]}>{formatTemp(day.maxTemperature)}</Text>
                    <Text style={[styles.dailyLowTemperature, { color: palette.muted }]}>{formatTemp(day.minTemperature)}</Text>
                  </View>
                </View>
                <View style={styles.dailyRangeRow}>
                  <Text style={[styles.dailyRangeCaption, { color: palette.muted }]}>LOW</Text>
                  <View style={[styles.dailyRangeTrack, { backgroundColor: palette.secondary }]}>
                    <View style={[styles.dailyRangeFill, { left: `${rangeStart}%`, width: `${rangeWidth}%`, backgroundColor: palette.accent }]} />
                  </View>
                  <Text style={[styles.dailyRangeCaption, { color: palette.muted }]}>HIGH</Text>
                </View>
                <View style={styles.dailyMeta}>
                  <View style={styles.dailyRainMeta}>
                    <Text style={[styles.dailyMetaText, { color: palette.muted }]}>RAIN</Text>
                    <Text style={[styles.dailyMetaText, { color: palette.accent }]}>{day.precipitationProbabilityMax == null ? '—' : `${Math.round(rainProbability)}%`}</Text>
                    <View style={[styles.dailyRainTrack, { backgroundColor: palette.secondary }]}>
                      <View style={[styles.dailyRainFill, { width: `${rainProbability}%`, backgroundColor: palette.accent }]} />
                    </View>
                  </View>
                  <Text style={[styles.dailyMetaText, { color: palette.muted }]}>UV {day.uvIndexMax == null ? '—' : day.uvIndexMax.toFixed(1)}</Text>
                </View>
              </View>
            );
          })}
        </View>

        <View style={styles.sectionHeading}>
          <Text style={[styles.sectionTitle, { color: palette.foreground }]}>Air quality</Text>
          <Text style={[styles.sectionHint, { color: palette.muted }]}>EUROPEAN AQI</Text>
        </View>
        <View style={[styles.airQualityCard, { backgroundColor: translucentSurface(palette.card, 0.78), borderColor: translucentSurface(palette.accent, 0.28) }]}>
          <LinearGradient pointerEvents="none" colors={[translucentSurface(palette.accent, 0.18), 'rgba(255,255,255,0.04)', translucentSurface(palette.secondary, 0.2)]} locations={[0, 0.5, 1]} style={StyleSheet.absoluteFill} />
          <View style={styles.airQualityTop}>
            <View style={styles.airQualityMain}>
              <Text style={[styles.airQualityLabel, { color: palette.muted }]}>OVERALL AIR QUALITY</Text>
              <Text style={[styles.airQualityValue, { color: palette.foreground }]}>
                {aqi == null ? 'Unavailable' : Math.round(aqi)}
              </Text>
              <Text style={[styles.airQualityCategory, { color: aqiInfo.color }]}>
                {aqiInfo.label}
              </Text>
            </View>
            <View style={[styles.aqiIndicator, { backgroundColor: aqiInfo.color }]} />
          </View>
          <Text style={[styles.airQualityAdvice, { color: palette.foreground }]}>
            {aqiInfo.advice}
          </Text>
          <View style={[styles.airQualityDivider, { backgroundColor: palette.muted }]} />
          <View style={styles.pmRow}>
            <View style={styles.pmCopy}>
              <Text style={[styles.pmLabel, { color: palette.muted }]}>FINE PARTICLES · PM2.5</Text>
              <Text style={[styles.pmValue, { color: palette.foreground }]}>
                {pm25 == null ? 'Unavailable' : `${pm25.toFixed(1)} µg/m³`}
              </Text>
            </View>
            <Text style={[styles.pmNote, { color: palette.muted }]}>
              {pm25 == null ? 'No PM2.5 reading received' : 'Tiny airborne particles'}
            </Text>
          </View>
          <Text style={[styles.airQualityFootnote, { color: palette.muted }]}>
            {aqi == null && pm25 == null
              ? 'Air-quality data is not available for this location right now.'
              : `Short-term estimate · ${airQualityTime ? `updated ${airQualityTime}` : 'update time unavailable'}`}
          </Text>
          <Text style={[styles.airQualityFootnote, { color: palette.muted }]}>
            European AQI reflects the worst of several pollutants; PM2.5 is one pollutant, not the overall index.
          </Text>
        </View>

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
          <View style={[styles.metricCard, { backgroundColor: palette.tertiary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>VISIBILITY</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>{current ? formatVisibility(current.visibility, units.wind) : '—'}</Text>
          </View>
          <View style={[styles.metricCard, { backgroundColor: palette.secondary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>DEW POINT</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>{current?.dewPoint == null ? '—' : formatTemp(current.dewPoint)}</Text>
          </View>
          <View style={[styles.metricCard, { backgroundColor: palette.secondary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>CLOUD COVER</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>{current?.cloudCover == null ? '—' : Math.round(current.cloudCover) + '%'}</Text>
          </View>
          <View style={[styles.metricCard, { backgroundColor: palette.tertiary }]}>
            <Text style={[styles.metricLabel, { color: palette.muted }]}>WIND GUSTS</Text>
            <Text style={[styles.metricValue, { color: palette.foreground }]}>{current?.windGusts == null ? '—' : formatWind(current.windGusts, units.wind)}</Text>
          </View>
        </View>

        <Text style={[styles.disclaimer, { color: palette.muted }]}>
          Live forecast · Open-Meteo · {location.label}
        </Text>
      </Animated.ScrollView>
      {current ? (
        <Animated.View
          pointerEvents="box-none"
          style={[
            styles.morphBar,
            {
              width: screenWidth - 40,
              transform: [{ translateY: barOffsetY }, { scaleX: barScaleX }, { scaleY: barScaleY }],
            },
          ]}
        >
          <Pressable
            accessibilityRole="button"
            accessibilityLabel="Return to top"
            accessibilityHint="Scrolls the weather overview back to the beginning"
            disabled={!isBarCompact}
            pointerEvents={isBarCompact ? 'auto' : 'none'}
            onPress={() => {
              selectionHaptic();
              scrollViewRef.current?.scrollTo({ y: 0, animated: true });
            }}
            style={styles.morphBarPressable}
          >
            <Animated.View
              style={[styles.morphBarSurface, { backgroundColor: translucentSurface(palette.secondary, 0.72), opacity: barSurfaceOpacity }]}
            />
            <Animated.View style={{ flex: 1, opacity: expandedContentOpacity }}>
            <View style={styles.morphBarTemperatureWrap}>
              <Animated.Text numberOfLines={1} adjustsFontSizeToFit style={[styles.morphBarTemperature, { color: translucentSurface(palette.foreground, 0.62), opacity: thinTemperatureOpacity }]}>
                {formatTemp(current.temperature)}
              </Animated.Text>
              <Animated.Text numberOfLines={1} adjustsFontSizeToFit style={[styles.morphBarTemperature, styles.morphBarTemperatureBold, { color: palette.foreground, opacity: boldTemperatureOpacity }]}>
                {formatTemp(current.temperature)}
              </Animated.Text>
            </View>
            <View style={styles.morphBarCondition}>
              <Text numberOfLines={1} style={[styles.morphBarConditionText, { color: palette.foreground }]}>{condition}</Text>
              <View style={[styles.morphBarIcon, { backgroundColor: palette.card }]}>
                <Text style={[styles.morphBarIconText, { color: palette.accent }]}>{weatherSymbol(weatherCode, isDay)}</Text>
              </View>
            </View>
            </Animated.View>
          </Pressable>
        </Animated.View>
      ) : null}
      {current ? (
        <Animated.View
          pointerEvents={isBarCompact ? 'auto' : 'none'}
          style={[
            styles.compactWeatherBar,
            {
              width: Math.min(270, screenWidth - 72),
              top: (StatusBar.currentHeight ?? 24) + 8,
              // The transformed morph surface is the single source of the pill background.
              // Keeping this overlay transparent avoids two rounded surfaces meeting at a hairline.
              backgroundColor: 'transparent',
              borderWidth: 0,
              opacity: compactBarOpacity,
              transform: [{ translateY: compactBarTranslateY }, { scale: compactBarScale }],
            },
          ]}
        >
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={`Return to top. Current temperature ${formatTemp(current.temperature)}, ${condition}`}
            accessibilityHint="Scrolls the weather overview back to the beginning"
            onPress={() => { selectionHaptic(); scrollViewRef.current?.scrollTo({ y: 0, animated: true }); }}
            style={({ pressed }) => [
              styles.compactWeatherBarContent,
              { opacity: pressed ? 0.78 : 1, transform: [{ scale: pressed ? 0.985 : 1 }] },
            ]}
          >
            <View style={[styles.compactAccentRail, { backgroundColor: palette.accent }]} />
            <Text numberOfLines={1} style={[styles.compactTemperature, { color: palette.foreground }]}>{formatTemp(current.temperature)}</Text>
            <View style={styles.compactConditionGroup}>
              <Text numberOfLines={1} style={[styles.compactCondition, { color: palette.foreground }]}>{condition}</Text>
              <View style={[styles.compactIcon, { backgroundColor: palette.card }]}>
                <Text style={[styles.compactIconText, { color: palette.accent }]}>{weatherSymbol(weatherCode, isDay)}</Text>
              </View>
            </View>
          </Pressable>
        </Animated.View>
      ) : null}
    </LinearGradient>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1 },
  morphBar: { position: 'absolute', top: (StatusBar.currentHeight ?? 24) + 88, left: 20, height: 230, alignSelf: 'center', justifyContent: 'space-between', paddingHorizontal: 10, paddingVertical: 8, overflow: 'hidden', borderWidth: 0, borderColor: 'transparent', backgroundColor: 'transparent', elevation: 0 },
  compactWeatherBar: { position: 'absolute', alignSelf: 'center', height: 56, borderRadius: 28, overflow: 'hidden', borderWidth: 0, borderColor: 'transparent', backgroundColor: 'transparent', elevation: 0, shadowColor: 'transparent', shadowOpacity: 0, shadowRadius: 0, shadowOffset: { width: 0, height: 0 } },
  compactWeatherBarContent: { flex: 1, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', paddingHorizontal: 13, gap: 10 },
  compactAccentRail: { width: 3, height: 25, borderRadius: 2 },
  compactTemperature: { fontSize: 23, lineHeight: 28, fontWeight: '700', letterSpacing: -0.8, fontVariant: ['tabular-nums'] },
  compactConditionGroup: { flex: 1, flexDirection: 'row', alignItems: 'center', justifyContent: 'flex-end', gap: 8 },
  compactCondition: { flexShrink: 1, fontSize: 12, fontWeight: '600', textAlign: 'right' },
  compactIcon: { width: 34, height: 34, borderRadius: 17, alignItems: 'center', justifyContent: 'center' },
  compactIconText: { fontSize: 19, fontWeight: '700' },
  morphBarPressable: { flex: 1, justifyContent: 'space-between', paddingHorizontal: 10, paddingVertical: 8, overflow: 'hidden', borderWidth: 0, borderColor: 'transparent', backgroundColor: 'transparent', elevation: 0 },
  morphBarSurface: { ...StyleSheet.absoluteFill, borderRadius: 28, borderWidth: 0, borderColor: 'transparent', elevation: 0, shadowColor: 'transparent', shadowOpacity: 0, shadowRadius: 0, shadowOffset: { width: 0, height: 0 } },
  morphBarTemperatureWrap: { flex: 1, justifyContent: 'center', paddingLeft: 8 },
  morphBarTemperature: { fontSize: 126, lineHeight: 136, fontWeight: '200', letterSpacing: -7 },
  morphBarTemperatureBold: { position: 'absolute', left: 8, right: 0, fontWeight: '800' },
  morphBarCondition: { height: 54, flexDirection: 'row', alignItems: 'center', justifyContent: 'flex-end', gap: 8, paddingHorizontal: 4 },
  morphBarConditionText: { maxWidth: '78%', fontSize: 44, lineHeight: 50, fontWeight: '500' },
  morphBarIcon: { width: 42, height: 42, borderRadius: 21, alignItems: 'center', justifyContent: 'center' },
  morphBarIconText: { fontSize: 26, fontWeight: '700' },
  daylightCard: { borderRadius: 29, borderWidth: StyleSheet.hairlineWidth, padding: 19, gap: 17, overflow: 'hidden' },
  daylightCardHeader: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  daylightCardHeading: { gap: 4 },
  daylightEyebrow: { fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 1.8 },
  daylightTitle: { fontSize: 19, fontWeight: fontWeight.heavy, letterSpacing: -0.5 },
  daylightGlyph: { width: 42, height: 42, borderRadius: 15, alignItems: 'center', justifyContent: 'center' },
  daylightGlyphText: { fontSize: 27, fontWeight: '300' },
  daylightTimeline: { flexDirection: 'row', alignItems: 'center', gap: 9 },
  daylightPoint: { gap: 5, minWidth: 68 },
  daylightPointEnd: { alignItems: 'flex-end' },
  daylightPointDot: { width: 7, height: 7, borderRadius: 4 },
  daylightPointLabel: { fontSize: 8, fontWeight: fontWeight.heavy, letterSpacing: 1 },
  daylightPointValue: { fontSize: 14, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  daylightTrack: { flex: 1, height: 5, borderRadius: 3, overflow: 'hidden' },
  daylightTrackFill: { width: '100%', height: 5, borderRadius: 3, opacity: 0.75 },
  daylightDuration: { minHeight: 42, borderRadius: 14, paddingHorizontal: 13, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  daylightDurationLabel: { fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 1 },
  daylightDurationValue: { fontSize: 14, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  content: { paddingHorizontal: layout.screenGutter, paddingTop: 20, paddingBottom: 84, gap: 23 },
  loading: { flexDirection: 'row', alignItems: 'center', gap: 10, paddingVertical: 8 },
  loadingText: { fontSize: 13, fontWeight: fontWeight.semibold },
  error: { color: '#FF8A80', fontSize: 13, fontWeight: fontWeight.semibold, paddingVertical: 8, flex: 1 },
  errorRow: { flexDirection: 'row', alignItems: 'center', gap: 12 },
  statusNotice: { borderRadius: 14, paddingHorizontal: 13, paddingVertical: 10 },
  statusNoticeText: { fontSize: 11, lineHeight: 16, fontWeight: fontWeight.semibold },
  retryButton: { paddingHorizontal: 14, paddingVertical: 9, borderRadius: radii.md, backgroundColor: 'rgba(120, 55, 48, 0.42)' },
  retryText: { color: '#FFB4A9', fontSize: typeScale.caption, fontWeight: fontWeight.heavy },
  header: { paddingTop: 18, paddingBottom: 4, gap: 11 },
  headerTop: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  topActions: { flexDirection: 'row', gap: 8 },
  iconControl: { width: layout.minimumTouchTarget, height: layout.minimumTouchTarget, borderRadius: layout.minimumTouchTarget / 2, alignItems: 'center', justifyContent: 'center' },
  iconControlText: { fontSize: 19, fontWeight: fontWeight.bold },
  eyebrow: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 2.4 },
  location: { fontSize: 38, lineHeight: 44, fontWeight: fontWeight.heavy, letterSpacing: -1.9 },
  condition: { fontSize: 16, fontWeight: fontWeight.semibold, letterSpacing: 0.1 },
  hero: { position: 'relative', borderRadius: 38, paddingHorizontal: 23, paddingVertical: 30, minHeight: 438, overflow: 'hidden' },
  heroOrbit: { position: 'absolute', width: 286, height: 286, borderRadius: 143, borderWidth: 1, top: -28, right: -100, opacity: 0.8 },
  heroOrbitInner: { position: 'absolute', width: 218, height: 218, borderRadius: 109, borderWidth: 1, top: 6, right: -66, opacity: 0.75 },
  heroAura: { position: 'absolute', width: 250, height: 250, borderRadius: 125, top: 8, right: -82 },
  heroAuraCore: { position: 'absolute', width: 150, height: 150, borderRadius: 75, top: 45, right: -48, opacity: 0.18 },
  heroTop: { minHeight: 112, flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  heroHeading: { flex: 1, gap: 8, alignItems: 'flex-start' },
  liveConditionPill: { minHeight: 26, paddingHorizontal: 10, borderRadius: 13, flexDirection: 'row', alignItems: 'center', gap: 7 },
  liveConditionDot: { width: 6, height: 6, borderRadius: 3 },
  liveConditionText: { fontSize: 8, fontWeight: fontWeight.heavy, letterSpacing: 1.15 },
  heroLabel: { fontSize: 10, fontWeight: '900', letterSpacing: 2.4 },
  heroCondition: { fontSize: 21, fontWeight: fontWeight.heavy, letterSpacing: -0.6 },
  heroSymbol: { fontSize: 108, lineHeight: 120, marginRight: 0, color: '#FFFFFF', textShadowColor: 'rgba(0,0,0,0.12)', textShadowRadius: 18, textShadowOffset: { width: 0, height: 5 } },
  temperature: { fontSize: 140, lineHeight: 150, fontWeight: '200', letterSpacing: -8, marginTop: 8 },
  feelsLike: { fontSize: 15, fontWeight: fontWeight.semibold, marginTop: 1 },
  todayRange: { marginTop: 18, gap: 8 },
  todayRangeLabels: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  todayRangeLabel: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 0.35 },
  todayRangeCaption: { fontSize: 8, fontWeight: fontWeight.heavy, letterSpacing: 1.25 },
  todayRangeTrack: { height: 5, borderRadius: 3, overflow: 'visible', position: 'relative' },
  todayRangeFill: { height: 5, width: '100%', borderRadius: 3, opacity: 0.72 },
  todayRangeMarker: { position: 'absolute', width: 11, height: 11, borderRadius: 6, top: -3, marginLeft: -5.5, borderWidth: 2 },
  heroDivider: { height: StyleSheet.hairlineWidth, opacity: 0.45, marginTop: 24, marginBottom: 22 },
  heroStats: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  heroStat: { flex: 1, gap: 4 },
  heroStatLabel: { fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 1.35 },
  heroStatValue: { fontSize: 15, fontWeight: fontWeight.heavy, letterSpacing: -0.35 },
  heroStatDivider: { width: 1, height: 28, opacity: 0.35, marginHorizontal: 10 },
  noticeSection: { gap: 9, marginTop: 4 },
  noticeHeading: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', marginBottom: 1 },
  noticeSectionTitle: { fontSize: typeScale.title, fontWeight: fontWeight.heavy, letterSpacing: -0.4 },
  noticeMeta: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 1.1 },
  noticeCard: { borderRadius: radii.md, borderLeftWidth: 4, paddingHorizontal: 14, paddingVertical: 13, gap: 6 },
  noticeTitle: { fontSize: typeScale.body, fontWeight: fontWeight.heavy },
  noticeTitleRow: { flexDirection: 'row', alignItems: 'center', gap: 8 },
  noticeDot: { width: 8, height: 8, borderRadius: 4 },
  noticeDetail: { fontSize: typeScale.caption, lineHeight: 18, fontWeight: fontWeight.medium },
  noticeDisclaimer: { fontSize: 10, lineHeight: 14, paddingHorizontal: 2 },
  sectionHeading: {
    marginTop: 13, marginBottom: 1, flexDirection: 'row',
    justifyContent: 'space-between', alignItems: 'center',
  },
  sectionTitle: { fontSize: 25, fontWeight: fontWeight.heavy, letterSpacing: -0.9 },
  sectionHint: { fontSize: 11, fontWeight: fontWeight.heavy, letterSpacing: 1.3 },
  outlookCard: { borderRadius: 30, padding: 19, gap: 17, borderWidth: StyleSheet.hairlineWidth, overflow: 'hidden' },
  outlookHeader: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  outlookHeadingGroup: { gap: 4 },
  outlookEyebrow: { fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 1.8 },
  outlookTitle: { fontSize: 19, lineHeight: 24, fontWeight: fontWeight.heavy, letterSpacing: -0.5 },
  outlookLiveDot: { width: 9, height: 9, borderRadius: 5, opacity: 0.9 },
  outlookTimeline: { flexDirection: 'row', minHeight: 112 },
  outlookHour: { flex: 1, alignItems: 'center', justifyContent: 'space-between', paddingHorizontal: 7, gap: 7 },
  outlookTime: { fontSize: 9, fontWeight: fontWeight.heavy, letterSpacing: 0.7 },
  outlookSymbol: { fontSize: 24, lineHeight: 29 },
  outlookTemperature: { fontSize: 20, fontWeight: fontWeight.heavy, letterSpacing: -0.7, fontVariant: ['tabular-nums'] },
  outlookRainRow: { width: '100%', alignItems: 'center', gap: 5 },
  outlookRainValue: { fontSize: 10, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  outlookRainTrack: { width: '100%', height: 4, borderRadius: 2, overflow: 'hidden' },
  outlookRainFill: { height: 4, borderRadius: 2 },
  outlookEmpty: { fontSize: 12, paddingVertical: 20 },
  outlookFootnote: { fontSize: 10, lineHeight: 14 },
  hourlyList: { gap: 11, paddingRight: 5 },
  hourCard: { width: 112, minHeight: 184, borderRadius: 27, padding: 14, alignItems: 'center', justifyContent: 'space-between', borderWidth: StyleSheet.hairlineWidth },
  hourCardTop: { width: '100%', minHeight: 15, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  hourNowDot: { width: 7, height: 7, borderRadius: 4 },
  hourLabel: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 0.8 },
  hourSymbolWrap: { width: 48, height: 48, borderRadius: 18, alignItems: 'center', justifyContent: 'center' },
  hourSymbol: { fontSize: 26, lineHeight: 31 },
  hourTemperature: { fontSize: 21, fontWeight: fontWeight.heavy, letterSpacing: -0.6, fontVariant: ['tabular-nums'] },
  hourMeta: { width: '100%', gap: 6 },
  hourRainHeading: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  hourMetaLabel: { fontSize: 8, fontWeight: fontWeight.heavy, letterSpacing: 1 },
  hourRainTrack: { width: '100%', height: 4, borderRadius: 3, overflow: 'hidden' },
  hourRainFill: { height: 4, borderRadius: 3 },
  hourRain: { fontSize: 10, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  hourUv: { fontSize: 9, fontWeight: fontWeight.semibold, marginTop: 1 },
  dailyCard: { borderRadius: 30, paddingHorizontal: 20, paddingVertical: 13, borderWidth: StyleSheet.hairlineWidth, borderColor: 'rgba(255,255,255,0.12)', overflow: 'hidden' },
  dailyItem: { paddingVertical: 16, gap: 11 },
  dailyMain: { minHeight: 42, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 10 },
  dailyIdentity: { flex: 1, flexDirection: 'row', alignItems: 'center', gap: 9, minWidth: 0 },
  dailyDay: { width: 43, fontSize: typeScale.caption, fontWeight: fontWeight.heavy },
  dailySymbolWrap: { width: 38, height: 38, borderRadius: 14, alignItems: 'center', justifyContent: 'center' },
  dailySymbol: { width: 26, fontSize: 21, lineHeight: 26, textAlign: 'center' },
  dailyCondition: { flex: 1, fontSize: 11, fontWeight: fontWeight.medium },
  dailyTemperatureGroup: { flexDirection: 'row', alignItems: 'baseline', gap: 9 },
  dailyTemperature: { fontSize: 15, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  dailyLowTemperature: { fontSize: 13, fontWeight: fontWeight.semibold, fontVariant: ['tabular-nums'] },
  dailyRangeRow: { flexDirection: 'row', alignItems: 'center', gap: 8, paddingLeft: 52 },
  dailyRangeCaption: { fontSize: 8, fontWeight: fontWeight.heavy, letterSpacing: 0.7 },
  dailyRangeTrack: { flex: 1, height: 6, borderRadius: 4, overflow: 'hidden', position: 'relative' },
  dailyRangeFill: { position: 'absolute', top: 0, bottom: 0, borderRadius: 4 },
  dailyMeta: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', paddingLeft: 52, paddingRight: 2 },
  dailyRainMeta: { flex: 1, flexDirection: 'row', alignItems: 'center', gap: 6, marginRight: 16 },
  dailyMetaText: { fontSize: 9, fontWeight: fontWeight.semibold, letterSpacing: 0.4 },
  dailyRainTrack: { flex: 1, maxWidth: 92, height: 4, borderRadius: 2, overflow: 'hidden' },
  dailyRainFill: { height: 4, borderRadius: 2 },
  airQualityCard: { borderRadius: 30, padding: 24, gap: 16, borderWidth: StyleSheet.hairlineWidth, borderColor: 'rgba(255,255,255,0.12)', overflow: 'hidden' },
  airQualityTop: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  airQualityMain: { gap: 3 },
  airQualityLabel: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 1.1 },
  airQualityValue: { fontSize: 34, lineHeight: 39, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  airQualityCategory: { fontSize: typeScale.body, fontWeight: fontWeight.heavy },
  aqiIndicator: { width: 14, height: 54, borderRadius: 7 },
  airQualityAdvice: { fontSize: typeScale.caption, lineHeight: 18, fontWeight: fontWeight.semibold },
  airQualityDivider: { height: StyleSheet.hairlineWidth, opacity: 0.35 },
  pmRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 8 },
  pmCopy: { gap: 4 },
  pmLabel: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 0.8 },
  pmValue: { fontSize: typeScale.title, fontWeight: fontWeight.heavy, fontVariant: ['tabular-nums'] },
  pmNote: { flex: 1, textAlign: 'right', fontSize: 10, fontWeight: fontWeight.medium },
  airQualityFootnote: { fontSize: 10, lineHeight: 14 },
  metricsGrid: { flexDirection: 'row', flexWrap: 'wrap', gap: 10 },
  metricCard: { flexGrow: 1, flexBasis: '44%', minWidth: 140, minHeight: 120, borderRadius: 26, padding: 20, justifyContent: 'center', gap: 10, borderWidth: StyleSheet.hairlineWidth, borderColor: 'rgba(255,255,255,0.10)' },
  metricLabel: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 1 },
  metricValue: { fontSize: 17, fontWeight: fontWeight.heavy },
  disclaimer: { fontSize: 11, textAlign: 'center', marginTop: 10 },
});
