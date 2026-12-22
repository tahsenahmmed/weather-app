import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/weather_models.dart';
import '../data/weather_service.dart';

final weatherServiceProvider = Provider<WeatherService>((ref) {
  return WeatherService();
});

final weatherProvider = FutureProvider<WeatherSnapshot>((ref) {
  // Dhaka is the initial fallback location. Location detection is added next.
  return ref.watch(weatherServiceProvider).fetchWeather(
        latitude: 23.8103,
        longitude: 90.4125,
      );
});
