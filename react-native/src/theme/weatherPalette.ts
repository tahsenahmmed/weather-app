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
    dark: { background: '#201D17', card: '#302A20', secondary: '#3D3528', tertiary: '#292720', foreground: '#F8F3E8', muted: '#C8BDA7' },
    light: { background: '#F5F0E5', card: '#FFF0C7', secondary: '#FFE5A4', tertiary: '#F8E9C9', foreground: '#382A0A', muted: '#73551A' },
  },
  cloud: {
    accent: '#91BFD5', lightAccent: '#315F78',
    dark: { background: '#192126', card: '#28343A', secondary: '#35434A', tertiary: '#252F35', foreground: '#F0F5F5', muted: '#B6C5C9' },
    light: { background: '#EEF3F5', card: '#E2F0F6', secondary: '#D3E7F0', tertiary: '#E2E9F2', foreground: '#1C303B', muted: '#526D7A' },
  },
  rain: {
    accent: '#69BDF4', lightAccent: '#145B8C',
    dark: { background: '#18232C', card: '#263944', secondary: '#344B56', tertiary: '#25313C', foreground: '#F0F6F8', muted: '#B6C9D2' },
    light: { background: '#EAF1F6', card: '#DDEEFF', secondary: '#CBE5FA', tertiary: '#DCE8FA', foreground: '#17334A', muted: '#496B84' },
  },
  snow: {
    accent: '#68D4D8', lightAccent: '#17666A',
    dark: { background: '#192627', card: '#293D3D', secondary: '#354C4B', tertiary: '#263638', foreground: '#F0F8F6', muted: '#B9D0CC' },
    light: { background: '#EDF5F4', card: '#D9F5F2', secondary: '#C7ECE9', tertiary: '#DCEEF4', foreground: '#14383A', muted: '#4C7372' },
  },
  storm: {
    accent: '#B69AFF', lightAccent: '#5B3D91',
    dark: { background: '#211D29', card: '#332D40', secondary: '#433B50', tertiary: '#2B3040', foreground: '#F7F3FA', muted: '#C9BED7' },
    light: { background: '#F0EDF5', card: '#EEE4FF', secondary: '#E2D4FA', tertiary: '#DDE8FA', foreground: '#302344', muted: '#6D5A86' },
  },
  fog: {
    accent: '#A9BAC5', lightAccent: '#526773',
    dark: { background: '#1E2427', card: '#30393D', secondary: '#3D484D', tertiary: '#2A3439', foreground: '#F3F6F7', muted: '#C0CACE' },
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
