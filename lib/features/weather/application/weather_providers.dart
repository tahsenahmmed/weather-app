import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class SavedLocationsNotifier extends StateNotifier<List<WeatherLocation>> {
  SavedLocationsNotifier() : super(const []);

  static const _storageKey = 'saved_weather_locations';

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getStringList(_storageKey) ?? const [];
    state = stored.map((item) {
      final json = jsonDecode(item) as Map<String, dynamic>;
      return WeatherLocation(
        name: json['name'] as String,
        country: json['country'] as String? ?? '',
        admin1: json['admin1'] as String?,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  Future<void> toggle(WeatherLocation location) async {
    final exists = state.any((item) =>
        item.latitude == location.latitude &&
        item.longitude == location.longitude);
    final updated = [...state];
    if (exists) {
      updated.removeWhere((item) =>
          item.latitude == location.latitude &&
          item.longitude == location.longitude);
    } else {
      updated.add(location);
    }
    state = updated;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _storageKey,
      updated.map((item) => jsonEncode({
        'name': item.name,
        'country': item.country,
        'admin1': item.admin1,
        'latitude': item.latitude,
        'longitude': item.longitude,
      })).toList(),
    );
  }

  bool contains(WeatherLocation location) => state.any((item) =>
      item.latitude == location.latitude &&
      item.longitude == location.longitude);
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
