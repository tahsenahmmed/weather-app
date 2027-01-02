import test from 'node:test';
import assert from 'node:assert/strict';
import { describeWeather, validateForecastPayload } from './weatherApi.ts';
import {
  formatTemperature,
  formatWind,
  formatPressure,
  formatPrecipitation,
  formatWindDirection,
  formatVisibility,
} from './weatherUnits.ts';

test('temperature formatting converts Celsius to Fahrenheit', () => {
  assert.equal(formatTemperature(0, 'celsius'), '0°C');
  assert.equal(formatTemperature(100, 'fahrenheit'), '212°F');
  assert.equal(formatTemperature(-40, 'fahrenheit'), '-40°F');
});

test('wind formatting converts km/h to mph and m/s', () => {
  assert.equal(formatWind(100, 'kmh'), '100.0 km/h');
  assert.equal(formatWind(100, 'mph'), '62.1 mph');
  assert.equal(formatWind(36, 'ms'), '10.0 m/s');
});

test('pressure formatting converts hPa to inHg', () => {
  assert.equal(formatPressure(1013.25, 'hpa'), '1013 hPa');
  assert.equal(formatPressure(1013.25, 'inhg'), '29.92 inHg');
});

test('precipitation formatting converts millimeters to inches', () => {
  assert.equal(formatPrecipitation(25.4, 'mm'), '25.4 mm');
  assert.equal(formatPrecipitation(25.4, 'inch'), '1.0 in');
});

test('weather codes are classified across major condition groups', () => {
  assert.equal(describeWeather(0), 'Clear sky');
  assert.equal(describeWeather(2), 'Partly cloudy');
  assert.equal(describeWeather(48), 'Foggy');
  assert.equal(describeWeather(55), 'Drizzle');
  assert.equal(describeWeather(63), 'Rain');
  assert.equal(describeWeather(75), 'Snow');
  assert.equal(describeWeather(95), 'Thunderstorm');
  assert.equal(describeWeather(999), 'Current conditions');
});

test('forecast validation accepts a minimally valid provider payload', () => {
  assert.doesNotThrow(() => validateForecastPayload({
    current: { time: '2026-12-31T12:00' },
    hourly: { time: ['2026-12-31T12:00'] },
    daily: { time: ['2026-12-31'] },
  }));
});

test('forecast validation rejects missing or malformed sections', () => {
  assert.throws(() => validateForecastPayload(null), /invalid forecast/);
  assert.throws(() => validateForecastPayload({ current: {}, hourly: {}, daily: {} }), /incomplete forecast/);
  assert.throws(() => validateForecastPayload({
    current: { time: 'not-a-date' }, hourly: { time: [] }, daily: { time: [] },
  }), /invalid forecast timestamps/);
  assert.throws(() => validateForecastPayload({
    current: { time: '2026-12-31T12:00' }, hourly: { time: ['bad-time'] }, daily: { time: [] },
  }), /invalid forecast timestamps/);
});


test('wind direction uses 16-point compass labels and handles missing values', () => {
  assert.equal(formatWindDirection(0), 'N');
  assert.equal(formatWindDirection(90), 'E');
  assert.equal(formatWindDirection(225), 'SW');
  assert.equal(formatWindDirection(360), 'N');
  assert.equal(formatWindDirection(null), '—');
});

test('visibility formatting follows the selected wind unit system', () => {
  assert.equal(formatVisibility(10000, 'kmh'), '10.0 km');
  assert.equal(formatVisibility(1609.344, 'mph'), '1.0 mi');
  assert.equal(formatVisibility(null, 'kmh'), '—');
});
