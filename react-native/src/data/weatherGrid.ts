export type WeatherModelLayer =
  | 'clouds'
  | 'temperature'
  | 'wind'
  | 'humidity'
  | 'uv'
  | 'pressure';

export type WeatherGridPoint = {
  latitude: number;
  longitude: number;
  values: Partial<Record<string, number>>;
};

export type WeatherGridCoordinates = {
  latitudes: number[];
  longitudes: number[];
};

export type WeatherGridFeatureCollection = {
  type: 'FeatureCollection';
  features: Array<{
    type: 'Feature';
    properties: { color: string; value: number; label: string };
    geometry: {
      type: 'Point';
      coordinates: number[];
    };
  }>;
};

const GRID_RADIUS = 4;
export const WEATHER_GRID_SPACING = 0.22;

const LAYER_FIELDS: Record<WeatherModelLayer, string> = {
  clouds: 'cloud_cover',
  temperature: 'temperature_2m',
  wind: 'wind_speed_10m',
  humidity: 'relative_humidity_2m',
  uv: 'uv_index',
  pressure: 'pressure_msl',
};

export const WEATHER_MODEL_LAYERS: WeatherModelLayer[] = [
  'clouds', 'temperature', 'wind', 'humidity', 'uv', 'pressure',
];

function normalizeLongitude(longitude: number): number {
  if (longitude >= -180 && longitude < 180) return longitude;
  return ((longitude + 180) % 360 + 360) % 360 - 180;
}

export function buildWeatherGridCoordinates(
  latitude: number,
  longitude: number,
): WeatherGridCoordinates {
  const centerLatitude = Math.max(-90, Math.min(90, latitude));
  const centerLongitude = normalizeLongitude(longitude);
  const latitudes: number[] = [];
  const longitudes: number[] = [];
  for (let row = -GRID_RADIUS; row <= GRID_RADIUS; row += 1) {
    for (let column = -GRID_RADIUS; column <= GRID_RADIUS; column += 1) {
      latitudes.push(Math.max(-90, Math.min(90, centerLatitude + row * WEATHER_GRID_SPACING)));
      longitudes.push(normalizeLongitude(centerLongitude + column * WEATHER_GRID_SPACING));
    }
  }
  return { latitudes, longitudes };
}

export function parseWeatherGrid(
  payload: unknown,
  coordinates: WeatherGridCoordinates,
): WeatherGridPoint[] {
  if (!Array.isArray(payload)) {
    throw new Error('Weather model returned an invalid grid');
  }
  const points: WeatherGridPoint[] = [];
  const count = Math.min(payload.length, coordinates.latitudes.length, coordinates.longitudes.length);
  for (let index = 0; index < count; index += 1) {
    const item = payload[index];
    if (!item || typeof item !== 'object') continue;
    const current = (item as Record<string, unknown>).current;
    if (!current || typeof current !== 'object') continue;
    const raw = current as Record<string, unknown>;
    const values: Partial<Record<string, number>> = {};
    for (const field of Object.values(LAYER_FIELDS)) {
      const value = raw[field];
      if (typeof value === 'number' && Number.isFinite(value)) values[field] = value;
    }
    if (Object.keys(values).length > 0) {
      points.push({
        latitude: coordinates.latitudes[index]!,
        longitude: coordinates.longitudes[index]!,
        values,
      });
    }
  }
  return points;
}

export async function fetchWeatherGrid(
  latitude: number,
  longitude: number,
  signal?: AbortSignal,
): Promise<WeatherGridPoint[]> {
  const coordinates = buildWeatherGridCoordinates(latitude, longitude);
  const params = new URLSearchParams({
    latitude: coordinates.latitudes.join(','),
    longitude: coordinates.longitudes.join(','),
    current: Object.values(LAYER_FIELDS).join(','),
    timezone: 'auto',
    wind_speed_unit: 'kmh',
  });
  const controller = new AbortController();
  const abortRequest = () => controller.abort();
  if (signal?.aborted) controller.abort();
  else signal?.addEventListener('abort', abortRequest, { once: true });
  const timeout = setTimeout(() => controller.abort(), 18_000);
  try {
    const response = await fetch(
      `https://api.open-meteo.com/v1/forecast?${params.toString()}`,
      { signal: controller.signal },
    );
    if (!response.ok) throw new Error(`Weather model request failed (HTTP ${response.status})`);
    return parseWeatherGrid(await response.json(), coordinates);
  } finally {
    clearTimeout(timeout);
    signal?.removeEventListener('abort', abortRequest);
  }
}

