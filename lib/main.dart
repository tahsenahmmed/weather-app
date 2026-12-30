import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/animation/weather_animation_resources.dart';

import 'features/weather/data/geocoding_service.dart';
import 'features/weather/data/weather_location.dart';

import 'app.dart';
import 'features/weather/application/weather_providers.dart';

Future<WeatherLocation?> _detectStartupLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return null;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    try {
      return await GeocodingService().reverseGeocode(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return WeatherLocation(
        name: 'Current location',
        country: '',
        latitude: position.latitude,
        longitude: position.longitude,
      );
    }
  } catch (_) {
    return null;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  const overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
  );
  SystemChrome.setSystemUIOverlayStyle(overlayStyle);

  // Load the saved choice first; otherwise resolve the device location before
  // the first weather request so Dhaka is never shown as a startup placeholder.
  final savedLocation = await loadSelectedLocation();
  final savedGpsMode = await loadUsesCurrentLocation();
  // A GPS-selected location follows the device on every cold launch. A
  // manually selected city remains fixed until the user chooses GPS again.
  final useCurrentLocation = savedGpsMode ?? (savedLocation == null);
  final detectedLocation = useCurrentLocation
      ? await _detectStartupLocation()
      : null;
  final initialLocation = detectedLocation ?? savedLocation;
  // Preload the full display/body family before the first frame to prevent
  // fallback-font flashes when weather data and animated surfaces appear.
  for (final weight in const [
    FontWeight.w300,
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
    FontWeight.w800,
  ]) {
    GoogleFonts.getFont('Plus Jakarta Sans', fontWeight: weight);
  }
  // Keep Nunito available for existing hand-tuned hero labels during migration.
  for (final weight in const [
    FontWeight.w300,
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
    FontWeight.w800,
    FontWeight.w900,
  ]) {
    GoogleFonts.getFont('Nunito', fontWeight: weight);
  }
  await Future.wait([
    GoogleFonts.pendingFonts(),
    preloadWeatherShader(),
  ]);
  runApp(
    ProviderScope(
      overrides: [
        initialLocationProvider.overrideWithValue(initialLocation),
        initialUsesCurrentLocationProvider.overrideWithValue(useCurrentLocation),
      ],
      child: const WeatherApp(),
    ),
  );
}
