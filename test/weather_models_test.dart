import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/features/weather/data/weather_models.dart';

CurrentWeather _current(DateTime time, {double temperature = 26}) {
  return CurrentWeather(
    time: time,
    values: {
      'temperature_2m': temperature,
      'precipitation_probability': 0,
    },
    weatherCode: 1,
    isDay: true,
  );
}

void main() {
  group('current weather parsing', () {
    test('rejects a missing current temperature instead of inventing zero', () {
      expect(
        () => CurrentWeather.fromJson({
          'time': '2027-01-02T12:00',
          'weather_code': 1,
          'is_day': 1,
        }),
        throwsFormatException,
      );
    });
  });

  group('hourly forecast time alignment', () {
    test('starts with observed current conditions, then future forecast hours', () {
      final hourly = <String, dynamic>{
        'time': [
          '2026-12-23T00:00',
          '2026-12-23T09:00',
          '2026-12-23T10:00',
          '2026-12-23T11:00',
        ],
        'temperature_2m': [20, 25, 26, 27],
        'precipitation_probability': [0, 10, 20, 30],
        'weather_code': [0, 1, 2, 3],
        'is_day': [0, 1, 1, 1],
      };

      final result = buildHourlyForecast(
        hourly,
        _current(DateTime(2026, 12, 23, 10, 42), temperature: 26.5),
      );

      expect(result, hasLength(2));
      expect(result.first.time, DateTime(2026, 12, 23, 10, 42));
      expect(result.first.temperature, 26.5);
      expect(result.first.precipitationProbability, 20);
      expect(result.last.time, DateTime(2026, 12, 23, 11));
      expect(result.last.temperature, 27);
    });

    test('limits the visible forecast to 24 current/future points', () {
      final times = List.generate(
        30,
        (i) => DateTime(2026, 12, 23)
            .add(Duration(hours: i))
            .toIso8601String(),
      );
      final result = buildHourlyForecast(
        {
          'time': times,
          'temperature_2m': List<num>.generate(30, (i) => i),
        },
        _current(DateTime(2026, 12, 23, 3), temperature: 3.5),
      );
      expect(result, hasLength(24));
      expect(result.first.temperature, 3.5);
    });
  });

  group('weatherDescription', () {
    test('maps clear sky correctly', () {
      expect(weatherDescription(0), 'Clear sky');
    });

    test('maps thunderstorm codes correctly', () {
      expect(weatherDescription(95), 'Thunderstorm');
    });

    test('handles an unknown code safely', () {
      expect(weatherDescription(999), 'Current conditions');
    });
  });
}
