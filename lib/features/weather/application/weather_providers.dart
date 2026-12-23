import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/weather_models.dart';
import '../data/weather_location.dart';
import '../data/weather_service.dart';

final weatherServiceProvider = Provider<WeatherService>((ref) => WeatherService());

final selectedLocationProvider = StateProvider<WeatherLocation>((ref) {
  return const WeatherLocation(
    name: 'Dhaka',
    country: 'Bangladesh',
    latitude: 23.8103,
    longitude: 90.4125,
  );
});

class SavedLocationsNotifier extends StateNotifier<List<WeatherLocation>> {
  SavedLocationsNotifier() : super(const []);

  static const _key = 'saved_weather_locations';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(_key) ?? const [];
    state = values.map((value) {
      final data = jsonDecode(value) as Map<String, dynamic>;
      return WeatherLocation(
        name: data['name'] as String,
        country: data['country'] as String? ?? '',
        admin1: data['admin1'] as String?,
        latitude: (data['latitude'] as num).toDouble(),
        longitude: (data['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  bool contains(WeatherLocation location) => state.any(
        (item) => item.latitude == location.latitude &&
            item.longitude == location.longitude,
      );

  Future<void> toggle(WeatherLocation location) async {
    final updated = [...state];
    if (contains(location)) {
      updated.removeWhere(
        (item) => item.latitude == location.latitude &&
            item.longitude == location.longitude,
      );
    } else {
      updated.add(location);
    }
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      updated
          .map(
            (item) => jsonEncode({
              'name': item.name,
              'country': item.country,
              'admin1': item.admin1,
              'latitude': item.latitude,
              'longitude': item.longitude,
            }),
          )
          .toList(),
    );
  }
}

final savedLocationsProvider =
    StateNotifierProvider<SavedLocationsNotifier, List<WeatherLocation>>((ref) {
  final notifier = SavedLocationsNotifier();
  notifier.load();
  return notifier;
});

final weatherProvider = FutureProvider<WeatherSnapshot>((ref) {
  final location = ref.watch(selectedLocationProvider);
  return ref.watch(weatherServiceProvider).fetchWeather(
        latitude: location.latitude,
        longitude: location.longitude,
      );
});
