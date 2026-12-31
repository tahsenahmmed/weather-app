import type { WeatherSnapshot } from './weatherApi';
import type { WeatherUnits } from './weatherUnits.ts';
import { formatTemperature } from './weatherUnits.ts';

export type WeatherNotice = {
  title: string;
  detail: string;
  level: 'severe' | 'caution';
};

function dayLabel(date: string, today: string): string {
  if (date === today) return 'today';
  return new Date(`${date}T12:00:00`).toLocaleDateString([], { weekday: 'long' });
}

export function buildWeatherNotices(
  snapshot: WeatherSnapshot | null,
  units: WeatherUnits,
): WeatherNotice[] {
  if (!snapshot) return [];

  const notices: WeatherNotice[] = [];
  const nearHours = snapshot.hourly.slice(0, 6);
  const thunderstorm = nearHours.find(hour => [95, 96, 99].includes(hour.weatherCode));
  if ([95, 96, 99].includes(snapshot.current.weatherCode) || thunderstorm) {
    notices.push({
      title: 'Thunderstorm risk',
      detail: 'Thunderstorm conditions appear in the current or upcoming hourly forecast. Seek shelter if thunder is heard.',
      level: 'severe',
    });
  }

  const heavyRain = nearHours.find(hour =>
    [65, 67, 82].includes(hour.weatherCode) || hour.precipitationProbability >= 80,
  );
  if (heavyRain && !thunderstorm) {
    const time = new Date(heavyRain.time).toLocaleTimeString([], { hour: 'numeric' });
    notices.push({
      title: [65, 67, 82].includes(heavyRain.weatherCode) ? 'Heavy rain possible' : 'Rain likely',
      detail: `The forecast indicates a high chance of rain around ${time}. Plan for wet conditions.`,
      level: 'caution',
    });
  }

  const today = snapshot.daily[0]?.date ?? snapshot.current.time.slice(0, 10);
  const peakUvDay = snapshot.daily.reduce<{ date: string; value: number } | null>((peak, day) => {
    const value = day.uvIndexMax ?? -1;
    return value > (peak?.value ?? -1) ? { date: day.date, value } : peak;
  }, null);
  if (peakUvDay && peakUvDay.value >= 8) {
    const label = dayLabel(peakUvDay.date, today);
    const severe = peakUvDay.value >= 11;
    notices.push({
      title: severe ? 'Extreme UV forecast' : 'Very high UV forecast',
      detail: `UV index may reach ${Math.round(peakUvDay.value)} on ${label}, strongest around midday. ${severe ? 'Limit midday sun exposure and use sun protection.' : 'Seek shade and use sun protection around midday.'}`,
      level: severe ? 'severe' : 'caution',
    });
  }

  const peakHeatDay = snapshot.daily.reduce<{ date: string; value: number } | null>((peak, day) =>
    day.maxTemperature > (peak?.value ?? -Infinity)
      ? { date: day.date, value: day.maxTemperature }
      : peak, null);
  if (peakHeatDay && peakHeatDay.value >= 37) {
    const label = dayLabel(peakHeatDay.date, today);
    const severe = peakHeatDay.value >= 40;
    notices.push({
      title: severe ? 'Extreme heat forecast' : 'High heat forecast',
      detail: `Daytime temperatures may reach ${formatTemperature(peakHeatDay.value, units.temperature)} on ${label}. ${severe ? 'Stay hydrated and reduce strenuous outdoor activity during the hottest part of the day.' : 'Take breaks, stay hydrated, and limit prolonged activity during the hottest part of the day.'}`,
      level: severe ? 'severe' : 'caution',
    });
  }

  return notices.slice(0, 4);
}