export function weatherLayerColor(layer: WeatherModelLayer, value: number): string {
  switch (layer) {
    case 'clouds':
      return value < 20 ? '#8BC9F5' : value < 50 ? '#56B4A8' : value < 80 ? '#8B9BB2' : '#596579';
    case 'temperature':
      return value < 10 ? '#438CE0' : value < 20 ? '#42B9B0' : value < 30 ? '#FFB547' : '#E85D52';
    case 'wind':
      return value < 10 ? '#55B98A' : value < 20 ? '#B6C94C' : value < 35 ? '#FFA34A' : '#E65B58';
    case 'humidity':
      return value < 35 ? '#E5A34B' : value < 60 ? '#64B9A8' : value < 80 ? '#559FE0' : '#7776C8';
    case 'uv':
      return value < 3 ? '#55B98A' : value < 6 ? '#E3C34D' : value < 8 ? '#F39A42' : '#E65B58';
    case 'pressure':
      return value < 1000 ? '#E68B55' : value < 1015 ? '#58B7A8' : '#578FCE';
  }
}

export function formatWeatherLayerValue(layer: WeatherModelLayer, value: number): string {
  switch (layer) {
    case 'clouds':
    case 'humidity': return `${Math.round(value)}%`;
    case 'temperature': return `${value.toFixed(1)}°C`;
    case 'wind': return `${value.toFixed(1)} km/h`;
    case 'uv': return value.toFixed(1);
    case 'pressure': return `${Math.round(value)} hPa`;
  }
}

export function weatherLayerLabel(layer: WeatherModelLayer): string {
  switch (layer) {
    case 'clouds': return 'Clouds';
    case 'temperature': return 'Temperature';
    case 'wind': return 'Wind';
    case 'humidity': return 'Humidity';
    case 'uv': return 'UV index';
    case 'pressure': return 'Pressure';
  }
}

export function weatherLayerDescription(layer: WeatherModelLayer): string {
  switch (layer) {
    case 'clouds': return 'Cloud cover · percentage';
    case 'temperature': return 'Air temperature · °C';
    case 'wind': return 'Wind speed · km/h';
    case 'humidity': return 'Relative humidity · percentage';
    case 'uv': return 'UV index · exposure strength';
    case 'pressure': return 'Sea-level pressure · hPa';
  }
}

export function buildWeatherGridGeoJson(
  points: WeatherGridPoint[],
  layer: WeatherModelLayer,
): WeatherGridFeatureCollection {
  const field = LAYER_FIELDS[layer];
  const features: WeatherGridFeatureCollection['features'] = [];
  for (const point of points) {
    const value = point.values[field];
    if (typeof value !== 'number' || !Number.isFinite(value)) continue;
    features.push({
      type: 'Feature',
      properties: {
        color: weatherLayerColor(layer, value),
        value,
        label: formatWeatherLayerValue(layer, value),
      },
      geometry: {
        type: 'Point',
        coordinates: [point.longitude, point.latitude],
      },
    });
  }
  return { type: 'FeatureCollection', features };
}

export function weatherLayerLegend(layer: WeatherModelLayer): Array<{ label: string; color: string }> {
  switch (layer) {
    case 'clouds': return [
      { label: 'Clear', color: '#8BC9F5' },
      { label: 'Partly cloudy', color: '#56B4A8' },
      { label: 'Mostly cloudy', color: '#8B9BB2' },
      { label: 'Overcast', color: '#596579' },
    ];
    case 'temperature': return [
      { label: '<10°C', color: '#438CE0' },
      { label: '10–19°C', color: '#42B9B0' },
      { label: '20–29°C', color: '#FFB547' },
      { label: '30°C+', color: '#E85D52' },
    ];
    case 'wind': return [
      { label: 'Calm', color: '#55B98A' },
      { label: 'Light', color: '#B6C94C' },
      { label: 'Breezy', color: '#FFA34A' },
      { label: 'Strong', color: '#E65B58' },
    ];
    case 'humidity': return [
      { label: 'Dry', color: '#E5A34B' },
      { label: 'Comfortable', color: '#64B9A8' },
      { label: 'Humid', color: '#559FE0' },
      { label: 'Very humid', color: '#7776C8' },
    ];
    case 'uv': return [
      { label: 'Low 0–2', color: '#55B98A' },
      { label: 'Moderate 3–5', color: '#E3C34D' },
      { label: 'High 6–7', color: '#F39A42' },
      { label: 'Very high 8+', color: '#E65B58' },
    ];
    case 'pressure': return [
      { label: 'Low <1000', color: '#E68B55' },
      { label: 'Typical 1000–1014', color: '#58B7A8' },
      { label: 'High 1015+', color: '#578FCE' },
    ];
  }
}
