import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'weather_location.dart';
import 'weather_models.dart';

/// Small persistent cache for the most recently fetched forecast per location.
///
/// Cached data is intentionally not treated as fresh network data: it is shown
/// immediately on launch while the provider revalidates it in the background.
class WeatherCache {
  WeatherCache._();

  static const _prefix = 'weather_snapshot_v1_';

  /// Retain stale forecasts for offline recovery; the UI labels their age.
  static const maxAge = Duration(hours: 24);

  static String _key(WeatherLocation location) {
    final latitude = location.latitude.toStringAsFixed(3);
    final longitude = location.longitude.toStringAsFixed(3);
    return '$_prefix${latitude}_$longitude';
  }

  static Future<WeatherSnapshot?> read(WeatherLocation location) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_key(location));
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['schema'] != 1) {
        return null;
      }
      final savedAt = DateTime.tryParse(decoded['savedAt'] as String? ?? '');
      if (savedAt == null ||
          DateTime.now().toUtc().difference(savedAt) > maxAge) {
        return null;
      }
      return _snapshotFromJson(
        Map<String, dynamic>.from(decoded['snapshot'] as Map),
        savedAt: savedAt,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(
    WeatherLocation location,
    WeatherSnapshot snapshot,
  ) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _key(location),
        jsonEncode({
          'schema': 1,
          'savedAt': DateTime.now().toUtc().toIso8601String(),
          'snapshot': _snapshotToJson(snapshot),
        }),
      );
    } catch (_) {
      // A storage failure must never block live weather.
    }
  }

  static Map<String, Object?> _snapshotToJson(WeatherSnapshot snapshot) => {
        'current': {
          'time': snapshot.current.time.toIso8601String(),
          'values': snapshot.current.values,
          'weatherCode': snapshot.current.weatherCode,
          'isDay': snapshot.current.isDay,
        },
        'hourly': snapshot.hourly.map((item) => {
              'time': item.time.toIso8601String(),
              'values': item.values,
              'weatherCode': item.weatherCode,
              'isDay': item.isDay,
            }).toList(),
        'daily': snapshot.daily.map((item) => {
              'date': item.date.toIso8601String(),
              'values': item.values,
              'weatherCode': item.weatherCode,
              'sunrise': item.sunrise,
              'sunset': item.sunset,
            }).toList(),
        'airQuality': snapshot.airQuality == null
            ? null
            : {
                'time': snapshot.airQuality!.time.toIso8601String(),
                'values': snapshot.airQuality!.values,
                'hourly': snapshot.airQuality!.hourly.map((item) => {
                      'time': item.time.toIso8601String(),
                      'values': item.values,
                    }).toList(),
              },
        'timezone': snapshot.timezone,
      };

  static WeatherSnapshot _snapshotFromJson(
    Map<String, dynamic> json, {
    required DateTime savedAt,
  }) {
    final currentJson = Map<String, dynamic>.from(json['current'] as Map);
    final currentValues = _readValues(currentJson['values']);
    if (currentValues['temperature_2m'] == null ||
        currentValues['apparent_temperature'] == null) {
      throw const FormatException('Cached current temperatures are incomplete.');
    }
    final current = CurrentWeather(
      time: DateTime.parse(currentJson['time'] as String),
      values: currentValues,
      weatherCode: (currentJson['weatherCode'] as num).toInt(),
      isDay: currentJson['isDay'] as bool,
    );

    final hourly = (json['hourly'] as List)
        .map((raw) {
          final item = Map<String, dynamic>.from(raw as Map);
          return HourForecast(
            time: DateTime.parse(item['time'] as String),
            values: _readValues(item['values']),
            weatherCode: (item['weatherCode'] as num).toInt(),
            isDay: item['isDay'] as bool,
          );
        })
        .toList();

    final daily = (json['daily'] as List)
        .map((raw) {
          final item = Map<String, dynamic>.from(raw as Map);
          return DayForecast(
            date: DateTime.parse(item['date'] as String),
            values: _readValues(item['values']),
            weatherCode: (item['weatherCode'] as num).toInt(),
            sunrise: item['sunrise'] as String?,
            sunset: item['sunset'] as String?,
          );
        })
        .toList();

    final rawAir = json['airQuality'];
    AirQuality? airQuality;
    if (rawAir is Map) {
      final item = Map<String, dynamic>.from(rawAir);
      final hourlyAir = (item['hourly'] as List)
          .map((raw) {
            final hour = Map<String, dynamic>.from(raw as Map);
            return AirQualityHour(
              time: DateTime.parse(hour['time'] as String),
              values: _readValues(hour['values']),
            );
          })
          .toList();
      airQuality = AirQuality(
        time: DateTime.parse(item['time'] as String),
        values: _readValues(item['values']),
        hourly: hourlyAir,
      );
    }

    return WeatherSnapshot(
      current: current,
      hourly: hourly,
      daily: daily,
      airQuality: airQuality,
      timezone: json['timezone'] as String? ?? 'Local time',
      cachedAt: savedAt,
    );
  }

  static Map<String, double?> _readValues(dynamic raw) {
    final map = Map<String, dynamic>.from(raw as Map);
    return map.map(
      (key, value) => MapEntry(
        key,
        value is num ? value.toDouble() : null,
      ),
    );
  }
}
