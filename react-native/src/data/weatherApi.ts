export type CurrentConditions = {
  time: string;
  temperature: number;
  feelsLike: number;
  humidity: number;
  precipitation: number;
  windSpeed: number;
  windDirection: number | null;
  windGusts: number | null;
  pressure: number;
  cloudCover: number | null;
  visibility: number | null;
  dewPoint: number | null;
  weatherCode: number;
  isDay: boolean;
};

export type HourForecast = {
  time: string;
  temperature: number;
  precipitationProbability: number;
  weatherCode: number;
  isDay: boolean;
  uvIndex: number | null;
};

export type DayForecast = {
  date: string;
  maxTemperature: number;
  minTemperature: number;
  weatherCode: number;
  sunrise: string | null;
  sunset: string | null;
  daylightSeconds: number | null;
  uvIndexMax: number | null;
  precipitationProbabilityMax: number | null;
};

export type AirQuality = {
  europeanAqi: number | null;
  pm25: number | null;
  time: string | null;
};

export type WeatherSnapshot = {
  current: CurrentConditions;
  hourly: HourForecast[];
  daily: DayForecast[];
  airQuality: AirQuality | null;
  timezone: string;
};

const CURRENT = [
  'temperature_2m', 'relative_humidity_2m', 'apparent_temperature',
  'precipitation', 'weather_code', 'is_day', 'wind_speed_10m', 'wind_direction_10m',
  'wind_gusts_10m', 'surface_pressure', 'cloud_cover', 'visibility', 'dew_point_2m',
].join(',');
const HOURLY = [
  'temperature_2m', 'precipitation_probability', 'weather_code', 'is_day', 'uv_index',
].join(',');
const DAILY = [
  'weather_code', 'temperature_2m_max', 'temperature_2m_min',
  'sunrise', 'sunset', 'daylight_duration', 'uv_index_max', 'precipitation_probability_max',
].join(',');
const AQI_CURRENT = 'pm2_5,european_aqi';

class WeatherHttpError extends Error {
  readonly status: number;

  constructor(status: number) {
    super(`Weather provider returned HTTP ${status}`);
    this.status = status;
  }
}

async function getJson(url: string, attempts = 3): Promise<Record<string, any>> {
  let lastError: unknown;
  for (let attempt = 0; attempt < attempts; attempt += 1) {
    try {
      const controller = new AbortController();
      const timeout = setTimeout(() => controller.abort(), 20000);
      let response: Response;
      try {
        response = await fetch(url, { signal: controller.signal });
      } finally {
        clearTimeout(timeout);
      }
      if (!response.ok) throw new WeatherHttpError(response.status);
      return await response.json() as Record<string, any>;
    } catch (error) {
      lastError = error;
      if (error instanceof WeatherHttpError && error.status !== 429 && error.status < 500) throw error;
      if (attempt < attempts - 1) {
        await new Promise(resolve => setTimeout(resolve, attempt === 0 ? 450 : 1100));
      }
    }
  }
  throw lastError instanceof Error ? lastError : new Error('Weather request failed');
}

function numberAt(values: unknown, index: number): number {
  if (!Array.isArray(values)) return 0;
  const value = values[index];
  return typeof value === 'number' ? value : 0;
}

function nullableNumberAt(values: unknown, index: number): number | null {
  if (!Array.isArray(values)) return null;
  const value = values[index];
  return typeof value === 'number' && Number.isFinite(value) ? value : null;
}

function stringAt(values: unknown, index: number): string | null {
  if (!Array.isArray(values)) return null;
  const value = values[index];
  return typeof value === 'string' ? value : null;
}

export function validateForecastPayload(data: unknown): asserts data is Record<string, any> {
  if (!data || typeof data !== 'object' || Array.isArray(data)) {
    throw new Error('Weather provider returned an invalid forecast');
  }
  const payload = data as Record<string, any>;
  const current = payload.current;
  const hourly = payload.hourly;
  const daily = payload.daily;
  if (
    !current || typeof current !== 'object' || typeof current.time !== 'string' ||
    !hourly || typeof hourly !== 'object' || !Array.isArray(hourly.time) ||
    !daily || typeof daily !== 'object' || !Array.isArray(daily.time)
  ) {
    throw new Error('Weather provider returned an incomplete forecast');
  }
  if (
    !Number.isFinite(Date.parse(current.time)) ||
    hourly.time.some((value: unknown) => typeof value !== 'string' || !Number.isFinite(Date.parse(value))) ||
    daily.time.some((value: unknown) => typeof value !== 'string' || !/^[0-9]{4}-[0-9]{2}-[0-9]{2}$/.test(value))
  ) {
    throw new Error('Weather provider returned invalid forecast timestamps');
  }
}

