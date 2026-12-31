import type { HourForecast } from './weatherApi';

export type RainSummary = {
  peakProbability: number;
  peakTime: string;
  windowStart: string;
  windowEnd: string;
};

const RAIN_CHANCE_THRESHOLD = 30;

export function summarizeRainWindow(hours: HourForecast[]): RainSummary | null {
  const first = hours[0];
  if (!first) return null;

  let peak: HourForecast = first;
  for (const hour of hours) {
    if (hour.precipitationProbability > peak.precipitationProbability) peak = hour;
  }

  const hasLikelyRain = hours.some(
    hour => hour.precipitationProbability >= RAIN_CHANCE_THRESHOLD,
  );
  if (!hasLikelyRain) {
    return {
      peakProbability: peak.precipitationProbability,
      peakTime: peak.time,
      windowStart: peak.time,
      windowEnd: peak.time,
    };
  }

  // The peak must belong to a likely-rain period when any hour crosses the threshold.
  const peakIndex = hours.findIndex(hour => hour.time === peak.time);
  let start = peakIndex;
  let end = peakIndex;

  while (
    start > 0 &&
    (hours[start - 1]?.precipitationProbability ?? 0) >= RAIN_CHANCE_THRESHOLD
  ) start -= 1;

  while (
    end < hours.length - 1 &&
    (hours[end + 1]?.precipitationProbability ?? 0) >= RAIN_CHANCE_THRESHOLD
  ) end += 1;

  return {
    peakProbability: peak.precipitationProbability,
    peakTime: peak.time,
    windowStart: hours[start]?.time ?? peak.time,
    windowEnd: hours[end]?.time ?? peak.time,
  };
}
