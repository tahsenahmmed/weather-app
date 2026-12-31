export type TemperatureUnit = 'celsius' | 'fahrenheit';
export type WindUnit = 'kmh' | 'mph' | 'ms';
export type PressureUnit = 'hpa' | 'inhg';
export type PrecipitationUnit = 'mm' | 'inch';

export type WeatherUnits = {
  temperature: TemperatureUnit;
  wind: WindUnit;
  pressure: PressureUnit;
  precipitation: PrecipitationUnit;
};

export const DEFAULT_WEATHER_UNITS: WeatherUnits = {
  temperature: 'celsius',
  wind: 'kmh',
  pressure: 'hpa',
  precipitation: 'mm',
};

export function formatTemperature(value: number, unit: TemperatureUnit): string {
  return Math.round(unit === 'fahrenheit' ? value * 9 / 5 + 32 : value) + '°' +
    (unit === 'fahrenheit' ? 'F' : 'C');
}

export function formatWind(valueKmh: number, unit: WindUnit): string {
  const converted = unit === 'mph' ? valueKmh / 1.609344 : unit === 'ms' ? valueKmh / 3.6 : valueKmh;
  return converted.toFixed(1) + ' ' + (unit === 'mph' ? 'mph' : unit === 'ms' ? 'm/s' : 'km/h');
}

export function formatPressure(valueHpa: number, unit: PressureUnit): string {
  return (unit === 'inhg' ? valueHpa * 0.029529983 : valueHpa).toFixed(unit === 'inhg' ? 2 : 0) +
    ' ' + (unit === 'inhg' ? 'inHg' : 'hPa');
}

export function formatPrecipitation(valueMm: number, unit: PrecipitationUnit): string {
  return (unit === 'inch' ? valueMm / 25.4 : valueMm).toFixed(1) +
    ' ' + (unit === 'inch' ? 'in' : 'mm');
}
