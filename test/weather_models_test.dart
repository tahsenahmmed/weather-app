import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/features/weather/data/weather_models.dart';

void main() {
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
