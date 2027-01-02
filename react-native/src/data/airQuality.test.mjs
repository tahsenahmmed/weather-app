import test from 'node:test';
import assert from 'node:assert/strict';
import { getEuropeanAqiInfo } from './airQuality.ts';

test('European AQI maps all six bands and boundary values correctly', () => {
  assert.equal(getEuropeanAqiInfo(0).label, 'Good');
  assert.equal(getEuropeanAqiInfo(20).label, 'Good');
  assert.equal(getEuropeanAqiInfo(20.1).label, 'Fair');
  assert.equal(getEuropeanAqiInfo(40).label, 'Fair');
  assert.equal(getEuropeanAqiInfo(40.1).label, 'Moderate');
  assert.equal(getEuropeanAqiInfo(60.1).label, 'Poor');
  assert.equal(getEuropeanAqiInfo(80.1).label, 'Very poor');
  assert.equal(getEuropeanAqiInfo(100.1).label, 'Extremely poor');
});

test('missing and invalid AQI values are not classified as good', () => {
  for (const value of [null, Number.NaN, Number.POSITIVE_INFINITY, -1]) {
    assert.equal(getEuropeanAqiInfo(value).label, 'Unavailable');
  }
});

test('each AQI band includes health guidance and a distinct indicator color', () => {
  const values = [10, 30, 50, 70, 90, 110];
  const results = values.map(getEuropeanAqiInfo);
  assert.ok(results.every(result => result.advice.length > 20));
  assert.equal(new Set(results.map(result => result.color)).size, 6);
});
