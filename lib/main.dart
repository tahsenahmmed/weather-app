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
    return await GeocodingService().reverseGeocode(
      latitude: position.latitude,
      longitude: position.longitude,
    );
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
  final initialLocation = savedLocation ?? await _detectStartupLocation();
  // Register both app font families before the first frame. The hero uses
  // Nunito gives the hero temperature softer, rounder numerals; Google Sans
  // remains the shared typeface for the rest of the interface.
  GoogleFonts.getFont('Google Sans');
  GoogleFonts.getFont('Google Sans Flex');
  GoogleFonts.getFont('Nunito');
  await Future.wait([
    GoogleFonts.pendingFonts(),
    preloadWeatherShader(),
  ]);
  runApp(
    ProviderScope(
      overrides: [
        initialLocationProvider.overrideWithValue(initialLocation),
      ],
      child: const WeatherApp(),
    ),
  );
}
