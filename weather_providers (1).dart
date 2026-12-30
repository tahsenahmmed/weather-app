import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/weather_models.dart';
import '../data/weather_location.dart';
import '../data/weather_cache.dart';
import '../data/weather_service.dart';

final weatherServiceProvider = Provider<WeatherService>((ref) => WeatherService());

const _selectedKey = 'selected_weather_location';
const _useCurrentLocationKey = 'use_current_weather_location';

Map<String, Object?> _toJson(WeatherLocation item) => {
      'name': item.name,
      'country': item.country,
      'admin1': item.admin1,
      'latitude': item.latitude,
      'longitude': item.longitude,
    };

WeatherLocation _fromJson(String value) {
  final data = jsonDecode(value) as Map<String, dynamic>;
  return WeatherLocation(
    name: data['name'] as String,
    country: data['country'] as String? ?? '',
    admin1: data['admin1'] as String?,
    latitude: (data['latitude'] as num).toDouble(),
    longitude: (data['longitude'] as num).toDouble(),
  );
}

/// Restores the last selected city, falling back to the default location.
Future<WeatherLocation?> loadSelectedLocation() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_selectedKey);
    return value == null ? null : _fromJson(value);
  } catch (_) {
    return null;
  }
}

/// Whether the selected location should follow the device GPS position.
Future<bool?> loadUsesCurrentLocation() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_useCurrentLocationKey);
  } catch (_) {
    return null;
  }
}

Future<void> saveUsesCurrentLocation(bool value) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_useCurrentLocationKey, value);
  } catch (_) {
    // Location mode remains usable for the current session.
  }
}

/// Persists the currently selected city between app launches.
Future<void> saveSelectedLocation(WeatherLocation location) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedKey, jsonEncode(_toJson(location)));
  } catch (_) {
    // Weather functionality should remain available if local storage fails.
  }
}

final initialLocationProvider = Provider<WeatherLocation?>((ref) => null);

final initialUsesCurrentLocationProvider = Provider<bool>((ref) => false);

/// True when the app started from a saved GPS position that needs updating.
final startupGpsPendingProvider = Provider<bool>((ref) => false);

final usesCurrentLocationProvider = StateProvider<bool>((ref) {
  return ref.watch(initialUsesCurrentLocationProvider);
});

final selectedLocationProvider = StateProvider<WeatherLocation>((ref) {
  return ref.watch(initialLocationProvider) ?? const WeatherLocation(
    name: 'Dhaka',
    country: 'Bangladesh',
    latitude: 23.8103,
    longitude: 90.4125,
  );
});

class SavedLocationsNotifier extends StateNotifier<List<WeatherLocation>> {
  SavedLocationsNotifier() : super(const []);

  static const _key = 'saved_weather_locations';

  Future<void>? _loading;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final values = prefs.getStringList(_key) ?? const [];
      final cities = <WeatherLocation>[];
      for (final value in values) {
        try {
          cities.add(_fromJson(value));
        } catch (_) {
          // Skip one damaged entry instead of losing every saved city.
        }
      }
      state = cities;
    } catch (_) {
      state = const [];
    }
  }

  bool contains(WeatherLocation location) => state.any(
        (item) => item.latitude == location.latitude &&
            item.longitude == location.longitude,
      );

  Future<void> toggle(WeatherLocation location) async {
    // Never let a slow initial load overwrite (or erase) saved cities.
    await load();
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
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _key,
        updated.map((item) => jsonEncode(_toJson(item))).toList(),
      );
    } catch (_) {
      // Keep the in-memory list usable if persistence is unavailable.
    }
  }
}

final savedLocationsProvider =
    StateNotifierProvider<SavedLocationsNotifier, List<WeatherLocation>>((ref) {
  final notifier = SavedLocationsNotifier();
  notifier.load();
  return notifier;
});

class WeatherNotifier extends AsyncNotifier<WeatherSnapshot> {
  int _requestGeneration = 0;
  bool _disposed = false;
  bool _disposeHookRegistered = false;

  @override
  Future<WeatherSnapshot> build() async {
    if (!_disposeHookRegistered) {
      ref.onDispose(() => _disposed = true);
      _disposeHookRegistered = true;
    }
    final location = ref.watch(selectedLocationProvider);
    final generation = ++_requestGeneration;
    final cached = await WeatherCache.read(location);

    if (_disposed || generation != _requestGeneration) {
      // Superseded: Riverpod discards this result, so avoid a second request
      // for the new location.
      return cached ?? await _fetch(location);
    }

    if (cached != null) {
      // Render the last saved forecast immediately, then quietly replace it
      // with fresh data when the network request completes.
      unawaited(_revalidate(location, generation));
      return cached;
    }

    final fresh = await _fetch(location);
    await WeatherCache.write(location, fresh);
    return fresh;
  }

  Future<WeatherSnapshot> _fetch(WeatherLocation location) {
    return ref.read(weatherServiceProvider).fetchWeather(
          latitude: location.latitude,
          longitude: location.longitude,
        );
  }

  Future<void> _revalidate(
    WeatherLocation location,
    int generation,
  ) async {
    try {
      final fresh = await _fetch(location);
      if (_disposed ||
          generation != _requestGeneration ||
          !_isSelected(location)) {
        return;
      }
      await WeatherCache.write(location, fresh);
      if (!_disposed &&
          generation == _requestGeneration &&
          _isSelected(location)) {
        state = AsyncData(fresh);
      }
    } catch (_) {
      // Keep the cached forecast visible when the network is unavailable.
    }
  }

