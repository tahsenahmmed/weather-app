import test from 'node:test';
import assert from 'node:assert/strict';
import { getWeatherPalette } from '../theme/weatherPalette.ts';

test('dark palettes use muted weather-tinted canvases and opaque weather surfaces', () => {
  const palette = getWeatherPalette(61, true, true);
  assert.notEqual(palette.background, '#000000');
  assert.notEqual(palette.background, palette.card);
  assert.notEqual(palette.card, palette.background);
  assert.match(palette.card, /^#[0-9A-Fa-f]{6}$/);
  assert.match(palette.secondary, /^#[0-9A-Fa-f]{6}$/);
  assert.match(palette.tertiary, /^#[0-9A-Fa-f]{6}$/);
});

test('weather conditions select distinct accent and background families', () => {
  const clear = getWeatherPalette(0, true, true);
  const rain = getWeatherPalette(61, true, true);
  const snow = getWeatherPalette(71, true, true);
  const storm = getWeatherPalette(95, true, true);
  assert.notEqual(clear.accent, rain.accent);
  assert.notEqual(rain.accent, snow.accent);
  assert.notEqual(snow.accent, storm.accent);
  assert.notEqual(clear.background, rain.background);
  assert.notEqual(rain.background, snow.background);
  assert.notEqual(snow.background, storm.background);
});

test('nighttime clear skies use a cooler palette than daytime clear skies', () => {
  const day = getWeatherPalette(0, true, true);
  const night = getWeatherPalette(0, false, true);
  assert.notEqual(day.card, night.card);
  assert.notEqual(day.accent, night.accent);
});

test('light mode keeps a light canvas and dark readable text', () => {
  const palette = getWeatherPalette(80, true, false);
  assert.equal(palette.background, '#EAF1F6');
  assert.equal(palette.foreground, '#17334A');
  assert.notEqual(palette.card, palette.background);
});

function luminance(hex) {
  const channels = hex.slice(1).match(/.{2}/g).map(value => parseInt(value, 16) / 255);
  const linear = channels.map(value =>
    value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4);
  return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2];
}

function contrastRatio(first, second) {
  const a = luminance(first);
  const b = luminance(second);
  return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
}

test('weather text and accents meet readable contrast in both themes', () => {
  for (const [code, isDay] of [[0, true], [3, true], [61, true], [71, true], [95, true], [45, true]]) {
    for (const dark of [true, false]) {
      const palette = getWeatherPalette(code, isDay, dark);
      assert.ok(contrastRatio(palette.foreground, palette.card) >= 4.5);
      assert.ok(contrastRatio(palette.muted, palette.card) >= 4.5);
      assert.ok(contrastRatio(palette.accent, palette.card) >= 4.5);
    }
  }
});
