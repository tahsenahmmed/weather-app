import 'package:dio/dio.dart';

import 'weather_models.dart';

const _currentVariables = 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,rain,showers,snowfall,weather_code,cloud_cover,pressure_msl,surface_pressure,wind_speed_10m,wind_direction_10m,wind_gusts_10m';
const _hourlyVariables = 'temperature_2m,relative_humidity_2m,dew_point_2m,apparent_temperature,precipitation_probability,precipitation,rain,showers,snowfall,snow_depth,weather_code,pressure_msl,surface_pressure,cloud_cover,cloud_cover_low,cloud_cover_mid,cloud_cover_high,visibility,evapotranspiration,vapour_pressure_deficit,wind_speed_10m,wind_direction_10m,wind_gusts_10m,soil_temperature_0cm,soil_moisture_0_to_1cm,uv_index,uv_index_clear_sky,is_day,sunshine_duration,shortwave_radiation,direct_radiation,diffuse_radiation';
const _dailyVariables = 'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,uv_index_clear_sky_max,precipitation_sum,rain_sum,showers_sum,snowfall_sum,precipitation_hours,precipitation_probability_max,wind_speed_10m_max,wind_gusts_10m_max,wind_direction_10m_dominant,shortwave_radiation_sum,et0_fao_evapotranspiration';
const _airVariables = 'pm10,pm2_5,carbon_monoxide,nitrogen_dioxide,sulphur_dioxide,ozone,aerosol_optical_depth,dust,uv_index,uv_index_clear_sky,ammonia,european_aqi,us_aqi';

Map<String, double?> _numericValues(Map<String, dynamic> data, int index) {
  final values = <String, double?>{};
  for (final entry in data.entries) {
    if (entry.key == 'time' || entry.value is! List) continue;
    final list = entry.value as List;
    if (index < list.length && list[index] is num) {
      values[entry.key] = (list[index] as num).toDouble();
    }
  }
  return values;
}

class WeatherService {
  WeatherService([Dio? dio])
      : _dio = dio ?? Dio(BaseOptions(
          baseUrl: 'https://api.open-meteo.com/v1',
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
        ));

  final Dio _dio;

  Future<WeatherSnapshot> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/forecast',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'current': _currentVariables,
        'hourly': _hourlyVariables,
        'daily': _dailyVariables,
        'forecast_days': 7,
        'timezone': 'auto',
        'temperature_unit': 'celsius',
        'wind_speed_unit': 'kmh',
        'precipitation_unit': 'mm',
      },
    );

    final data = response.data;
    if (data == null) throw const FormatException('The weather provider returned no data.');

    final current = CurrentWeather.fromJson(Map<String, dynamic>.from(data['current'] as Map));
    final hourlyData = Map<String, dynamic>.from(data['hourly'] as Map);
    final hourlyTimes = (hourlyData['time'] as List).cast<String>();

    // Open-Meteo timestamps are in the selected location's timezone. Anchor the
    // filter to its current.time, not the phone timezone or midnight array start.
    final now = current.time;
    final currentHour = DateTime(now.year, now.month, now.day, now.hour);
    final hourly = <HourForecast>[];
    for (var i = 0; i < hourlyTimes.length; i++) {
      final time = DateTime.parse(hourlyTimes[i]);
      if (time.isBefore(currentHour)) continue;
      hourly.add(HourForecast(
        time: time,
        values: _numericValues(hourlyData, i),
        weatherCode: (_numericValues(hourlyData, i)['weather_code'] ?? 0).round(),
        isDay: (_numericValues(hourlyData, i)['is_day'] ?? 0) == 1,
      ));
      if (hourly.length == 24) break;
    }

    final dailyData = Map<String, dynamic>.from(data['daily'] as Map);
    final dailyTimes = (dailyData['time'] as List).cast<String>();
    final daily = <DayForecast>[];
    for (var i = 0; i < dailyTimes.length; i++) {
      final values = _numericValues(dailyData, i);
      daily.add(DayForecast(
        date: DateTime.parse(dailyTimes[i]),
        values: values,
        weatherCode: (values['weather_code'] ?? 0).round(),
      ));
    }

    AirQuality? airQuality;
    try {
      final airResponse = await _dio.get<Map<String, dynamic>>(
        'https://air-quality-api.open-meteo.com/v1/air-quality',
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'current': 'pm10,pm2_5,carbon_monoxide,nitrogen_dioxide,sulphur_dioxide,ozone,aerosol_optical_depth,dust,uv_index,uv_index_clear_sky,ammonia,european_aqi,us_aqi',
          'hourly': _airVariables,
          'timezone': 'auto',
          'forecast_days': 5,
        },
      );
      final airData = airResponse.data;
      if (airData != null && airData['current'] is Map) {
        airQuality = AirQuality.fromJson(Map<String, dynamic>.from(airData['current'] as Map));
      }
    } on DioException {
      // Weather remains usable if the separate air-quality service is unavailable.
    }

    return WeatherSnapshot(
      current: current,
      hourly: hourly,
      daily: daily,
      airQuality: airQuality,
      timezone: data['timezone'] as String? ?? 'Local time',
    );
  }
}
