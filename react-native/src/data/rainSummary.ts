import type { HourForecast } from './weatherApi';

export type RainSummary = {
  peakProbability: number;
  peakTime: string;
  windowStart: string;
  windowEnd: string;
};

const RAIN_CHANCE_THRESHOLD = 30;

export function summarizeRainWindow(hours: HourForecast[]): RainSummary | null {
  if (hours.length === 0) return null;

  let peak = hours[0];
  for (const hour of hours) {
    if (hour.precipitationProbability > peak.precipitationProbability) peak = hour;
  }

  const likelyRain = hours.filter(hour => hour.precipitationProbability >= RAIN_CHANCE_THRESHOLD);
  if (likelyRain.length === 0) {
    return {
      peakProbability: peak.precipitationProbability,
      peakTime: peak.time,
      windowStart: peak.time,
      windowEnd: peak.time,
    };
  }

  const peakIndex = hours.findIndex(hour => hour.time === peak.time);
  const relevantIndex = likelyRain.some(hour => hour.time === peak.time)
    ? peakIndex
    : hours.findIndex(hour => hour.time === likelyRain[0].time);
  let start = relevantIndex;
  let end = relevantIndex;

  while (start > 0 && hours[start - 1].precipitationProbability >= RAIN_CHANCE_THRESHOLD) start -= 1;
  while (end < hours.length - 1 && hours[end + 1].precipitationProbability >= RAIN_CHANCE_THRESHOLD) end += 1;

  return {
    peakProbability: peak.precipitationProbability,
    peakTime: peak.time,
    windowStart: hours[start].time,
    windowEnd: hours[end].time,
  };
}
