import test from 'node:test';
import assert from 'node:assert/strict';
import {
  buildWeatherGridCoordinates,
  buildWeatherGridGeoJson,
  formatWeatherLayerValue,
  parseWeatherGrid,
  weatherLayerColor,
  weatherLayerLegend,
} from './weatherGrid.ts';

test('builds a centered 9 by 9 weather grid', () => {
  const grid = buildWeatherGridCoordinates(23.8, 90.4);
  assert.equal(grid.latitudes.length, 81);
  assert.equal(grid.longitudes.length, 81);
  assert.equal(grid.latitudes[40], 23.8);
  assert.equal(grid.longitudes[40], 90.4);
  assert.equal(grid.latitudes[0], 22.92);
  assert.equal(grid.longitudes[80], 91.28);
});

test('parses model values and ignores malformed or missing samples', () => {
  const coordinates = buildWeatherGridCoordinates(23.8, 90.4);
  const points = parseWeatherGrid([
    { current: { temperature_2m: 31.2, cloud_cover: 82, wind_speed_10m: 12 } },
    { current: { temperature_2m: null, cloud_cover: Number.NaN } },
    null,
    { current: { relative_humidity_2m: 74 } },
  ], coordinates);
  assert.equal(points.length, 2);
  assert.equal(points[0]?.values.temperature_2m, 31.2);
  assert.equal(points[0]?.values.cloud_cover, 82);
  assert.equal(points[1]?.values.relative_humidity_2m, 74);
  assert.equal(points[0]?.latitude, coordinates.latitudes[0]);
});

test('rejects a non-array weather grid response', () => {
  assert.throws(() => parseWeatherGrid({ current: {} }, buildWeatherGridCoordinates(0, 0)));
});

test('builds soft point features only for available layer values', () => {
  const points = [
    { latitude: 23.8, longitude: 90.4, values: { temperature_2m: 32, cloud_cover: 10 } },
    { latitude: 24, longitude: 90.6, values: { cloud_cover: 90 } },
  ];
  const collection = buildWeatherGridGeoJson(points, 'temperature');
  assert.equal(collection.type, 'FeatureCollection');
  assert.equal(collection.features.length, 1);
  assert.equal(collection.features[0]?.properties.color, '#E85D52');
  assert.equal(collection.features[0]?.properties.label, '32.0°C');
  assert.equal(collection.features[0]?.geometry.type, 'Point');
  assert.deepEqual(collection.features[0]?.geometry.coordinates, [90.4, 23.8]);
});

test('weather layer color scales and labels cover all six model layers', () => {
  assert.equal(weatherLayerColor('clouds', 10), '#8BC9F5');
  assert.equal(weatherLayerColor('clouds', 90), '#596579');
  assert.equal(weatherLayerColor('temperature', 32), '#E85D52');
  assert.equal(weatherLayerColor('wind', 40), '#E65B58');
  assert.equal(weatherLayerColor('humidity', 90), '#7776C8');
  assert.equal(weatherLayerColor('uv', 9), '#E65B58');
  assert.equal(weatherLayerColor('pressure', 990), '#E68B55');
  assert.equal(formatWeatherLayerValue('wind', 12.34), '12.3 km/h');
  for (const layer of ['clouds', 'temperature', 'wind', 'humidity', 'uv', 'pressure']) {
    assert.ok(weatherLayerLegend(layer).length >= 3);
  }
});


test('keeps weather grid coordinates inside valid latitude and longitude ranges', () => {
  const northPole = buildWeatherGridCoordinates(90, 181);
  const southPole = buildWeatherGridCoordinates(-90, -181);
  assert.ok(northPole.latitudes.every(value => value >= -90 && value <= 90));
  assert.ok(southPole.latitudes.every(value => value >= -90 && value <= 90));
  assert.ok(northPole.longitudes.every(value => value >= -180 && value < 180));
  assert.ok(southPole.longitudes.every(value => value >= -180 && value < 180));
  assert.equal(northPole.longitudes[40], -179);
  assert.equal(southPole.longitudes[40], 179);
});
