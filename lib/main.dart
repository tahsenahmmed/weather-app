import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/animation/weather_animation_resources.dart';

import 'features/weather/data/geocoding_service.dart';
import 'features/weather/data/weather_location.dart';

import 'app.dart';
import 'core/feedback/app_haptics.dart';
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
  // Returning users see their saved location immediately; refresh GPS after
  // the first frame instead of blocking startup on a location request.
  final gpsPending = useCurrentLocation && savedLocation != null;
  final detectedLocation = useCurrentLocation && savedLocation == null
      ? await _detectStartupLocation()
      : null;
  if (detectedLocation != null) {
    await saveSelectedLocation(detectedLocation);
    await saveUsesCurrentLocation(true);
  }
  final initialLocation = detectedLocation ?? savedLocation;
  await AppHaptics.load();
  // Preload the hero display face before the first frame to avoid a font swap.
  GoogleFonts.getFont('Libre Baskerville');
  GoogleFonts.getFont('Playfair Display');
  try {
    await Future.wait([
      GoogleFonts.pendingFonts(),
      preloadWeatherShader(),
    ]).timeout(const Duration(seconds: 3));
  } catch (_) {
    // Offline or slow font/shader loading must not block app startup.
  }
  runApp(
    ProviderScope(
      overrides: [
        initialLocationProvider.overrideWithValue(initialLocation),
        initialUsesCurrentLocationProvider.overrideWithValue(useCurrentLocation),
        startupGpsPendingProvider.overrideWithValue(gpsPending),
      ],
      child: const WeatherApp(),
    ),
  );
}
