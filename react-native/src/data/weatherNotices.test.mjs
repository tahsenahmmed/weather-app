import test from 'node:test';
import assert from 'node:assert/strict';
import { buildWeatherNotices } from './weatherNotices.ts';
import { DEFAULT_WEATHER_UNITS } from './weatherUnits.ts';

function snapshot(overrides = {}) {
  return {
    current: {
      time: '2026-12-31T09:00',
      temperature: 35,
      feelsLike: 37,
      humidity: 60,
      precipitation: 0,
      windSpeed: 8,
      pressure: 1012,
      weatherCode: 0,
      isDay: true,
    },
    hourly: [],
    daily: [
      { date: '2026-12-31', maxTemperature: 35, minTemperature: 25, weatherCode: 0, sunrise: null, sunset: null, daylightSeconds: null, uvIndexMax: 5 },
      { date: '2027-01-01', maxTemperature: 41, minTemperature: 27, weatherCode: 0, sunrise: null, sunset: null, daylightSeconds: null, uvIndexMax: 12 },
    ],
    airQuality: null,
    timezone: 'Asia/Dhaka',
    ...overrides,
  };
}

test('heat notice reports peak day and selected Fahrenheit unit', () => {
  const notices = buildWeatherNotices(snapshot(), {
    ...DEFAULT_WEATHER_UNITS,
    temperature: 'fahrenheit',
  });
  const heat = notices.find(item => item.title === 'Extreme heat forecast');
  assert.ok(heat);
  assert.match(heat.detail, /on Friday/);
  assert.match(heat.detail, /106°F/);
  assert.doesNotMatch(heat.detail, /41°C/);
});

test('UV notice reports the day and midday timing of its peak', () => {
  const notices = buildWeatherNotices(snapshot(), DEFAULT_WEATHER_UNITS);
  const uv = notices.find(item => item.title === 'Extreme UV forecast');
  assert.ok(uv);
  assert.match(uv.detail, /on Friday, strongest around midday/);
  assert.match(uv.detail, /12/);
});

test('weather notices remain empty without a forecast', () => {
  assert.deepEqual(buildWeatherNotices(null, DEFAULT_WEATHER_UNITS), []);
});
