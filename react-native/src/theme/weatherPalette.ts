export type WeatherPalette = {
  accent: string;
  card: string;
  secondary: string;
  tertiary: string;
  foreground: string;
  muted: string;
  background: string;
};

function mix(hexA: string, hexB: string, amountB: number): string {
  const a = hexA.replace('#', '');
  const b = hexB.replace('#', '');
  const channels = [0, 2, 4].map(index => {
    const first = Number.parseInt(a.slice(index, index + 2), 16);
    const second = Number.parseInt(b.slice(index, index + 2), 16);
    return Math.round(first + (second - first) * amountB)
      .toString(16).padStart(2, '0');
  });
  return `#${channels.join('')}`;
}

function weatherAccent(code: number, isDay: boolean): string {
  if (code === 0 || code === 1) return isDay ? '#FFB300' : '#9FA8DA';
  if (code === 2) return '#26A69A';
  if (code === 3) return '#90A4AE';
  if (code === 45 || code === 48) return '#78909C';
  if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return '#42A5F5';
  if (code >= 71 && code <= 86) return '#26C6DA';
  if (code >= 95) return '#AB7CFF';
  return '#26A69A';
}

export function getWeatherPalette(
  weatherCode: number,
  isDay: boolean,
  dark = true,
): WeatherPalette {
  const accent = weatherAccent(weatherCode, isDay);
  const secondaryTone = mix(accent, '#26A69A', 0.38);
  const tertiaryTone = mix(accent, '#AB7CFF', 0.42);

  return {
    accent,
    card: mix(accent, dark ? '#000000' : '#FFFFFF', dark ? 0.64 : 0.80),
    secondary: mix(secondaryTone, dark ? '#000000' : '#FFFFFF', dark ? 0.68 : 0.82),
    tertiary: mix(tertiaryTone, dark ? '#000000' : '#FFFFFF', dark ? 0.66 : 0.82),
    foreground: dark ? '#F7F8FC' : '#17212B',
    muted: dark ? '#B9C4D0' : '#52616D',
    background: dark ? '#000000' : '#F4F6FA',
  };
}
