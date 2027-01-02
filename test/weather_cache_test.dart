import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/features/weather/data/weather_cache.dart';
import 'package:weather_app/features/weather/data/weather_location.dart';

void main() {
  const city = WeatherLocation(
    name: 'Dhaka',
    country: 'Bangladesh',
    latitude: 23.81,
    longitude: 90.41,
  );

  Future<bool> readAfter(Duration age) async {
    SharedPreferences.setMockInitialValues({
      'weather_snapshot_v1_23.810_90.410': jsonEncode({
        'schema': 1,
        'savedAt': DateTime.now().toUtc().subtract(age).toIso8601String(),
        'snapshot': {
          'current': {
            'time': '2026-12-31T12:00',
            'values': <String, double>{
              'temperature_2m': 25,
              'apparent_temperature': 26,
            },
            'weatherCode': 0,
            'isDay': true,
          },
          'hourly': <Object>[],
          'daily': <Object>[],
          'airQuality': null,
          'timezone': 'Asia/Dhaka',
        },
      }),
    });
    return await WeatherCache.read(city) != null;
  }

  test('uses a recent cached forecast', () async {
    expect(await readAfter(const Duration(hours: 1)), isTrue);
  });

  test('keeps a stale cached forecast available for offline recovery', () async {
    expect(await readAfter(const Duration(hours: 7)), isTrue);
  });

  test('rejects a cached forecast older than 24 hours', () async {
    expect(await readAfter(const Duration(hours: 25)), isFalse);
  });
}
