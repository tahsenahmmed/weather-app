export type WeatherPalette = {
  accent: string;
  card: string;
  secondary: string;
  tertiary: string;
  foreground: string;
  muted: string;
  background: string;
};

type WeatherColorSet = {
  accent: string;
  lightAccent: string;
  dark: { background: string; card: string; secondary: string; tertiary: string; foreground: string; muted: string };
  light: { background: string; card: string; secondary: string; tertiary: string; foreground: string; muted: string };
};

type WeatherFamily = 'clear' | 'cloud' | 'rain' | 'snow' | 'storm' | 'fog';

const WEATHER_COLORS: Record<WeatherFamily, WeatherColorSet> = {
  clear: {
    accent: '#FFC247', lightAccent: '#7A4F00',
    dark: { background: '#1B1912', card: '#392A0D', secondary: '#493612', tertiary: '#30291A', foreground: '#FFF8E8', muted: '#E5C98C' },
    light: { background: '#F5F0E5', card: '#FFF0C7', secondary: '#FFE5A4', tertiary: '#F8E9C9', foreground: '#382A0A', muted: '#73551A' },
  },
  cloud: {
    accent: '#91BFD5', lightAccent: '#315F78',
    dark: { background: '#171D21', card: '#263944', secondary: '#344B58', tertiary: '#293C4B', foreground: '#F1F8FC', muted: '#B9D0DC' },
    light: { background: '#EEF3F5', card: '#E2F0F6', secondary: '#D3E7F0', tertiary: '#E2E9F2', foreground: '#1C303B', muted: '#526D7A' },
  },
  rain: {
    accent: '#69BDF4', lightAccent: '#145B8C',
    dark: { background: '#131D27', card: '#12334D', secondary: '#1C4563', tertiary: '#203B5B', foreground: '#F0F8FF', muted: '#B5D8F0' },
    light: { background: '#EAF1F6', card: '#DDEEFF', secondary: '#CBE5FA', tertiary: '#DCE8FA', foreground: '#17334A', muted: '#496B84' },
  },
  snow: {
    accent: '#68D4D8', lightAccent: '#17666A',
    dark: { background: '#142021', card: '#123A40', secondary: '#1B5056', tertiary: '#203D52', foreground: '#EDFFFF', muted: '#B4E2E2' },
    light: { background: '#EDF5F4', card: '#D9F5F2', secondary: '#C7ECE9', tertiary: '#DCEEF4', foreground: '#14383A', muted: '#4C7372' },
  },
  storm: {
    accent: '#B69AFF', lightAccent: '#5B3D91',
    dark: { background: '#1B1723', card: '#302346', secondary: '#42305D', tertiary: '#273650', foreground: '#F8F2FF', muted: '#D2C1EF' },
    light: { background: '#F0EDF5', card: '#EEE4FF', secondary: '#E2D4FA', tertiary: '#DDE8FA', foreground: '#302344', muted: '#6D5A86' },
  },
  fog: {
    accent: '#A9BAC5', lightAccent: '#526773',
    dark: { background: '#1B2023', card: '#303A40', secondary: '#414E55', tertiary: '#303B4A', foreground: '#F4F7F9', muted: '#C5D0D6' },
    light: { background: '#EEF1F2', card: '#E8EEF1', secondary: '#DCE5E9', tertiary: '#E5E9F2', foreground: '#29363D', muted: '#586A74' },
  },
};

function weatherFamily(code: number, isDay: boolean): keyof typeof WEATHER_COLORS {
  if (code === 0 || code === 1) return isDay ? 'clear' : 'cloud';
  if (code === 2 || code === 3) return 'cloud';
  if (code === 45 || code === 48) return 'fog';
  if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return 'rain';
  if (code >= 71 && code <= 86) return 'snow';
  if (code >= 95) return 'storm';
  return 'cloud';
}

export function getWeatherPalette(weatherCode: number, isDay: boolean, dark = true): WeatherPalette {
  const family = WEATHER_COLORS[weatherFamily(weatherCode, isDay)] ?? WEATHER_COLORS.cloud;
  const tones = dark ? family.dark : family.light;
  return {
    accent: dark ? family.accent : family.lightAccent,
    card: tones.card,
    secondary: tones.secondary,
    tertiary: tones.tertiary,
    foreground: tones.foreground,
    muted: tones.muted,
    background: tones.background,
  };
}
