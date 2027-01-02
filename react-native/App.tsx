import React from 'react';
import { Text, View } from 'react-native';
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
      tabBarStyle: { position: 'absolute', left: 16, right: 16, bottom: 12, height: 68, paddingTop: 8, paddingBottom: 8, borderTopWidth: 0, borderWidth: 0, borderRadius: 25, backgroundColor: dark ? 'rgba(39, 48, 53, 0.82)' : 'rgba(255, 255, 255, 0.78)', elevation: 0, shadowColor: '#000000', shadowOpacity: 0.12, shadowRadius: 18, shadowOffset: { width: 0, height: 6 } },
      tabBarItemStyle: { borderRadius: 19, marginHorizontal: 5, marginVertical: 3 },
      tabBarActiveBackgroundColor: dark ? 'rgba(255,255,255,0.09)' : 'rgba(30,45,55,0.07)',
      tabBarLabelStyle: { fontSize: 10, fontWeight: '800', marginTop: 1 },
      tabBarIconStyle: { marginTop: 1 },
    }}>
      <Tabs.Screen name="Home" component={HomeScreen}
        options={{ tabBarLabel: 'Weather', tabBarIcon: ({ color, focused }) => <Text style={{ color, fontSize: focused ? 22 : 20, fontWeight: '700' }}>☀</Text> }} />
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
