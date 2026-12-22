import 'package:dio/dio.dart';

import 'weather_models.dart';

class WeatherService {
  WeatherService([Dio? dio])
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://api.open-meteo.com/v1',
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 12),
              ),
            );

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
        'current':
            'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m',
        'hourly': 'temperature_2m,precipitation_probability',
        'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
        'forecast_days': 7,
        'timezone': 'auto',
      },
    );

    final data = response.data;
    if (data == null) {
      throw const FormatException('The weather provider returned no data.');
    }

    final current = CurrentWeather.fromJson(
      Map<String, dynamic>.from(data['current'] as Map),
    );

    final hourlyData = Map<String, dynamic>.from(data['hourly'] as Map);
    final hourlyTimes = (hourlyData['time'] as List).cast<String>();
    final hourlyTemps = (hourlyData['temperature_2m'] as List).cast<num>();
    final hourlyRain =
        (hourlyData['precipitation_probability'] as List).cast<num>();

    final hourly = <HourForecast>[];
    for (var i = 0; i < hourlyTimes.length && i < 24; i++) {
      hourly.add(
        HourForecast.fromJson(
          DateTime.parse(hourlyTimes[i]),
          hourlyTemps[i].toDouble(),
          hourlyRain[i].round(),
        ),
      );
    }

    final dailyData = Map<String, dynamic>.from(data['daily'] as Map);
    final dailyTimes = (dailyData['time'] as List).cast<String>();
    final dailyCodes = (dailyData['weather_code'] as List).cast<num>();
    final dailyMax = (dailyData['temperature_2m_max'] as List).cast<num>();
    final dailyMin = (dailyData['temperature_2m_min'] as List).cast<num>();

    final daily = <DayForecast>[];
    for (var i = 0; i < dailyTimes.length; i++) {
      daily.add(
        DayForecast(
          date: DateTime.parse(dailyTimes[i]),
          weatherCode: dailyCodes[i].round(),
          maxTemperature: dailyMax[i].toDouble(),
          minTemperature: dailyMin[i].toDouble(),
        ),
      );
    }

    return WeatherSnapshot(
      current: current,
      hourly: hourly,
      daily: daily,
    );
  }
}
