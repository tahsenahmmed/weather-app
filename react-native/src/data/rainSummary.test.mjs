import test from 'node:test';
import assert from 'node:assert/strict';
import { summarizeRainWindow } from './rainSummary.ts';

const hour = (time, precipitationProbability) => ({
  time, precipitationProbability, temperature: 20, weatherCode: 61, isDay: true, uvIndex: null,
});

test('rain summary identifies the peak and a continuous likely-rain window', () => {
  const result = summarizeRainWindow([
    hour('2026-12-31T12:00', 10),
    hour('2026-12-31T13:00', 35),
    hour('2026-12-31T14:00', 65),
    hour('2026-12-31T15:00', 48),
    hour('2026-12-31T16:00', 12),
  ]);
  assert.deepEqual(result, {
    peakProbability: 65,
    peakTime: '2026-12-31T14:00',
    windowStart: '2026-12-31T13:00',
    windowEnd: '2026-12-31T15:00',
  });
});

test('rain summary handles low probability and empty forecasts', () => {
  assert.equal(summarizeRainWindow([]), null);
  const result = summarizeRainWindow([hour('2026-12-31T12:00', 5), hour('2026-12-31T13:00', 20)]);
  assert.equal(result?.peakProbability, 20);
  assert.equal(result?.windowStart, '2026-12-31T13:00');
  assert.equal(result?.windowEnd, '2026-12-31T13:00');
});

test('rain summary uses the first likely-rain window if peak is below threshold is impossible', () => {
  const result = summarizeRainWindow([
    hour('2026-12-31T12:00', 35),
    hour('2026-12-31T13:00', 10),
    hour('2026-12-31T14:00', 45),
  ]);
  assert.equal(result?.peakProbability, 45);
  assert.equal(result?.windowStart, '2026-12-31T14:00');
  assert.equal(result?.windowEnd, '2026-12-31T14:00');
});