  bool _isSelected(WeatherLocation location) {
    final selected = ref.read(selectedLocationProvider);
    return selected.latitude == location.latitude &&
        selected.longitude == location.longitude;
  }

  /// Forces a network refresh while preserving the currently displayed data.
  Future<void> refresh() async {
    final location = ref.read(selectedLocationProvider);
    final generation = ++_requestGeneration;
    final previous = state;
    state = const AsyncLoading<WeatherSnapshot>().copyWithPrevious(previous);

    try {
      final fresh = await _fetch(location);
      if (_disposed ||
          generation != _requestGeneration ||
          !_isSelected(location)) {
        return;
      }
      await WeatherCache.write(location, fresh);
      if (!_disposed && generation == _requestGeneration) {
        state = AsyncData(fresh);
      }
    } catch (error, stackTrace) {
      if (!_disposed && generation == _requestGeneration) {
        state = AsyncError<WeatherSnapshot>(error, stackTrace)
            .copyWithPrevious(previous);
      }
      rethrow;
    }
  }
}

final weatherProvider =
    AsyncNotifierProvider<WeatherNotifier, WeatherSnapshot>(
  WeatherNotifier.new,
);


class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _load();
  }

  static const _key = 'pasos_theme_mode';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key);
    state = ThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

enum WeatherUnitSystem { metric, imperial }

class WeatherUnitSystemNotifier extends StateNotifier<WeatherUnitSystem> {
  WeatherUnitSystemNotifier() : super(WeatherUnitSystem.metric) { _load(); }
  static const _key = 'pasos_weather_unit_system';
  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getString(_key) == 'imperial' ? WeatherUnitSystem.imperial : WeatherUnitSystem.metric;
    } catch (_) {}
  }
  Future<void> setSystem(WeatherUnitSystem value) async {
    state = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, value.name);
    } catch (_) {}
  }
}

final weatherUnitSystemProvider = StateNotifierProvider<WeatherUnitSystemNotifier, WeatherUnitSystem>((ref) => WeatherUnitSystemNotifier());

class WeatherUnitSystemScope extends InheritedWidget {
  const WeatherUnitSystemScope({required this.system, required super.child, super.key});
  final WeatherUnitSystem system;
  static WeatherUnitSystem of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<WeatherUnitSystemScope>()?.system ?? WeatherUnitSystem.metric;
  @override
  bool updateShouldNotify(WeatherUnitSystemScope oldWidget) => system != oldWidget.system;
}

enum TemperatureUnit { celsius, fahrenheit }

class TemperatureUnitNotifier extends StateNotifier<TemperatureUnit> {
  TemperatureUnitNotifier() : super(TemperatureUnit.celsius) {
    _load();
  }

  static const _key = 'pasos_temperature_unit';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString(_key) == 'fahrenheit'
        ? TemperatureUnit.fahrenheit
        : TemperatureUnit.celsius;
  }

  Future<void> setUnit(TemperatureUnit unit) async {
    state = unit;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, unit.name);
  }
}

final temperatureUnitProvider =
    StateNotifierProvider<TemperatureUnitNotifier, TemperatureUnit>((ref) {
  return TemperatureUnitNotifier();
});


class TemperatureUnitScope extends InheritedWidget {
  const TemperatureUnitScope({
    required this.unit,
    required super.child,
    super.key,
  });

  final TemperatureUnit unit;

  static TemperatureUnit of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TemperatureUnitScope>()?.unit
      ?? TemperatureUnit.celsius;

  @override
  bool updateShouldNotify(TemperatureUnitScope oldWidget) => unit != oldWidget.unit;
}

String formatTemperature(BuildContext context, num celsius, {bool withUnit = true}) {
  final fahrenheit = WeatherUnitSystemScope.of(context) == WeatherUnitSystem.imperial;
  final value = fahrenheit ? (celsius * 9 / 5) + 32 : celsius.toDouble();
  return '${value.round()}${withUnit ? (fahrenheit ? '°F' : '°C') : '°'}';
}

String formatWindSpeed(BuildContext context, num kmh) {
  final imperial = WeatherUnitSystemScope.of(context) == WeatherUnitSystem.imperial;
  return '${(imperial ? kmh * 0.621371 : kmh).round()} ${imperial ? 'mph' : 'km/h'}';
}
String formatPrecipitation(BuildContext context, num mm) {
  final imperial = WeatherUnitSystemScope.of(context) == WeatherUnitSystem.imperial;
  return '${(imperial ? mm / 25.4 : mm).toStringAsFixed(1)} ${imperial ? 'in' : 'mm'}';
}
String formatPressure(BuildContext context, num hpa) {
  final imperial = WeatherUnitSystemScope.of(context) == WeatherUnitSystem.imperial;
  final value = imperial ? hpa * 0.029529983 : hpa;
  return '${value.toStringAsFixed(imperial ? 2 : 0)} ${imperial ? 'inHg' : 'hPa'}';
}
String formatVisibility(BuildContext context, num meters) {
  final imperial = WeatherUnitSystemScope.of(context) == WeatherUnitSystem.imperial;
  final km = meters / 1000;
  return '${(imperial ? km * 0.621371 : km).toStringAsFixed(1)} ${imperial ? 'mi' : 'km'}';
}
