import 'package:dio/dio.dart';

import 'weather_models.dart';

const _currentVariables = 'temperature_2m,relative_humidity_2m,dew_point_2m,apparent_temperature,uv_index,is_day,precipitation,weather_code,cloud_cover,visibility,pressure_msl,surface_pressure,wind_speed_10m,wind_direction_10m,wind_gusts_10m';
const _hourlyVariables = 'temperature_2m,relative_humidity_2m,dew_point_2m,apparent_temperature,precipitation_probability,precipitation,rain,showers,snowfall,weather_code,wind_speed_10m,wind_direction_10m,wind_gusts_10m,uv_index,is_day';
const _dailyVariables = 'weather_code,temperature_2m_max,temperature_2m_min,apparent_temperature_max,apparent_temperature_min,sunrise,sunset,uv_index_max,precipitation_sum,precipitation_probability_max,wind_speed_10m_max,wind_gusts_10m_max';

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
      : _dio = dio ?? Dio(
          BaseOptions(
            baseUrl: 'https://api.open-meteo.com/v1/',
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 20),
          ),
        );

  final Dio _dio;

  Future<Response<Map<String, dynamic>>> _requestForecast(
    Map<String, dynamic> queryParameters,
  ) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        return await _dio.get<Map<String, dynamic>>(
          'forecast',
          queryParameters: queryParameters,
        );
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        final retryable = error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.sendTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.connectionError ||
            status == 429 ||
            (status != null && status >= 500 && status <= 599);
        if (!retryable || attempt == 2) rethrow;
        // Back off between attempts to avoid hammering a slow or rate-limited API.
        await Future<void>.delayed(Duration(milliseconds: attempt == 0 ? 450 : 1100));
      }
    }
    throw StateError('Weather request failed without a response.');
  }

  Future<WeatherSnapshot> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    // Start the supplementary AQI request immediately so it overlaps the
    // forecast request instead of adding its full latency afterward.
    final airQualityRequest = _dio.get<Map<String, dynamic>>(
      'https://air-quality-api.open-meteo.com/v1/air-quality',
      options: Options(
        connectTimeout: const Duration(seconds: 7),
        receiveTimeout: const Duration(seconds: 7),
      ),
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'current': 'pm10,pm2_5,carbon_monoxide,nitrogen_dioxide,sulphur_dioxide,ozone,european_aqi,us_aqi',
        'hourly': 'pm10,pm2_5,carbon_monoxide,nitrogen_dioxide,sulphur_dioxide,ozone,european_aqi,us_aqi',
        'timezone': 'auto',
        'forecast_days': 2,
      },
    ).then<Response<Map<String, dynamic>>?>(
      (response) => response,
      onError: (Object _) => null,
    );
    final response = await _requestForecast({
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
      });

    final data = response.data;
    if (data == null || data['current'] is! Map ||
        data['hourly'] is! Map || data['daily'] is! Map) {
      throw const FormatException('The weather provider returned an incomplete forecast.');
    }

    final current = CurrentWeather.fromJson(
      Map<String, dynamic>.from(data['current'] as Map),
    );
    final hourlyData = Map<String, dynamic>.from(data['hourly'] as Map);
    final hourly = buildHourlyForecast(hourlyData, current);

    final dailyData = Map<String, dynamic>.from(data['daily'] as Map);
    final dailyTimes = (dailyData['time'] as List).cast<String>();
    final daily = <DayForecast>[];
    for (var i = 0; i < dailyTimes.length; i++) {
      final values = _numericValues(dailyData, i);
      daily.add(
        DayForecast(
          date: DateTime.parse(dailyTimes[i]),
          values: values,
          weatherCode: (values['weather_code'] ?? 0).round(),
          sunrise: (dailyData['sunrise'] as List?)?[i] as String?,
          sunset: (dailyData['sunset'] as List?)?[i] as String?,
        ),
      );
    }

    // Air quality is supplementary and must never break the main forecast.
    AirQuality? airQuality;
    try {
      final airResponse = await airQualityRequest;
      final airData = airResponse?.data;
      if (airData != null && airData['current'] is Map) {
        final airHourly = <AirQualityHour>[];
        final rawHourly = airData['hourly'];
        if (rawHourly is Map && rawHourly['time'] is List) {
          final hourlyMap = Map<String, dynamic>.from(rawHourly);
          final times = (hourlyMap['time'] as List).cast<String>();
          for (var i = 0; i < times.length; i++) {
            airHourly.add(
              AirQualityHour(
                time: DateTime.parse(times[i]),
                values: _numericValues(hourlyMap, i),
              ),
            );
          }
        }
        airQuality = AirQuality.fromJson(
          Map<String, dynamic>.from(airData['current'] as Map),
          hourly: airHourly,
        );
      }
    } catch (_) {
      // Continue with weather data if the separate air-quality API is unavailable.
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
