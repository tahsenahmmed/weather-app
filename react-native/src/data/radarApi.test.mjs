import test from 'node:test';
import assert from 'node:assert/strict';
import {
  buildRadarTileUrl,
  getLatestObservedFrameIndex,
  parseLibreWxrFeed,
  parseRainViewerFeed,
} from './radarApi.ts';

const frames = [
  { time: 100, path: '/v2/radar/100' },
  { time: 200, path: '/v2/radar/200' },
];

test('LibreWXR parser distinguishes observed and nowcast frames in time order', () => {
  const feed = parseLibreWxrFeed({
    host: 'https://tiles.example.test/',
    radar: { past: [frames[1]], nowcast: [frames[0]] },
  });
  assert.equal(feed.source, 'LibreWXR');
  assert.equal(feed.maxNativeZoom, 12);
  assert.deepEqual(feed.frames.map(frame => frame.time), [100, 200]);
  assert.deepEqual(feed.frames.map(frame => frame.kind), ['nowcast', 'observed']);
  assert.equal(feed.host, 'https://tiles.example.test');
});

test('RainViewer parser marks its available frames as observed only', () => {
  const feed = parseRainViewerFeed({
    host: 'https://tiles.example.test',
    radar: { past: frames, nowcast: [{ time: 300, path: '/future' }] },
  });
  assert.equal(feed.source, 'RainViewer');
  assert.deepEqual(feed.frames.map(frame => frame.time), [100, 200]);
  assert.ok(feed.frames.every(frame => frame.kind === 'observed'));
});

test('tile URL follows the radar provider tile path format', () => {
  const feed = parseRainViewerFeed({ host: 'https://tiles.example.test', radar: { past: [frames[0]] } });
  assert.equal(
    buildRadarTileUrl(feed, feed.frames[0]!),
    'https://tiles.example.test/v2/radar/100/256/{z}/{x}/{y}/2/1_1.png',
  );
});

test('rejects unsafe or malformed frame metadata', () => {
  assert.throws(() => parseLibreWxrFeed({
    host: 'http://insecure.example.test',
    radar: { past: frames },
  }));
  assert.throws(() => parseRainViewerFeed({
    host: 'https://tiles.example.test',
    radar: { past: [{ time: 1, path: '/../secret' }] },
  }));
});

test('selects latest observed frame, not future nowcast', () => {
  const feed = parseLibreWxrFeed({
    host: 'https://tiles.example.test',
    radar: {
      past: [{ time: 100, path: '/past/100' }, { time: 200, path: '/past/200' }],
      nowcast: [{ time: 300, path: '/forecast/300' }],
    },
  });
  assert.equal(getLatestObservedFrameIndex(feed.frames, 150), 0);
  assert.equal(getLatestObservedFrameIndex(feed.frames, 250), 1);
  assert.equal(getLatestObservedFrameIndex([], 250), -1);
});
