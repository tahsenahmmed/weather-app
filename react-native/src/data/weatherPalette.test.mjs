import test from 'node:test';
import assert from 'node:assert/strict';
import { getWeatherPalette } from '../theme/weatherPalette.ts';

test('dark palettes keep the canvas pure black and use opaque weather surfaces', () => {
  const palette = getWeatherPalette(61, true, true);
  assert.equal(palette.background, '#000000');
  assert.notEqual(palette.card, palette.background);
  assert.match(palette.card, /^#[0-9A-Fa-f]{6}$/);
  assert.match(palette.secondary, /^#[0-9A-Fa-f]{6}$/);
  assert.match(palette.tertiary, /^#[0-9A-Fa-f]{6}$/);
});

test('weather conditions select distinct color families', () => {
  const clear = getWeatherPalette(0, true, true);
  const rain = getWeatherPalette(61, true, true);
  const snow = getWeatherPalette(71, true, true);
  const storm = getWeatherPalette(95, true, true);
  assert.notEqual(clear.accent, rain.accent);
  assert.notEqual(rain.accent, snow.accent);
  assert.notEqual(snow.accent, storm.accent);
});

test('nighttime clear skies use a cooler palette than daytime clear skies', () => {
  const day = getWeatherPalette(0, true, true);
  const night = getWeatherPalette(0, false, true);
  assert.notEqual(day.card, night.card);
  assert.notEqual(day.accent, night.accent);
});

test('light mode keeps a light canvas and dark readable text', () => {
  const palette = getWeatherPalette(80, true, false);
  assert.equal(palette.background, '#F5F7FA');
  assert.equal(palette.foreground, '#17334A');
  assert.notEqual(palette.card, palette.background);
});
