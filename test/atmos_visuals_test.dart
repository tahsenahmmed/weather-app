import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/features/home/presentation/atmos_visuals.dart';
import 'package:weather_app/features/weather/data/weather_models.dart';

HourForecast hour(Map<String, double?> values) => HourForecast(
  time: DateTime(2027, 1, 2, 12), values: values, weatherCode: 0, isDay: true);

void main() {
  group('OutdoorComfortEstimate', () {
    test('scores mild, dry, low-UV weather highly', () {
      final result = OutdoorComfortEstimate.fromHour(hour({
        'apparent_temperature': 22,
        'precipitation_probability': 0,
        'uv_index': 1,
        'wind_speed_10m': 8,
      }));
      expect(result, isNotNull);
      expect(result!.score, greaterThan(90));
      expect(result.availableFactors, 4);
    });

    test('reweights available factors when data is missing', () {
      final result = OutdoorComfortEstimate.fromHour(hour({
        'apparent_temperature': 22,
        'precipitation_probability': 100,
      }));
      expect(result, isNotNull);
      expect(result!.score, closeTo(50, 0.001));
      expect(result.availableFactors, 2);
    });

    test('does not invent a score with fewer than two inputs', () {
      expect(OutdoorComfortEstimate.fromHour(hour({
        'apparent_temperature': 22,
      })), isNull);
    });

    test('ignores non-finite inputs', () {
      expect(OutdoorComfortEstimate.fromHour(hour({
        'apparent_temperature': double.nan,
        'precipitation_probability': 0,
      })), isNull);
    });
  });
}
