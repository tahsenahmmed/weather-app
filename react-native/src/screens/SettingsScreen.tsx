import React, { useEffect, useState } from 'react';
import {
  ActivityIndicator, Pressable, ScrollView, StyleSheet, Text, TextInput, View,
} from 'react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import type { WeatherLocation } from '../location/currentLocation';
import { selectionHaptic } from '../feedback/haptics';
import type { WeatherUnits } from '../data/weatherUnits';
import { spacing, radii, typeScale, fontWeight, layout } from '../theme/designTokens';

const LOCATIONS_KEY = 'atmos.saved-locations.v1';

type Props = {
  dark: boolean;
  units: WeatherUnits;
  accent: string;
  foreground: string;
  muted: string;
  card: string;
  secondary: string;
  background: string;
  currentLocation: WeatherLocation;
  onBack: () => void;
  onUseCurrentLocation: () => void;
  onThemeChange: () => void;
  onUnitChange: (key: keyof WeatherUnits) => void;
  onSelectLocation: (location: WeatherLocation) => void;
};

export function SettingsScreen(props: Props) {
  const [saved, setSaved] = useState<WeatherLocation[]>([]);
  const [query, setQuery] = useState('');
  const [results, setResults] = useState<WeatherLocation[]>([]);
  const [searching, setSearching] = useState(false);
  const [message, setMessage] = useState('');

  useEffect(() => {
    let active = true;
    AsyncStorage.getItem(LOCATIONS_KEY).then(raw => {
      if (!active || !raw) return;
      try {
        const parsed = JSON.parse(raw) as WeatherLocation[];
        if (Array.isArray(parsed)) setSaved(parsed.filter(item =>
          typeof item?.label === 'string' &&
          Number.isFinite(item.latitude) && Number.isFinite(item.longitude)));
      } catch {
        setSaved([]);
      }
    }).catch(() => undefined);
    return () => { active = false; };
  }, []);

  const persist = async (next: WeatherLocation[]) => {
    setSaved(next);
    try {
      await AsyncStorage.setItem(LOCATIONS_KEY, JSON.stringify(next));
    } catch {
      setMessage('Could not save locations on this device.');
    }
  };

  const searchPlaces = async () => {
    const term = query.trim();
    if (!term) return;
    setSearching(true);
    setMessage('');
    setResults([]);
    try {
      const url = 'https://geocoding-api.open-meteo.com/v1/search?name=' +
        encodeURIComponent(term) + '&count=6&language=en&format=json';
      const response = await fetch(url);
      if (!response.ok) throw new Error('Search unavailable');
      const data = await response.json() as {
        results?: Array<{ name: string; admin1?: string; country?: string; latitude: number; longitude: number }>;
      };
      const places = (data.results ?? []).map(place => ({
        latitude: place.latitude,
        longitude: place.longitude,
        label: [place.name, place.admin1, place.country].filter(Boolean).join(', '),
      }));
      setResults(places);
      if (!places.length) setMessage('No matching places found.');
    } catch {
      setMessage('Location search failed. Check your connection and try again.');
    } finally {
      setSearching(false);
    }
  };

  const addLocation = async (place: WeatherLocation) => {
    const next = [place, ...saved.filter(item =>
      Math.abs(item.latitude - place.latitude) > 0.01 ||
      Math.abs(item.longitude - place.longitude) > 0.01)].slice(0, 12);
    await persist(next);
    setMessage('Saved ' + place.label);
    setResults([]);
    setQuery('');
  };

  const removeLocation = (place: WeatherLocation) => {
    void persist(saved.filter(item =>
      item.latitude !== place.latitude || item.longitude !== place.longitude));
  };

  const select = (place: WeatherLocation) => {
    selectionHaptic();
    props.onSelectLocation(place);
  };

  return (
    <View style={[styles.screen, { backgroundColor: props.background }]}>
      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <View style={styles.heading}>
          <Pressable accessibilityRole="button" accessibilityLabel="Go back" onPress={props.onBack} style={[styles.back, { backgroundColor: props.secondary }]}>
            <Text style={[styles.backText, { color: props.foreground }]}>‹  Back</Text>
          </Pressable>
          <Text style={[styles.eyebrow, { color: props.accent }]}>ATMOS WEATHER</Text>
          <Text style={[styles.title, { color: props.foreground }]}>Settings</Text>
          <Text style={[styles.subtitle, { color: props.muted }]}>Make your forecast feel right at home.</Text>
          <View style={[styles.profileCard, { backgroundColor: props.card, borderColor: props.secondary }]}>
            <View style={[styles.profileOrb, { backgroundColor: props.secondary }]}>
              <Text style={[styles.profileOrbText, { color: props.accent }]}>☼</Text>
            </View>
            <View style={styles.profileCopy}>
              <Text style={[styles.profileTitle, { color: props.foreground }]}>Your Atmos</Text>
              <Text style={[styles.profileHint, { color: props.muted }]}>{props.currentLocation.label} · {props.dark ? 'Dark appearance' : 'Light appearance'}</Text>
            </View>
            <View style={[styles.profileStatus, { backgroundColor: props.secondary }]}>
              <View style={[styles.profileDot, { backgroundColor: props.accent }]} />
              <Text style={[styles.profileStatusText, { color: props.accent }]}>READY</Text>
            </View>
          </View>
        </View>

        <Text style={[styles.section, { color: props.muted }]}>PREFERENCES</Text>
        <View style={[styles.group, { backgroundColor: props.card }]}>
          <Pressable accessibilityRole="button" accessibilityLabel={`Appearance, currently ${props.dark ? 'dark' : 'light'}`} onPress={() => { selectionHaptic(); props.onThemeChange(); }} style={styles.row}>
            <View style={styles.rowCopy}>
              <Text style={[styles.rowTitle, { color: props.foreground }]}>Appearance</Text>
              <Text style={[styles.rowHint, { color: props.muted }]}>Switch between dark and light appearance</Text>
            </View>
            <View style={[styles.valuePill, { backgroundColor: props.secondary }]}><Text style={[styles.value, { color: props.accent }]}>{props.dark ? 'Dark' : 'Light'}</Text></View>
          </Pressable>
          <View style={[styles.separator, { backgroundColor: props.secondary }]} />
          {([
            { key: 'temperature', title: 'Temperature', hint: 'Celsius or Fahrenheit', values: ['celsius', 'fahrenheit'], labels: ['°C', '°F'] },
            { key: 'wind', title: 'Wind speed', hint: 'Kilometers, miles or meters per second', values: ['kmh', 'mph', 'ms'], labels: ['km/h', 'mph', 'm/s'] },
            { key: 'pressure', title: 'Pressure', hint: 'Hectopascals or inches of mercury', values: ['hpa', 'inhg'], labels: ['hPa', 'inHg'] },
            { key: 'precipitation', title: 'Precipitation', hint: 'Millimeters or inches', values: ['mm', 'inch'], labels: ['mm', 'in'] },
          ] as const).map((item, index) => (
            <React.Fragment key={item.key}>
              {index > 0 ? <View style={[styles.separator, { backgroundColor: props.secondary }]} /> : null}
              <Pressable accessibilityRole="button" accessibilityLabel={`${item.title}, currently ${item.labels[item.values.indexOf(props.units[item.key] as never)]}`} onPress={() => { selectionHaptic(); props.onUnitChange(item.key); }} style={styles.row}>
                <View style={styles.rowCopy}>
                  <Text style={[styles.rowTitle, { color: props.foreground }]}>{item.title}</Text>
                  <Text style={[styles.rowHint, { color: props.muted }]}>{item.hint}</Text>
                </View>
                <View style={[styles.valuePill, { backgroundColor: props.secondary }]}>
                  <Text style={[styles.value, { color: props.accent }]}>
                    {item.labels[item.values.indexOf(props.units[item.key] as never)]}
                  </Text>
                </View>
              </Pressable>
            </React.Fragment>
          ))}
        </View>

        <Text style={[styles.section, { color: props.muted }]}>SAVED LOCATIONS</Text>
        <View style={[styles.group, { backgroundColor: props.card, padding: 14 }]}>
          <Text style={[styles.rowTitle, { color: props.foreground }]}>Add a city</Text>
          <View style={styles.searchRow}>
            <TextInput
              value={query}
              onChangeText={setQuery}
              onSubmitEditing={searchPlaces}
              placeholder="Search city or place"
              placeholderTextColor={props.muted}
              returnKeyType="search"
              style={[styles.input, { color: props.foreground, borderColor: props.secondary }]}
            />
            <Pressable accessibilityRole="button" accessibilityLabel="Search for a city" onPress={searchPlaces} disabled={searching} style={[styles.searchButton, { backgroundColor: props.accent, opacity: searching ? 0.7 : 1 }]}>
              {searching ? <ActivityIndicator color="#101318" /> : <Text style={styles.searchText}>Search</Text>}
            </Pressable>
          </View>
          {message ? <Text style={[styles.message, { color: props.muted }]}>{message}</Text> : null}
          {results.map((place, index) => (
            <Pressable key={place.label + index} onPress={() => { void addLocation(place); }} style={styles.placeRow}>
              <Text style={[styles.placeName, { color: props.foreground }]}>{place.label}</Text>
              <Text style={[styles.value, { color: props.accent }]}>＋ Save</Text>
            </Pressable>
          ))}
        </View>

        <Text style={[styles.section, { color: props.muted }]}>LOCATIONS</Text>
        <View style={[styles.group, { backgroundColor: props.card }]}>
          <Pressable onPress={() => { selectionHaptic(); props.onUseCurrentLocation(); }} style={styles.row}>
            <View style={styles.rowCopy}>
              <Text style={[styles.rowTitle, { color: props.foreground }]}>Current location</Text>
              <Text style={[styles.rowHint, { color: props.muted }]}>{props.currentLocation.label}</Text>
            </View>
            <Text style={[styles.value, { color: props.accent }]}>Use</Text>
          </Pressable>
          {saved.map((place, index) => (
            <View key={place.latitude + ':' + place.longitude}>
              <View style={[styles.separator, { backgroundColor: props.secondary }]} />
              <View style={styles.row}>
                <Pressable onPress={() => select(place)} style={styles.rowCopy}>
                  <Text style={[styles.rowTitle, { color: props.foreground }]}>{place.label}</Text>
                  <Text style={[styles.rowHint, { color: props.muted }]}>Saved location</Text>
                </Pressable>
                <Pressable onPress={() => removeLocation(place)} hitSlop={10}>
                  <Text style={styles.remove}>Remove</Text>
                </Pressable>
              </View>
            </View>
          ))}
          {saved.length === 0 ? (
            <Text style={[styles.empty, { color: props.muted }]}>Your saved cities will appear here.</Text>
          ) : null}
        </View>
        <Text style={[styles.footer, { color: props.muted }]}>Settings and saved locations stay on this device.</Text>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1 },
  content: { padding: layout.screenGutter, paddingTop: 28, paddingBottom: 48, gap: 14 },
  heading: { gap: spacing.sm, marginBottom: 14 },
  profileCard: { minHeight: 92, borderRadius: 26, borderWidth: StyleSheet.hairlineWidth, padding: 15, marginTop: 12, flexDirection: 'row', alignItems: 'center', gap: 13 },
  profileOrb: { width: 54, height: 54, borderRadius: 19, alignItems: 'center', justifyContent: 'center' },
  profileOrbText: { fontSize: 34, fontWeight: '300' },
  profileCopy: { flex: 1, gap: 5 },
  profileTitle: { fontSize: 16, fontWeight: fontWeight.heavy, letterSpacing: -0.3 },
  profileHint: { fontSize: 10, fontWeight: fontWeight.medium },
  profileStatus: { flexDirection: 'row', alignItems: 'center', gap: 5, paddingHorizontal: 9, paddingVertical: 7, borderRadius: 12 },
  profileDot: { width: 6, height: 6, borderRadius: 3 },
  profileStatusText: { fontSize: 8, fontWeight: fontWeight.heavy, letterSpacing: 0.8 },
  eyebrow: { fontSize: 10, fontWeight: fontWeight.heavy, letterSpacing: 2, marginTop: 10 },
  back: { alignSelf: 'flex-start', paddingHorizontal: 14, paddingVertical: 9, minHeight: layout.minimumTouchTarget, borderRadius: radii.md },
  backText: { fontSize: 13, fontWeight: fontWeight.bold },
  title: { fontSize: typeScale.headline + 6, fontWeight: fontWeight.heavy, letterSpacing: -1 },
  subtitle: { fontSize: typeScale.body },
  section: { fontSize: 11, fontWeight: fontWeight.heavy, letterSpacing: 1.5, marginTop: 8 },
  group: { borderRadius: radii.xl, overflow: 'hidden', borderWidth: StyleSheet.hairlineWidth, borderColor: 'rgba(128, 145, 165, 0.22)' },
  row: { minHeight: 66, paddingHorizontal: spacing.lg, paddingVertical: 12, flexDirection: 'row', alignItems: 'center', gap: spacing.md },
  rowCopy: { flex: 1, gap: 4 },
  rowTitle: { fontSize: typeScale.body, fontWeight: fontWeight.heavy },
  rowHint: { fontSize: 11 },
  value: { fontSize: typeScale.caption, fontWeight: fontWeight.heavy },
  valuePill: { minWidth: 52, minHeight: 30, paddingHorizontal: 11, borderRadius: 15, alignItems: 'center', justifyContent: 'center' },
  separator: { height: StyleSheet.hairlineWidth, marginLeft: 16 },
  searchRow: { flexDirection: 'row', gap: spacing.sm, marginTop: 12 },
  input: { flex: 1, minHeight: layout.minimumTouchTarget, borderWidth: 1, borderRadius: radii.md, paddingHorizontal: 14, fontSize: 13 },
  searchButton: { borderRadius: radii.md, minWidth: 82, minHeight: layout.minimumTouchTarget, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 14 },
  searchText: { color: '#101318', fontWeight: fontWeight.heavy, fontSize: typeScale.caption },
  message: { fontSize: 11, marginTop: 10 },
  placeRow: { minHeight: layout.minimumTouchTarget, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: spacing.sm },
  placeName: { flex: 1, fontSize: typeScale.caption, fontWeight: fontWeight.semibold },
  remove: { color: '#FF8A80', fontSize: 11, fontWeight: fontWeight.bold },
  empty: { fontSize: typeScale.caption, padding: 16 },
  footer: { fontSize: 11, textAlign: 'center', marginTop: 10 },
});
