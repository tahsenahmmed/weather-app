export type RadarFrame = {
  time: number;
  path: string;
  kind: 'observed' | 'nowcast';
};

export type RadarFeed = {
  host: string;
  frames: RadarFrame[];
  source: 'LibreWXR' | 'RainViewer';
  maxNativeZoom: number;
};

const LIBREWXR_URL = 'https://api.librewxr.net/public/weather-maps.json';
const RAINVIEWER_URL = 'https://api.rainviewer.com/public/weather-maps.json';

function parseFeed(
  payload: unknown,
  source: RadarFeed['source'],
  maxNativeZoom: number,
  includeNowcast: boolean,
): RadarFeed {
  if (!payload || typeof payload !== 'object') {
    throw new Error('Radar provider returned an invalid response');
  }

  const data = payload as Record<string, unknown>;
  const radar = data.radar as Record<string, unknown> | undefined;
  const host = typeof data.host === 'string' ? data.host.replace(/\/$/, '') : '';
  if (!host.startsWith('https://')) {
    throw new Error('Radar provider returned an invalid tile host');
  }

  const past = Array.isArray(radar?.past) ? radar.past : [];
  const nowcast = includeNowcast && Array.isArray(radar?.nowcast) ? radar.nowcast : [];
  const mapFrames = (items: unknown[], kind: RadarFrame['kind']) =>
    items
      .filter((item): item is Record<string, unknown> => !!item && typeof item === 'object')
      .map(item => ({
        time: typeof item.time === 'number' ? item.time : Number.NaN,
        path: typeof item.path === 'string' ? item.path : '',
        kind,
      }))
      .filter(frame =>
        Number.isFinite(frame.time) &&
        frame.time > 0 &&
        frame.path.startsWith('/') &&
        !frame.path.includes('..'),
      );

  const frames = [
    ...mapFrames(past, 'observed'),
    ...mapFrames(nowcast, 'nowcast'),
  ].sort((a, b) => a.time - b.time);

  if (frames.length === 0) {
    throw new Error('Radar provider returned no usable frames');
  }

  return { host, frames, source, maxNativeZoom };
}

export function parseLibreWxrFeed(payload: unknown): RadarFeed {
  return parseFeed(payload, 'LibreWXR', 12, true);
}

export function parseRainViewerFeed(payload: unknown): RadarFeed {
  return parseFeed(payload, 'RainViewer', 7, false);
}

export function buildRadarTileUrl(feed: RadarFeed, frame: RadarFrame): string {
  return `${feed.host}${frame.path}/256/{z}/{x}/{y}/2/1_1.png`;
}

async function fetchJson(url: string): Promise<unknown> {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 12_000);
  try {
    const response = await fetch(url, { signal: controller.signal });
    if (!response.ok) throw new Error(`Radar request failed (HTTP ${response.status})`);
    return await response.json();
  } finally {
    clearTimeout(timeout);
  }
}

export async function fetchRadarFeed(): Promise<RadarFeed> {
  try {
    return parseLibreWxrFeed(await fetchJson(LIBREWXR_URL));
  } catch {
    return parseRainViewerFeed(await fetchJson(RAINVIEWER_URL));
  }
}

export function getLatestObservedFrameIndex(frames: RadarFrame[], nowSeconds: number): number {
  if (frames.length === 0) return -1;
  let latest = -1;
  for (let index = 0; index < frames.length; index += 1) {
    const frame = frames[index];
    if (frame && frame.kind === 'observed' && frame.time <= nowSeconds) latest = index;
  }
  return latest >= 0 ? latest : frames.findIndex(frame => frame.kind === 'observed');
}
