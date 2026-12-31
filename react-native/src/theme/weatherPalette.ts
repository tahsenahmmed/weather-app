export type WeatherPalette = {
  accent: string;
  card: string;
  secondary: string;
  tertiary: string;
  foreground: string;
  muted: string;
  background: string;
};

export function getWeatherPalette(
  weatherCode: number,
  isDay: boolean,
  dark = true,
): WeatherPalette {
  let accent: string;

  if (weatherCode === 0 || weatherCode === 1) {
    accent = isDay ? '#FFB300' : '#7986CB';
  } else if (weatherCode === 2) {
    accent = '#26A69A';
  } else if (weatherCode === 3 || weatherCode === 45 || weatherCode === 48) {
    accent = '#78909C';
  } else if ((weatherCode >= 51 && weatherCode <= 67) ||
             (weatherCode >= 80 && weatherCode <= 82)) {
    accent = '#42A5F5';
  } else if (weatherCode >= 71 && weatherCode <= 86) {
    accent = '#26C6DA';
  } else if (weatherCode >= 95) {
    accent = '#AB7CFF';
  } else {
    accent = '#26A69A';
  }

  return {
    accent,
    card: dark ? '#18242D' : '#DCEEFF',
    secondary: dark ? '#1C302F' : '#D8F2EC',
    tertiary: dark ? '#2A2440' : '#E9DFFF',
    foreground: dark ? '#F7F8FC' : '#17212B',
    muted: dark ? '#B9C4D0' : '#52616D',
    background: dark ? '#000000' : '#F4F6FA',
  };
}
