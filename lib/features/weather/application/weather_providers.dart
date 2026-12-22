import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/weather_models.dart';
import '../data/weather_location.dart';
import '../data/weather_service.dart';

final weatherServiceProvider = Provider<WeatherService>((ref) {
  return WeatherService();
});

final selectedLocationProvider = StateProvider<WeatherLocation>((ref) {
  return const WeatherLocation(
    name: 'Dhaka',
    country: 'Bangladesh',
    latitude: 23.8103,
    longitude: 90.4125,
  );
});

final weatherProvider = FutureProvider<WeatherSnapshot>((ref) {
  final location = ref.watch(selectedLocationProvider);
  return ref.watch(weatherServiceProvider).fetchWeather(
        latitude: location.latitude,
        longitude: location.longitude,
      );
});