export async function fetchWeather(latitude: number, longitude: number): Promise<WeatherSnapshot> {
  const params = new URLSearchParams({
    latitude: String(latitude),
    longitude: String(longitude),
    current: CURRENT,
    hourly: HOURLY,
    daily: DAILY,
    forecast_days: '7',
    timezone: 'auto',
    temperature_unit: 'celsius',
    wind_speed_unit: 'kmh',
    precipitation_unit: 'mm',
  });
  const forecastUrl = `https://api.open-meteo.com/v1/forecast?${params.toString()}`;
  const aqiParams = new URLSearchParams({
    latitude: String(latitude),
    longitude: String(longitude),
    current: AQI_CURRENT,
    timezone: 'auto',
  });
  const aqiUrl = `https://air-quality-api.open-meteo.com/v1/air-quality?${aqiParams.toString()}`;

  const aqiPromise = getJson(aqiUrl, 1).catch(() => null);
  const data = await getJson(forecastUrl);
  validateForecastPayload(data);

  const current = data.current as Record<string, any>;
  const hourly = data.hourly as Record<string, any>;
  const daily = data.daily as Record<string, any>;
  const currentTime = new Date(String(current.time));
  const hourStart = new Date(currentTime);
  hourStart.setMinutes(0, 0, 0);
  const hourlyTimes = Array.isArray(hourly.time) ? hourly.time as string[] : [];
  const currentHourIndex = hourlyTimes.findIndex(raw => {
    const time = new Date(raw);
    return time.getFullYear() === hourStart.getFullYear() &&
      time.getMonth() === hourStart.getMonth() &&
      time.getDate() === hourStart.getDate() &&
      time.getHours() === hourStart.getHours();
  });

  const nextHours: HourForecast[] = [{
    time: String(current.time),
    temperature: Number(current.temperature_2m ?? 0),
    precipitationProbability: currentHourIndex >= 0
      ? numberAt(hourly.precipitation_probability, currentHourIndex) : 0,
    weatherCode: Number(current.weather_code ?? 0),
    isDay: Number(current.is_day ?? 1) === 1,
    uvIndex: currentHourIndex >= 0 ? nullableNumberAt(hourly.uv_index, currentHourIndex) : null,
  }];

  hourlyTimes.forEach((raw, index) => {
    if (index === currentHourIndex || new Date(raw) <= hourStart) return;
    nextHours.push({
      time: raw,
      temperature: numberAt(hourly.temperature_2m, index),
      precipitationProbability: numberAt(hourly.precipitation_probability, index),
      weatherCode: numberAt(hourly.weather_code, index),
      isDay: numberAt(hourly.is_day, index) === 1,
      uvIndex: nullableNumberAt(hourly.uv_index, index),
    });
  });

  const dailyTimes = Array.isArray(daily.time) ? daily.time as string[] : [];
  const days: DayForecast[] = dailyTimes.map((date, index) => ({
    date,
    maxTemperature: numberAt(daily.temperature_2m_max, index),
    minTemperature: numberAt(daily.temperature_2m_min, index),
    weatherCode: numberAt(daily.weather_code, index),
    sunrise: stringAt(daily.sunrise, index),
    sunset: stringAt(daily.sunset, index),
    daylightSeconds: nullableNumberAt(daily.daylight_duration, index),
    uvIndexMax: nullableNumberAt(daily.uv_index_max, index),
    precipitationProbabilityMax: nullableNumberAt(daily.precipitation_probability_max, index),
  }));

  const aqiData = await aqiPromise;
  const aqiCurrent = aqiData?.current as Record<string, any> | undefined;
  return {
    current: {
      time: String(current.time),
      temperature: Number(current.temperature_2m ?? 0),
      feelsLike: Number(current.apparent_temperature ?? 0),
      humidity: Number(current.relative_humidity_2m ?? 0),
      precipitation: Number(current.precipitation ?? 0),
      windSpeed: Number(current.wind_speed_10m ?? 0),
      windDirection: nullableNumberAt([current.wind_direction_10m], 0),
      windGusts: nullableNumberAt([current.wind_gusts_10m], 0),
      pressure: Number(current.surface_pressure ?? 1013),
      cloudCover: nullableNumberAt([current.cloud_cover], 0),
      visibility: nullableNumberAt([current.visibility], 0),
      dewPoint: nullableNumberAt([current.dew_point_2m], 0),
      weatherCode: Number(current.weather_code ?? 0),
      isDay: Number(current.is_day ?? 1) === 1,
    },
    hourly: nextHours.slice(0, 24),
    daily: days,
    airQuality: aqiCurrent ? {
      europeanAqi: typeof aqiCurrent.european_aqi === 'number' && Number.isFinite(aqiCurrent.european_aqi) ? aqiCurrent.european_aqi : null,
      pm25: typeof aqiCurrent.pm2_5 === 'number' && Number.isFinite(aqiCurrent.pm2_5) ? aqiCurrent.pm2_5 : null,
      time: typeof aqiCurrent.time === 'string' ? aqiCurrent.time : null,
    } : null,
    timezone: String(data.timezone ?? 'Local time'),
  };
}

export function describeWeather(code: number): string {
  if (code === 0) return 'Clear sky';
  if (code === 1) return 'Mainly clear';
  if (code === 2) return 'Partly cloudy';
  if (code === 3) return 'Overcast';
  if (code === 45 || code === 48) return 'Foggy';
  if ([51, 53, 55, 56, 57].includes(code)) return 'Drizzle';
  if ([61, 63, 65, 66, 67, 80, 81, 82].includes(code)) return 'Rain';
  if ([71, 73, 75, 77, 85, 86].includes(code)) return 'Snow';
  if ([95, 96, 99].includes(code)) return 'Thunderstorm';
  return 'Current conditions';
}
