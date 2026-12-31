import React from 'react';
import { Text } from 'react-native';
import { NavigationContainer, DarkTheme } from '@react-navigation/native';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { HomeScreen } from './src/screens/HomeScreen';
import { RadarScreen } from './src/screens/RadarScreen';
import { WeatherProvider, useWeather } from './src/state/WeatherProvider';
import { getWeatherPalette } from './src/theme/weatherPalette';
import { ForecastDetailsRoute, SettingsRoute, SunMoonRoute } from './src/navigation/WeatherRoutes';

type TabParamList = { Home: undefined; SunMoon: undefined; Radar: undefined };
type RootStackParamList = { MainTabs: undefined; Settings: undefined; ForecastDetails: undefined };
const Tabs = createBottomTabNavigator<TabParamList>();
const Stack = createNativeStackNavigator<RootStackParamList>();

function MainTabs() {
  const { snapshot, dark } = useWeather();
  const palette = getWeatherPalette(snapshot?.current.weatherCode ?? 2, snapshot?.current.isDay ?? true, dark);
  return (
    <Tabs.Navigator initialRouteName="Home" screenOptions={{
      headerShown: false,
      tabBarActiveTintColor: palette.foreground,
      tabBarInactiveTintColor: palette.muted,
      tabBarStyle: { backgroundColor: palette.card, borderTopColor: palette.secondary, height: 62, paddingTop: 7, paddingBottom: 7 },
      tabBarLabelStyle: { fontSize: 10, fontWeight: '800', marginTop: 1 },
      tabBarIconStyle: { marginTop: 1 },
    }}>
      <Tabs.Screen name="Home" component={HomeScreen}
        options={{ tabBarLabel: 'Weather', tabBarIcon: ({ color }) => <Text style={{ color, fontSize: 20, fontWeight: '700' }}>☀</Text> }} />
      <Tabs.Screen name="Radar" component={RadarScreen}
        options={{ tabBarLabel: 'Radar', tabBarIcon: ({ color }) => <Text style={{ color, fontSize: 19, fontWeight: '700' }}>◉</Text> }} />
      <Tabs.Screen name="SunMoon" component={SunMoonRoute}
        options={{ tabBarLabel: 'Sun & Moon', tabBarIcon: ({ color }) => <Text style={{ color, fontSize: 20, fontWeight: '700' }}>☾</Text> }} />
    </Tabs.Navigator>
  );
}

function AppNavigation() {
  const { snapshot, dark } = useWeather();
  const palette = getWeatherPalette(snapshot?.current.weatherCode ?? 2, snapshot?.current.isDay ?? true, dark);
  const navigationTheme = {
    ...DarkTheme,
    dark,
    colors: { ...DarkTheme.colors, primary: palette.accent, background: palette.background,
      card: palette.card, text: palette.foreground, border: palette.secondary, notification: palette.accent },
  };
  return (
    <NavigationContainer theme={navigationTheme}>
      <Stack.Navigator initialRouteName="MainTabs" screenOptions={{
        headerShown: false, animation: 'fade_from_bottom', contentStyle: { backgroundColor: palette.background },
      }}>
        <Stack.Screen name="MainTabs" component={MainTabs} />
        <Stack.Screen name="Settings" component={SettingsRoute} />
        <Stack.Screen name="ForecastDetails" component={ForecastDetailsRoute} />
      </Stack.Navigator>
    </NavigationContainer>
  );
}

export default function App() {
  return <SafeAreaProvider><WeatherProvider><AppNavigation /></WeatherProvider></SafeAreaProvider>;
}
