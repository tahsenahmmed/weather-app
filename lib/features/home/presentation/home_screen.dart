// ignore_for_file: require_trailing_commas, prefer_const_constructors


import 'dart:math' as math;
import 'dart:ui' as ui;

import '../data/rain_particle_bridge_stub.dart'
    if (dart.library.io) '../data/rain_particle_bridge_native.dart';

import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';

import '../../../core/feedback/app_haptics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

import '../../../core/animation/weather_animation_resources.dart';

import '../../weather/data/weather_location.dart';
import '../../weather/data/geocoding_service.dart';

import '../../weather/application/weather_providers.dart';
import '../../weather/data/weather_models.dart';
import '../../radar/presentation/radar_screen.dart';
import 'expressive.dart';
import 'ios_expand.dart';
import 'air_quality_card.dart';
import 'atmos_visuals.dart';
import 'details_page.dart';



Future<WeatherLocation> _resolveDeviceLocation({
  WeatherLocation? previous,
}) async {
  // Coordinates are the essential result. Address lookup is best-effort so
  // a geocoding outage cannot prevent weather from loading for this position.
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );

  // Ignore ordinary GPS drift. It should not trigger reverse geocoding or
  // replace a stable city label unless the device has moved meaningfully.
  if (previous != null) {
    final movedMeters = Geolocator.distanceBetween(
      previous.latitude,
      previous.longitude,
      position.latitude,
      position.longitude,
    );
    if (movedMeters < 1000) return previous;
  }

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
}

class _WeatherPalette {
  const _WeatherPalette({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.deep,
    required this.glow,
  });

  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color deep;
  final Color glow;
}

Color _weatherAccent(int code, bool isDay) {
  // Muted, distinct WMO condition families: warm sun, cool rain, icy snow and violet storms.
  if (code == 0 || code == 1) return isDay ? const Color(0xFFD99A43) : const Color(0xFF818BC2);
  if (code == 2) return isDay ? const Color(0xFF78A99C) : const Color(0xFF789BAE);
  if (code == 3) return const Color(0xFF778B9D);
  if (code == 45 || code == 48) return const Color(0xFF98A7A9);
  if (code == 56 || code == 57) return const Color(0xFF83B8C8);
  if (code == 66 || code == 67) return const Color(0xFF72A9C8);
  if (code >= 51 && code <= 55) return const Color(0xFF70AFAF);
  if (code >= 61 && code <= 65) return const Color(0xFF648FB8);
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return isDay ? const Color(0xFF8DBBCB) : const Color(0xFF879FC5);
  if (code >= 80 && code <= 82) return const Color(0xFF5E88B4);
  if (code >= 95 && code <= 99) return const Color(0xFF927DB8);
  return const Color(0xFF81949B);
}

_WeatherPalette _weatherPalette(int code, bool isDay, {bool dark = false}) {
  final raw = _weatherAccent(code, isDay);
  final hsl = HSLColor.fromColor(raw);
  final accent = hsl
      .withSaturation((hsl.saturation + 0.20).clamp(0.0, 0.90).toDouble())
      .withLightness(dark ? 0.60 : 0.49)
      .toColor();
  final secondary = Color.lerp(accent, const Color(0xFF69B4BE), 0.22)!;
  final tertiary = Color.lerp(
    accent,
    code >= 95 ? const Color(0xFFB69AD5) : const Color(0xFF9AA7D0),
    0.20,
  )!;
  final canvasBase = dark ? const Color(0xFF111923) : const Color(0xFFEEF2EF);
  return _WeatherPalette(
    primary: accent,
    secondary: secondary,
    tertiary: tertiary,
    deep: Color.lerp(canvasBase, accent, dark ? 0.43 : 0.32)!,
    glow: Color.lerp(accent, Colors.white, dark ? 0.30 : 0.18)!,
  );
}

ThemeData _weatherReactiveTheme(
  ThemeData base,
  CurrentWeather? current, {
  int? weatherCode,
  bool isDay = true,
}) {
  final dark = base.brightness == Brightness.dark;
  final palette = _weatherPalette(
    current?.weatherCode ?? weatherCode ?? -1,
    current?.isDay ?? isDay,
    dark: dark,
  );
  final background = palette.deep;
  final cardBase = dark ? const Color(0xFF202B35) : const Color(0xFFFAFBF7);
  final cardLow = Color.alphaBlend(palette.primary.withValues(alpha: dark ? 0.10 : 0.07), cardBase);
  final card = Color.alphaBlend(palette.secondary.withValues(alpha: dark ? 0.13 : 0.10), cardBase);
  final cardHigh = Color.alphaBlend(palette.primary.withValues(alpha: dark ? 0.18 : 0.13), cardBase);
  final soft = Color.alphaBlend(palette.tertiary.withValues(alpha: dark ? 0.20 : 0.15), cardBase);
  final ink = dark ? const Color(0xFFF7F7FA) : const Color(0xFF17191C);
  final muted = dark ? const Color(0xFFD0D5DB) : const Color(0xFF414950);
  final line = dark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.09);
  final scheme = base.colorScheme.copyWith(
    primary: palette.primary,
    onPrimary: const Color(0xFF17212A),
    primaryContainer: cardHigh,
    onPrimaryContainer: ink,
    secondary: palette.secondary,
    onSecondary: const Color(0xFF17212A),
    secondaryContainer: soft,
    onSecondaryContainer: ink,
    tertiary: palette.tertiary,
    onTertiary: const Color(0xFF17212A),
    tertiaryContainer: card,
    onTertiaryContainer: ink,
    surface: background,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerLowest: cardLow,
    surfaceContainerLow: cardLow,
    surfaceContainer: card,
    surfaceContainerHigh: cardHigh,
    surfaceContainerHighest: soft,
    outlineVariant: line,
  );
  return base.copyWith(
    colorScheme: scheme,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    scaffoldBackgroundColor: background,
    iconButtonTheme: IconButtonThemeData(
      variant: StyleVariant.material3Expressive,
      style: IconButton.styleFrom(foregroundColor: ink),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.primary),
  );
}

class _WeatherBackdrop extends StatelessWidget {
  const _WeatherBackdrop({
    required this.child,
    required this.weatherTime,
    required this.sunrise,
    required this.sunset,
    required this.scrollProgress,
    required this.refreshPull,
  });

  final Widget child;
  final DateTime? weatherTime;
  final String? sunrise;
  final String? sunset;
  final ValueListenable<double> scrollProgress;
  final ValueListenable<double> refreshPull;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Keep the weather tint atmospheric and low-contrast in both themes.
    final glow = colors.brightness == Brightness.dark ? 0.36 : 0.29;
    return ColoredBox(
      color: colors.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.72, -0.78),
                  radius: 1.28,
                  colors: [
                    colors.primary.withValues(alpha: glow),
                    colors.primary.withValues(alpha: glow * 0.30),
                    colors.surface.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.48, 1],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.92, 0.82),
                  radius: 1.05,
                  colors: [
                    colors.tertiary.withValues(alpha: glow * 0.34),
                    colors.surface.withValues(alpha: 0),
                  ],
                  stops: const [0, 1],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.08, 0.12),
                  radius: 0.92,
                  colors: [
                    colors.secondary.withValues(alpha: glow * 0.52),
                    colors.surface.withValues(alpha: 0),
                  ],
                  stops: const [0, 1],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const double _trigger = 90;

  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _heroCollapse = ValueNotifier<double>(0);
  final ValueNotifier<double> _refreshPull = ValueNotifier<double>(0);
  bool _refreshing = false;
  bool _keepStale = false;
  bool _armed = false;
  DateTime? _leftAt;
  late final AppLifecycleListener _lifecycle;

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final offset = _scrollController.offset;
    _heroCollapse.value = (offset / 380).clamp(0.0, 1.0).toDouble();

    // Read the same overscroll value that positions the scrollable content.
    // No independent accumulation, release controller, or artificial clamp.
    final pull = math.max(0.0, -offset);
    _refreshPull.value = pull;

    final armed = pull >= _trigger;
    if (armed && !_armed && !_refreshing) {
      AppHaptics.mediumImpact();
    }
    _armed = armed;
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    _keepStale = true;
    var gpsUpdateFailed = false;
    var locationChanged = false;
    try {
      // GPS mode is live: resolve the device again before requesting weather.
      // A location failure must not prevent refreshing the last known position.
      if (ref.read(usesCurrentLocationProvider)) {
        try {
          if (await Geolocator.isLocationServiceEnabled()) {
            final permission = await Geolocator.checkPermission();
            if (permission == LocationPermission.whileInUse ||
                permission == LocationPermission.always) {
              final previousLocation = ref.read(selectedLocationProvider);
              final latestLocation = await _resolveDeviceLocation(
                previous: previousLocation,
              );
              if (mounted) {
                final movedMeters = Geolocator.distanceBetween(
                  previousLocation.latitude,
                  previousLocation.longitude,
                  latestLocation.latitude,
                  latestLocation.longitude,
                );
                if (movedMeters >= 1000) {
                  // The location change automatically rebuilds weatherProvider.
                  // Await it below instead of launching a duplicate refresh.
                  ref.read(selectedLocationProvider.notifier).state =
                      latestLocation;
                  locationChanged = true;
                }
                _keepStale = true;
              }
            } else {
              gpsUpdateFailed = true;
            }
          } else {
            gpsUpdateFailed = true;
          }
        } catch (_) {
          gpsUpdateFailed = true;
        }
      }

      if (locationChanged) {
        await ref.read(weatherProvider.future);
      } else {
        await ref.read(weatherProvider.notifier).refresh();
      }
      _keepStale = false;
      gpsUpdateFailed ? AppHaptics.error() : AppHaptics.success();
      if (gpsUpdateFailed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update GPS location. Refreshed the last known location.'),
          ),
        );
      }
    } catch (_) {
      AppHaptics.error();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Refresh failed. Showing older data.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    if (ref.read(startupGpsPendingProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refresh();
      });
    }
    // Refresh when the user returns after 15 minutes or more.
    _lifecycle = AppLifecycleListener(
      onHide: () => _leftAt = DateTime.now(),
      onShow: () {
        final left = _leftAt;
        if (left != null &&
            DateTime.now().difference(left) >= const Duration(minutes: 15)) {
          _refresh();
        }
      },
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _refreshPull.dispose();
    _heroCollapse.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    AppHaptics.selection();
    if (!_scrollController.hasClients) return;
    if (MediaQuery.of(context).disableAnimations) {
      _scrollController.jumpTo(0);
      return;
    }
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
    );
  }

  void _handleCitySwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 450) return;
    final locations = ref.read(savedLocationsProvider);
    if (locations.length < 2) return;

    final selected = ref.read(selectedLocationProvider);
    final currentIndex = locations.indexWhere(
      (city) =>
          city.latitude == selected.latitude &&
          city.longitude == selected.longitude,
    );
    final direction = velocity < 0 ? 1 : -1;
    final nextIndex = currentIndex < 0
        ? (direction > 0 ? 0 : locations.length - 1)
        : (currentIndex + direction + locations.length) % locations.length;
    AppHaptics.selection();
    ref.read(usesCurrentLocationProvider.notifier).state = false;
    ref.read(selectedLocationProvider.notifier).state = locations[nextIndex];
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final weather = ref.watch(weatherProvider);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    ref.listen(selectedLocationProvider, (_, next) {
      saveSelectedLocation(next);
    });
    ref.listen(usesCurrentLocationProvider, (_, next) {
      saveUsesCurrentLocation(next);
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reactiveTheme = applyExpressive(
      _weatherReactiveTheme(
        Theme.of(context),
        weather.valueOrNull?.current,
      ),
    );
    final hourly = weather.valueOrNull == null
        ? const <HourForecast>[]
        : upcomingHours(
            weather.valueOrNull!.hourly,
            weather.valueOrNull!.current.time,
          );
    return AnimatedTheme(
      data: reactiveTheme,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
      backgroundColor: reactiveTheme.colorScheme.surface,
      body: _WeatherBackdrop(
        weatherTime: weather.valueOrNull?.current.time,
        sunrise: weather.valueOrNull?.daily.isNotEmpty == true
            ? weather.valueOrNull!.daily.first.sunrise
            : null,
        sunset: weather.valueOrNull?.daily.isNotEmpty == true
            ? weather.valueOrNull!.daily.first.sunset
            : null,
        scrollProgress: _heroCollapse,
        refreshPull: _refreshPull,
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 460),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: child,
                ),
                child: weather.when(
                skipLoadingOnRefresh: true,
                skipLoadingOnReload: true,
                skipError: _keepStale,
                loading: () => const _WeatherInitialLoading(
                  key: ValueKey('weather-initial-loading'),
                ),
                error: (error, stack) => _ErrorView(
                  message: 'Weather data could not be loaded.',
                  detail: 'Check your internet connection, then try again.',
                  onRetry: () => ref.invalidate(weatherProvider),
                ),
                data: (snapshot) => Stack(
                    fit: StackFit.expand,
                    children: [
                      NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          // Keep the hero directly coupled to the user's scroll.
                          // Automatic snapping interrupted gestures and caused
                          // two competing animations.
                          return false;
                        },
                        child: Listener(
                          onPointerUp: (_) {
                            if (_refreshPull.value >= _trigger) _refresh();
                          },
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onHorizontalDragEnd: _handleCitySwipe,
                            child: CustomScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(
                      decelerationRate: ScrollDecelerationRate.normal,
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _CurrentWeatherHero(
                          current: snapshot.current,
                          location: ref.watch(selectedLocationProvider),
                          cachedAt: snapshot.cachedAt,
                          collapseProgress: _heroCollapse,
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 28 : 20,
                          14,
                          wide ? 28 : 20,
                          112,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                      // Keep every active or upcoming weather warning
                      // immediately below the current-weather hero.
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 90),
                        child: _WeatherWarningLine(
                          items: hourly,
                          current: snapshot.current,
                        ),
                      ),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 100),
                        child: _WeatherAlertStrip(
                          items: hourly,
                          current: snapshot.current,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 105),
                        child: _RainTimelineCard(items: hourly),
                      ),
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 112),
                        child: _WeatherCard(title: null, enablePopup: false, child: OutdoorWindowCard(hours: hourly)),
                      ),
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 118),
                        child: _WeatherCard(title: null, enablePopup: false, child: ConditionsGrid(current: snapshot.current)),
                      ),
                      const SizedBox(height: 18),
                      if (wide) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _EntranceMotion(
                                delay: const Duration(milliseconds: 115),
                                child: _HourlyCard(items: hourly),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _EntranceMotion(
                                delay: const Duration(milliseconds: 120),
                                child: _DailyCard(
                                  items: snapshot.daily,
                                  currentIsDay: snapshot.current.isDay,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        _EntranceMotion(
                          delay: const Duration(milliseconds: 115),
                          child: _HourlyCard(items: hourly),
                        ),
                        const SizedBox(height: 18),
                        _EntranceMotion(
                          delay: const Duration(milliseconds: 120),
                          child: _DailyCard(
                            items: snapshot.daily,
                            currentIsDay: snapshot.current.isDay,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 108),
                        child: AirQualityCard(
                          airQuality: snapshot.airQuality,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 110),
                        child: RadarEntryCard(
                          location: ref.watch(selectedLocationProvider),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (snapshot.daily.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _EntranceMotion(
                          delay: const Duration(milliseconds: 120),
                          child: _DayNightCycleCard(
                            current: snapshot.current,
                            day: snapshot.daily.first,
                            days: snapshot.daily,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),

                          ]),
                        ),
                      ),
                    ],
                  ),
                          ),
                          ), // closes Listener
                      ), // closes NotificationListener
                      _FloatingWeatherBar(
                        current: snapshot.current,
                        progress: _heroCollapse,
                        refreshPull: _refreshPull,
                        weatherScene: IgnorePointer(
                          child: RepaintBoundary(
                            child: Opacity(
                              // Keep the animated scene atmospheric so it
                              // doesn't compete with the transparent hero text.
                              opacity: isDark ? 0.48 : 0.58,
                              child: _WeatherScene(
                                weatherCode: snapshot.current.weatherCode,
                                isDay: snapshot.current.isDay,
                                windSpeed: snapshot.current.windSpeed,
                                windDirection: snapshot.current.value('wind_direction_10m'),
                                isDark: isDark,
                              ),
                            ),
                          ),
                        ),
                        onTap: _scrollToTop,
                      ),
                      _PullIndicator(
                        pull: _refreshPull,
                        refreshing: _refreshing,
                        trigger: _trigger,
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 16,
                        child: Center(
                          child: DetailsButton(
                            current: snapshot.current,
                            nextHour: hourly.length > 1 ? hourly[1] : null,
                            day: snapshot.daily.isEmpty ? null : snapshot.daily.first,
                            formatTemp: (value) => formatTemperature(context, value),
                          ),
                        ),
                      ),
                    ],
                  ),

              ),
              ),
            ),
          ),
        ),
      ),
      ),
      ),
    );
  }
}

class _PullIndicator extends StatelessWidget {
  const _PullIndicator({
    required this.pull,
    required this.refreshing,
    required this.trigger,
  });

  final ValueListenable<double> pull;
  final bool refreshing;
  final double trigger;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 52,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: ValueListenableBuilder<double>(
            valueListenable: pull,
            builder: (context, value, _) {
              final amount = refreshing
                  ? 1.0
                  : (value / trigger).clamp(0.0, 1.0).toDouble();
              if (amount == 0) return const SizedBox.shrink();
              return Opacity(
                opacity: amount,
                child: Transform.scale(
                  scale: 0.6 + 0.4 * amount,
                  child: LoadingIndicator.contained(
                    value: refreshing ? null : amount,
                    semanticsLabel: 'Refreshing weather',
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WeatherInitialLoading extends StatelessWidget {
  const _WeatherInitialLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: LoadingIndicator(semanticsLabel: 'Loading weather'),
    );
  }
}

class _EntranceMotion extends StatefulWidget {
  const _EntranceMotion({required this.child, required this.delay});

  final Widget child;
  final Duration delay;

  @override
  State<_EntranceMotion> createState() => _EntranceMotionState();
}

class _EntranceMotionState extends State<_EntranceMotion> {
  @override
  Widget build(BuildContext context) => widget.child;
}

BoxDecoration _headerGlassDecoration(
  BuildContext context, {
  required Color weatherTint,
  bool circular = false,
}) {
  final colors = Theme.of(context).colorScheme;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: colors.primaryContainer,
    shape: circular ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: circular ? null : BorderRadius.circular(24),
    border: Border.all(
      color: Color.lerp(colors.onSurface, weatherTint, 0.42)!
          .withValues(alpha: dark ? 0.20 : 0.16),
      width: 0.8,
    ),
  );
}

class _HeaderGlassSurface extends StatelessWidget {
  const _HeaderGlassSurface({
    required this.child,
    required this.weatherTint,
  });

  final Widget child;
  final Color weatherTint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _headerGlassDecoration(
        context,
        weatherTint: weatherTint,
        circular: true,
      ),
      child: child,
    );
  }
}

class _HeaderGlassPill extends StatelessWidget {
  const _HeaderGlassPill({
    required this.child,
    required this.weatherTint,
  });

  final Widget child;
  final Color weatherTint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _headerGlassDecoration(
        context,
        weatherTint: weatherTint,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        child: child,
      ),
    );
  }
}

class _LocationNameLabel extends StatelessWidget {
  const _LocationNameLabel({
    required this.name,
    required this.style,
  });

  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: [
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.18),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      child: Text(
        name,
        key: ValueKey(name),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}

class _LocationHeader extends ConsumerStatefulWidget {
  const _LocationHeader({required this.location, required this.current});

  final WeatherLocation location;
  final CurrentWeather current;

  @override
  ConsumerState<_LocationHeader> createState() => _LocationHeaderState();
}

class _LocationHeaderState extends ConsumerState<_LocationHeader>
    with SingleTickerProviderStateMixin {
  final GlobalKey _searchButtonKey = GlobalKey();
  late final AnimationController _menuEntrance;
  bool _searchPopupOpen = false;
  bool _menuOpen = false;
  bool _isLocating = false;

  Alignment _searchOriginAlignment() {
    final renderObject =
        _searchButtonKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return Alignment.topRight;
    }
    final center = renderObject.localToGlobal(
      renderObject.size.center(Offset.zero),
    );
    final size = MediaQuery.sizeOf(context);
    return Alignment(
      (center.dx / size.width * 2 - 1).clamp(-1.0, 1.0).toDouble(),
      (center.dy / size.height * 2 - 1).clamp(-1.0, 1.0).toDouble(),
    );
  }

  @override
  void initState() {
    super.initState();
    _menuEntrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
  }

  @override
  void dispose() {
    _menuEntrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final colors = Theme.of(context).colorScheme;
    final weatherPalette = _weatherPalette(
      widget.current.weatherCode,
      widget.current.isDay,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locationInk = Color.lerp(
      colors.onSurface,
      isDark ? weatherPalette.glow : weatherPalette.deep,
      isDark ? 0.34 : 0.48,
    )!.withValues(alpha: 0.92);
    final isSaved = ref.watch(savedLocationsProvider.notifier).contains(location);
    final savedLocations = ref.watch(savedLocationsProvider);

    return SizedBox(
      height: 48,
      child: Row(
        children: [
          _HeaderGlassSurface(
            weatherTint: isDark ? weatherPalette.deep : weatherPalette.primary,
            child: MenuAnchor(
              alignmentOffset: const Offset(0, 9),
              onOpen: () {
                if (mounted) setState(() => _menuOpen = true);
                if (MediaQuery.of(context).disableAnimations) {
                  _menuEntrance.value = 1;
                } else {
                  _menuEntrance.forward(from: 0);
                }
              },
              onClose: () {
                _menuEntrance.value = 0;
                if (mounted) setState(() => _menuOpen = false);
              },
              style: MenuStyle(
                backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerHigh),
                elevation: const WidgetStatePropertyAll(14),
                shadowColor: WidgetStatePropertyAll(Colors.black.withValues(alpha: 0.20)),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.24), width: 0.7),
                  ),
                ),
              ),
              builder: (context, controller, child) => IconButton(
                tooltip: 'Menu',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: colors.onSurface,
                  fixedSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 230),
                  reverseDuration: const Duration(milliseconds: 190),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => RotationTransition(
                    turns: Tween<double>(begin: -0.10, end: 0).animate(animation),
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: Icon(
                    _menuOpen ? Icons.close_rounded : Icons.menu_rounded,
                    key: ValueKey<bool>(_menuOpen),
                    size: 22,
                  ),
                ),
              ),
              menuChildren: [
                if (savedLocations.isEmpty)
                  _MenuEntrance(
                    animation: _menuEntrance,
                    start: 0,
                    child: MenuItemButton(
                      onPressed: null,
                      child: Text('No saved places yet', style: TextStyle(color: colors.onSurfaceVariant)),
                    ),
                  )
                else
                  for (var i = 0; i < savedLocations.length; i++)
                    _MenuEntrance(
                      animation: _menuEntrance,
                      start: i * 0.055,
                      child: MenuItemButton(
                        leadingIcon: const Icon(Icons.place_outlined, size: 18),
                        onPressed: () {
                          final city = savedLocations[i];
                          AppHaptics.selection();
                          ref.read(usesCurrentLocationProvider.notifier).state = false;
                          ref.read(selectedLocationProvider.notifier).state = city;
                        },
                        child: Text(savedLocations[i].name),
                      ),
                    ),
                _MenuEntrance(
                  animation: _menuEntrance,
                  start: savedLocations.length * 0.055,
                  child: const Divider(height: 8),
                ),
                _MenuEntrance(
                  animation: _menuEntrance,
                  start: (savedLocations.length + 1) * 0.055,
                  child: MenuItemButton(
                    leadingIcon: const Icon(Icons.my_location_rounded, size: 18),
                    onPressed: () {
                      AppHaptics.mediumImpact();
                      _useCurrentLocation(context, ref);
                    },
                    child: const Text('Use current location'),
                  ),
                ),
                _MenuEntrance(
                  animation: _menuEntrance,
                  start: (savedLocations.length + 2) * 0.055,
                  child: MenuItemButton(
                    leadingIcon: Icon(isSaved ? Icons.bookmark_remove_rounded : Icons.bookmark_add_outlined, size: 18),
                    onPressed: () {
                      AppHaptics.heavyImpact();
                      ref.read(savedLocationsProvider.notifier).toggle(location);
                    },
                    child: Text(isSaved ? 'Remove saved place' : 'Save this place'),
                  ),
                ),
                _MenuEntrance(
                  animation: _menuEntrance,
                  start: (savedLocations.length + 3) * 0.055,
                  child: const Divider(height: 8),
                ),
                _MenuEntrance(
                  animation: _menuEntrance,
                  start: (savedLocations.length + 4) * 0.055,
                  child: MenuItemButton(
                    leadingIcon: const Icon(Icons.tune_rounded, size: 18),
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const _BlurredSheet(child: _SettingsSheet()),
                    ),
                    child: const Text('Settings'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Center(
              child: savedLocations.length > 1
                  ? PopupMenuButton<WeatherLocation>(
                      tooltip: 'Switch city',
                      elevation: 16,
                      color: colors.surfaceContainerHigh,
                      surfaceTintColor: Colors.transparent,
                      shadowColor: Colors.black.withValues(alpha: 0.22),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                        side: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.34),
                          width: 0.7,
                        ),
                      ),
                      menuPadding: const EdgeInsets.symmetric(vertical: 8),
                      onSelected: (selection) {
                        ref.read(usesCurrentLocationProvider.notifier).state = false;
                        ref.read(selectedLocationProvider.notifier).state = selection;
                      },
                      itemBuilder: (context) => [
                        for (final city in savedLocations)
                          PopupMenuItem<WeatherLocation>(
                            value: city,
                            child: Row(
                              children: [
                                Icon(
                                  city.latitude == location.latitude &&
                                          city.longitude == location.longitude
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.place_outlined,
                                  size: 18,
                                  color: city.latitude == location.latitude &&
                                          city.longitude == location.longitude
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Text(city.name)),
                                if (city.admin1 != null && city.admin1!.isNotEmpty)
                                  Text(
                                    city.admin1!,
                                    style: TextStyle(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                      child: _HeaderGlassPill(
                        weatherTint: isDark ? weatherPalette.deep : weatherPalette.primary,
                        child: SizedBox(
                          height: 48,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _isLocating
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: Center(
                                        child: LoadingIndicator(semanticsLabel: 'Locating'),
                                      ),
                                    )
                                  : Icon(
                                      Icons.location_on_rounded,
                                      size: 15,
                                      color: locationInk,
                                    ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: _LocationNameLabel(
                                  name: location.name,
                                  style: TextStyle(
                                    color: locationInk,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Icon(Icons.expand_more_rounded, size: 18, color: colors.onSurfaceVariant),
                            ],
                          ),
                        ),
                      ),
                    )
                  : _HeaderGlassPill(
                      weatherTint: isDark ? weatherPalette.deep : weatherPalette.primary,
                      child: SizedBox(
                        height: 48,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _isLocating
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: LoadingIndicator(
                                      semanticsLabel: 'Locating',
                                    ),
                                  )
                                : Icon(
                                    Icons.location_on_rounded,
                                    size: 15,
                                    color: locationInk,
                                  ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: _LocationNameLabel(
                                name: location.name,
                                style: TextStyle(
                                  color: locationInk,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          _HeaderGlassSurface(
            weatherTint: isDark ? weatherPalette.deep : weatherPalette.primary,
            child: IconButton(
              key: _searchButtonKey,
              tooltip: 'Search city',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              style: IconButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: colors.onSurface,
                fixedSize: const Size(48, 48),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onPressed: () {
                if (_searchPopupOpen) {
                  Navigator.of(context).maybePop();
                  return;
                }
                setState(() => _searchPopupOpen = true);
                final origin = _searchOriginAlignment();
                showGeneralDialog<void>(
                context: context,
                barrierDismissible: true,
                barrierLabel: 'Close city search',
                barrierColor: Colors.black.withValues(alpha: 0.32),
                transitionDuration: MediaQuery.of(context).disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 340),
                pageBuilder: (dialogContext, animation, secondaryAnimation) {
                  final keyboardInset = MediaQuery.viewInsetsOf(dialogContext).bottom;
                  // AnimatedPadding already reserves the keyboard area.
                  // Subtracting it here as well collapses the sheet twice
                  // when the keyboard opens, leaving a large empty surface.
                  final availableHeight =
                      MediaQuery.sizeOf(dialogContext).height - 24;
                  return SafeArea(
                    child: AnimatedPadding(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.only(bottom: keyboardInset),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 620,
                            maxHeight: availableHeight.clamp(180.0, 900.0),
                          ),
                          child: const _BlurredSheet(child: _CitySearchSheet()),
                        ),
                      ),
                    ),
                  );
                },
                transitionBuilder: (context, animation, secondaryAnimation, child) {
                  if (MediaQuery.of(context).disableAnimations) return child;
                  final curved = CurvedAnimation(
                    parent: animation,
                    curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                    reverseCurve: const Cubic(0.4, 0.0, 1.0, 1.0),
                  );
                  return FadeTransition(
                    opacity: curved,
                    child: ScaleTransition(
                      // The full-screen route scales out from the actual
                      // search control, making the sheet feel connected to it.
                      alignment: origin,
                      scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
                      child: child,
                    ),
                  );
                },
              ).whenComplete(() {
                if (mounted) setState(() => _searchPopupOpen = false);
              });
              },
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 230),
                reverseDuration: const Duration(milliseconds: 190),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => RotationTransition(
                  turns: Tween<double>(begin: -0.10, end: 0).animate(animation),
                  child: ScaleTransition(scale: animation, child: child),
                ),
                child: Icon(
                  _searchPopupOpen ? Icons.close_rounded : Icons.search_rounded,
                  key: ValueKey<bool>(_searchPopupOpen),
                  size: 22,
                ),
              ),
            ),
          ),

        ],
      ),
    );
  }

  Future<void> _useCurrentLocation(BuildContext context, WidgetRef ref) async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('Turn on location services and try again.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Location permission is blocked. Enable it in app settings.'),
            action: SnackBarAction(
              label: 'App settings',
              onPressed: () => Geolocator.openAppSettings(),
            ),
          ),
        );
        return;
      }
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission was not granted.');
      }
      final location = await _resolveDeviceLocation();
      if (!context.mounted) return;
      ref.read(usesCurrentLocationProvider.notifier).state = true;
      ref.read(selectedLocationProvider.notifier).state = location;
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }
}


class _MenuEntrance extends StatelessWidget {
  const _MenuEntrance({
    required this.child,
    required this.animation,
    required this.start,
  });

  final Widget child;
  final Animation<double> animation;
  final double start;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final begin = start.clamp(0.0, 0.72);
    final end = (begin + 0.28).clamp(begin + 0.01, 1.0);
    final entrance = CurvedAnimation(
      parent: animation,
      curve: Interval(begin, end, curve: Curves.easeOutBack),
    );
    final fade = CurvedAnimation(
      parent: animation,
      curve: Interval(begin, end, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.12),
          end: Offset.zero,
        ).animate(entrance),
        child: ScaleTransition(
          alignment: Alignment.topLeft,
          scale: Tween<double>(begin: 0.88, end: 1).animate(entrance),
          child: child,
        ),
      ),
    );
  }
}

class _SettingsGlassPanel extends StatelessWidget {
  const _SettingsGlassPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.outlineVariant, width: 0.8),
      ),
      child: child,
    );
  }
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Settings', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w400))),
              ],
            ),
            const SizedBox(height: 22),
            _SettingsGlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('APPEARANCE', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w400, letterSpacing: 1.1)),
                  const SizedBox(height: 6),
                  Text('Choose light, dark, or follow your device setting.', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_rounded)),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_rounded)),
                        ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_rounded)),
                      ],
                      selected: {ref.watch(themeModeProvider)},
                      onSelectionChanged: (value) {
                        AppHaptics.selection();
                        ref.read(themeModeProvider.notifier).setMode(value.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _SettingsGlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('UNIT SYSTEM', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w400, letterSpacing: 1.1)),
                  const SizedBox(height: 6),
                  Text('Choose how weather measurements are displayed.', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<WeatherUnitSystem>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: WeatherUnitSystem.metric, label: Text('Metric'), icon: Icon(Icons.straighten_rounded)),
                        ButtonSegment(value: WeatherUnitSystem.imperial, label: Text('Imperial'), icon: Icon(Icons.swap_horiz_rounded)),
                      ],
                      selected: {ref.watch(weatherUnitSystemProvider)},
                      onSelectionChanged: (value) {
                        AppHaptics.selection();
                        ref.read(weatherUnitSystemProvider.notifier).setSystem(value.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(ref.watch(weatherUnitSystemProvider) == WeatherUnitSystem.metric ? '°C · km/h · mm · hPa · km' : '°F · mph · in · inHg · mi',
                    style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11)),
                  const SizedBox(height: 16),
                  const Text('Vibration'),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ValueListenableBuilder<HapticStrength>(
                      valueListenable: AppHaptics.strength,
                      builder: (context, value, _) => SegmentedButton<HapticStrength>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: HapticStrength.off, label: Text('Off')),
                          ButtonSegment(value: HapticStrength.normal, label: Text('Normal')),
                          ButtonSegment(value: HapticStrength.strong, label: Text('Strong')),
                        ],
                        selected: {value},
                        onSelectionChanged: (values) {
                          AppHaptics.setStrength(values.first);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CitySearchSheet extends ConsumerStatefulWidget {
  const _CitySearchSheet();

  @override
  ConsumerState<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends ConsumerState<_CitySearchSheet> {
  final _controller = TextEditingController();
  final _service = GeocodingService();
  List<WeatherLocation> _results = [];
  bool _loading = false;
  String? _error;
  int _searchGeneration = 0;

  Future<void> _search(String query) async {
    final generation = ++_searchGeneration;
    if (query.trim().length < 2) {
      setState(() {
        _results = [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _results = [];
      _error = null;
    });
    try {
      // Debounce city lookup and ignore stale responses from earlier queries.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted || generation != _searchGeneration) return;
      final results = await _service.searchCities(query);
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _loading = false;
        _error = 'Could not search cities. Check your connection and try again.';
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final colors = Theme.of(context).colorScheme;
    final resultHeight =
        (MediaQuery.sizeOf(context).height - bottom - 300)
            .clamp(100.0, 300.0)
            .toDouble();
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: colors.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w400,
                letterSpacing: 0,
              ),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search, color: colors.onSurfaceVariant),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _controller.clear();
                          _search('');
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: colors.surfaceContainerHighest,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              onChanged: (value) {
                setState(() {});
                _search(value);
              },
            ),
            const SizedBox(height: 12),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _loading
                  ? const SizedBox(
                      key: ValueKey('city-search-loading'),
                      width: double.infinity,
                      height: 72,
                      child: Center(child: LoadingIndicator(semanticsLabel: 'Searching locations')),
                    )
                  : _error != null
                      ? SizedBox(
                          key: const ValueKey('city-search-error'),
                          width: double.infinity,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_error!, style: TextStyle(color: colors.error)),
                              TextButton(
                                onPressed: () => _search(_controller.text),
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        )
                      : _results.isNotEmpty
                          ? SizedBox(
                              key: ValueKey('city-search-results-${_controller.text}'),
                              height: resultHeight,
                              child: Material(
                                color: Colors.transparent,
                                child: ListView.builder(
                                  padding: EdgeInsets.zero,
                                  itemCount: _results.length,
                                  itemBuilder: (context, index) {
                                    final city = _results[index];
                                    return ListTile(
                                      tileColor: Colors.transparent,
                                      selectedTileColor: Colors.transparent,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.location_city, color: colors.onSurfaceVariant),
                                      title: Text(
                                        city.name,
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          color: colors.onSurface,
                                          fontSize: 15,
                                          letterSpacing: 0,
                                        ),
                                      ),
                                      subtitle: Text(
                                        city.subtitle,
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: colors.onSurfaceVariant,
                                          fontSize: 13,
                                          letterSpacing: 0,
                                        ),
                                      ),
                                      onTap: () {
                                        ref.read(usesCurrentLocationProvider.notifier).state = false;
                                        ref.read(selectedLocationProvider.notifier).state = city;
                                        Navigator.pop(context);
                                      },
                                    );
                                  },
                                ),
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('city-search-idle')),
            ),
          ],
          ),
        ),
      ),
    );
  }
}



class _DayNightCycleCard extends StatefulWidget {
  const _DayNightCycleCard({required this.current, required this.day, required this.days});
  final CurrentWeather current;
  final DayForecast? day;
  final List<DayForecast> days;
  @override
  State<_DayNightCycleCard> createState() => _DayNightCycleCardState();
}

class _DayNightCycleCardState extends State<_DayNightCycleCard> {
  late final PageController _pageController;
  int _page = 0;
  @override
  void initState() { super.initState(); _pageController = PageController(); }
  @override
  void dispose() { _pageController.dispose(); super.dispose(); }

  void _selectPage(int page) {
    if (page == _page) return;
    AppHaptics.selection();
    _pageController.animateToPage(page,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeInOutCubicEmphasized);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final time = widget.current.time;
    final referenceNewMoon = DateTime.utc(2000, 1, 6, 18, 14);
    const synodicMonthDays = 29.530588853;
    final age = ((time.toUtc().difference(referenceNewMoon).inMilliseconds /
      Duration.millisecondsPerDay) % synodicMonthDays + synodicMonthDays) % synodicMonthDays;
    final cycle = age / synodicMonthDays;
    final illumination = (1 - math.cos(2 * math.pi * cycle)) / 2;
    final waxing = age < synodicMonthDays / 2;
    final phase = age < 1.85 ? 'New moon' : age < 5.54 ? 'Waxing crescent'
      : age < 9.23 ? 'First quarter' : age < 12.92 ? 'Waxing gibbous'
      : age < 16.61 ? 'Full moon' : age < 20.30 ? 'Waning gibbous'
      : age < 23.99 ? 'Last quarter' : age < 27.68 ? 'Waning crescent' : 'New moon';
    final sunrise = widget.day?.sunrise == null ? null : DateTime.tryParse(widget.day!.sunrise!);
    final sunset = widget.day?.sunset == null ? null : DateTime.tryParse(widget.day!.sunset!);
    final valid = sunrise != null && sunset != null && sunset.isAfter(sunrise);
    final progress = valid ? (time.difference(sunrise).inSeconds /
      sunset.difference(sunrise).inSeconds).clamp(0.0, 1.0).toDouble() : 0.5;
    final uv = widget.current.values['uv_index'];
    final uvLabel = uv == null ? 'Unavailable' : uv < 3 ? 'Low' : uv < 6 ? 'Moderate'
      : uv < 8 ? 'High' : uv < 11 ? 'Very high' : 'Extreme';
    final tag = 'sun-moon-${time.year}-${time.month}-${time.day}';

    return _OpenSource(
      builder: (tapContext) => Hero(
        tag: tag,
        createRectTween: (begin, end) => MaterialRectArcTween(begin: begin, end: end),
        child: _ForecastTapFeedback(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _showForecastPopup(tapContext,
            _SunMoonDetailsSheet(current: widget.current, day: widget.day,
              isMoon: _page == 1, phase: phase, age: age,
              illumination: illumination, waxing: waxing, uvLabel: uvLabel,
              days: widget.days),
            heroTag: tag),
          child: _WeatherCard(
            enablePopup: false,
            title: _page == 1 ? 'MOON PHASE' : 'SUN POSITION',
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Sun'), icon: Icon(Icons.wb_sunny_rounded)),
                    ButtonSegment(value: 1, label: Text('Moon'), icon: Icon(Icons.nightlight_round)),
                  ],
                  selected: {_page},
                  onSelectionChanged: (value) => _selectPage(value.first),
                ),
                const Spacer(),
                Text('TAP FOR DETAILS', style: TextStyle(
                  color: colors.onSurfaceVariant, fontSize: 8, letterSpacing: 0.8)),
              ]),
              const SizedBox(height: 10),
              SizedBox(height: 140, child: PageView(
                controller: _pageController,
                onPageChanged: (page) {
                  if (page != _page) AppHaptics.selection();
                  setState(() => _page = page);
                },
                children: [
                  Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox(height: 96, width: double.infinity,
                      child: _AnimatedSunArc(progress: progress,
                        trackColor: colors.outlineVariant.withValues(alpha: 0.72),
                        sunColor: const Color(0xFFCBA062),
                        glowColor: const Color(0xFFCBA062).withValues(alpha: 0.12))),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(sunrise == null ? 'Sunrise —' : DateFormat('h:mm a').format(sunrise),
                        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10)),
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(uv?.toStringAsFixed(1) ?? '—',
                          style: TextStyle(color: colors.onSurface, fontSize: 13)),
                        Text('UV $uvLabel', style: TextStyle(
                          color: colors.onSurfaceVariant, fontSize: 9))]),
                      Text(sunset == null ? 'Sunset —' : DateFormat('h:mm a').format(sunset),
                        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10)),
                    ]),
                  ]),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox(width: 82, height: 82, child: _AnimatedMoonDisc(illumination: illumination,
                      waxing: waxing, shadowColor: colors.surfaceContainerHighest,
                      lightColor: const Color(0xFFF4E9C9))),
                    const SizedBox(width: 18),
                    Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(phase, style: TextStyle(color: colors.onSurface, fontSize: 17)),
                        const SizedBox(height: 5),
                        Text('${(illumination * 100).round()}% illuminated',
                          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12)),
                        Text('${waxing ? 'Waxing' : 'Waning'} · Day ${age.floor() + 1}',
                          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10)),
                      ])),
                    Icon(Icons.chevron_left_rounded, color: colors.onSurfaceVariant, size: 22),
                  ]),
                ],
              )),
              const SizedBox(height: 5),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var page = 0; page < 2; page++)
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(onTap: () => _selectPage(page),
                      borderRadius: BorderRadius.circular(8),
                      child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                        width: _page == page ? 14 : 5, height: 5,
                        decoration: BoxDecoration(color: _page == page ? colors.primary
                          : colors.onSurfaceVariant.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(8))))),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SunMoonDetailsSheet extends StatelessWidget {
  const _SunMoonDetailsSheet({required this.current, required this.day, required this.isMoon,
    required this.phase, required this.age, required this.illumination,
    required this.waxing, required this.uvLabel, required this.days});
  final CurrentWeather current;
  final DayForecast? day;
  final bool isMoon;
  final String phase;
  final double age;
  final double illumination;
  final bool waxing;
  final String uvLabel;
  final List<DayForecast> days;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    DateTime? parse(String? value) => value == null ? null : DateTime.tryParse(value);
    final sunrise = parse(day?.sunrise);
    final sunset = parse(day?.sunset);
    final daylight = sunrise != null && sunset != null && sunset.isAfter(sunrise)
      ? sunset.difference(sunrise) : null;
    final noon = daylight == null ? null : sunrise!.add(daylight ~/ 2);
    final phaseMarks = <(double, String)>[(7.3826, 'First quarter'), (14.7653, 'Full moon'), (22.1479, 'Last quarter'), (29.5306, 'New moon')];
    final nextPhase = phaseMarks.firstWhere((mark) => mark.$1 > age,
      orElse: () => (29.5306 + 7.3826, 'First quarter'));
    final daysToNextPhase = nextPhase.$1 > 29.5306
      ? nextPhase.$1 - age : nextPhase.$1 - age;
    final metrics = isMoon
      ? <(String, String, IconData)>[
          ('Illumination', '${(illumination * 100).round()}%', Icons.brightness_5_rounded),
          ('Lunar age', '${age.toStringAsFixed(1)} days', Icons.timelapse_rounded),
          ('Cycle progress', '${(age / 29.530588853 * 100).round()}%', Icons.autorenew_rounded),
          ('Direction', waxing ? 'Waxing' : 'Waning', Icons.trending_up_rounded),
          ('Next major phase', nextPhase.$2, Icons.event_rounded),
          ('Days to next phase', '${daysToNextPhase.toStringAsFixed(1)} days', Icons.hourglass_bottom_rounded),
          ('Lunar cycle', '29.53 days', Icons.autorenew_rounded),
          ('Visible disc', '${(illumination * 100).round()}%', Icons.circle_rounded),
        ]
      : <(String, String, IconData)>[
          ('UV right now', current.values['uv_index']?.toStringAsFixed(1) ?? '—', Icons.wb_sunny_rounded),
          ('UV category', uvLabel, Icons.shield_moon_rounded),
          ('Peak UV', day?.values['uv_index_max']?.toStringAsFixed(1) ?? '—', Icons.wb_twilight_rounded),
          ('Daylight', daylight == null ? '—' : '${daylight.inHours}h ${daylight.inMinutes.remainder(60)}m', Icons.schedule_rounded),
        ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _ForecastDetailHeading(eyebrow: isMoon ? 'LUNAR DETAILS' : 'SOLAR DETAILS',
        title: isMoon ? phase : 'The sun today',
        subtitle: isMoon ? '${waxing ? 'Waxing' : 'Waning'} · ${(illumination * 100).round()}% illuminated'
          : 'Sunrise, sunset, daylight and ultraviolet levels'),
      const SizedBox(height: 20),
      _ForecastHeroPanel(child: Column(children: [
        if (isMoon)
          SizedBox(height: 150, child: Center(child: _AnimatedMoonDisc(size: 132,
            illumination: illumination, waxing: waxing,
            shadowColor: colors.surfaceContainerHighest, lightColor: const Color(0xFFF4E9C9))))
        else
          SizedBox(
            width: double.infinity,
            height: 150,
            child: _AnimatedSunArc(
              progress: daylight == null
                  ? 0.5
                  : (current.time.difference(sunrise!).inSeconds /
                          daylight.inSeconds)
                      .clamp(0.0, 1.0)
                      .toDouble(),
              trackColor: colors.outlineVariant.withValues(alpha: 0.72),
              sunColor: const Color(0xFFCBA062),
              glowColor: const Color(0xFFCBA062).withValues(alpha: 0.14),
            ),
          ),
        if (!isMoon) ...[
          Row(children: [
            Expanded(child: _SunTimeTile(label: 'Sunrise', time: sunrise ?? current.time, icon: Icons.wb_twilight_rounded)),
            Expanded(child: _SunTimeTile(label: 'Sunset', time: sunset ?? current.time, icon: Icons.nights_stay_outlined)),
          ]),
          if (noon != null) ...[const SizedBox(height: 14),
            _SunTimeTile(label: 'Solar noon', time: noon, icon: Icons.wb_sunny_rounded)],
          const SizedBox(height: 14),
          _SunTimeTile(label: 'Day length', time: current.time,
            icon: Icons.light_mode_rounded, trailing: daylight == null
              ? 'Unavailable' : '${daylight.inHours}h ${daylight.inMinutes.remainder(60)}m'),
        ],
      ])),
      const SizedBox(height: 22),
      _ForecastSectionLabel(label: isMoon ? 'MOON AT A GLANCE' : 'SUN AT A GLANCE'),
      const SizedBox(height: 11),
      _ForecastMetricGrid(metrics: metrics),
      if (!isMoon) ...[
        const SizedBox(height: 22),
        _ForecastSectionLabel(label: 'UV INDEX · NEXT 7 DAYS'),
        const SizedBox(height: 7),
        Text('Daily peak UV forecast', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11)),
        const SizedBox(height: 12),
        _UvWeekChart(days: days.take(7).toList(growable: false)),
      ],
      if (isMoon) ...[
        const SizedBox(height: 20),
        Text('Lunar phase is estimated from the current date and the average 29.53-day synodic cycle.',
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12, height: 1.5)),
      ],
    ]);
  }
}


class _AnimatedSunArc extends StatefulWidget {
  const _AnimatedSunArc({required this.progress, required this.trackColor,
    required this.sunColor, required this.glowColor});
  final double progress;
  final Color trackColor, sunColor, glowColor;
  @override
  State<_AnimatedSunArc> createState() => _AnimatedSunArcState();
}
class _AnimatedSunArcState extends State<_AnimatedSunArc> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => CustomPaint(
      painter: _SunArcPainter(progress: widget.progress, trackColor: widget.trackColor,
        sunColor: widget.sunColor, glowColor: widget.glowColor,
        pulse: 0.5 + 0.5 * math.sin(_controller.value * 2 * math.pi),
        rayRotation: _controller.value * math.pi / 4),
    ),
  );
}

class _AnimatedMoonDisc extends StatefulWidget {
  const _AnimatedMoonDisc({required this.illumination, required this.waxing,
    required this.shadowColor, required this.lightColor, this.size = 82});
  final double illumination;
  final bool waxing;
  final Color shadowColor, lightColor;
  final double size;
  @override
  State<_AnimatedMoonDisc> createState() => _AnimatedMoonDiscState();
}
class _AnimatedMoonDiscState extends State<_AnimatedMoonDisc> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200));
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final pulse = 1 + 0.018 * math.sin(_controller.value * 2 * math.pi);
      return Transform.scale(scale: pulse, child: CustomPaint(
        size: Size.square(widget.size),
        painter: _MoonPhasePainter(illumination: widget.illumination, waxing: widget.waxing,
          shadowColor: widget.shadowColor, lightColor: widget.lightColor,
          glow: 0.72 + 0.28 * math.sin(_controller.value * 2 * math.pi)),
      ));
    },
  );
}

class _UvWeekChart extends StatelessWidget {
  const _UvWeekChart({required this.days});
  final List<DayForecast> days;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (days.isEmpty || days.every((day) => !day.values.containsKey('uv_index_max'))) {
      return Text('7-day UV forecast is unavailable from the current weather source.',
        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12));
    }
    final values = days.map((day) => day.values['uv_index_max']).toList();
    return SizedBox(height: 126, child: Row(crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(days.length, (index) {
        final value = values[index];
        final height = value == null ? 3.0 : (68 * value.clamp(0.0, 11.0) / 11).toDouble();
        final label = value == null ? '—' : value.toStringAsFixed(0);
        final uvColor = value == null ? colors.outlineVariant
          : value < 3 ? const Color(0xFF70A88B)
          : value < 6 ? const Color(0xFFD4B45E)
          : value < 8 ? const Color(0xFFD99153)
          : value < 11 ? const Color(0xFFC96D58) : const Color(0xFF9C5D83);
        return Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            Text(label, style: TextStyle(color: colors.onSurface, fontSize: 10, fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: height),
              duration: const Duration(milliseconds: 650), curve: Curves.easeOutCubic,
              builder: (context, h, _) => Container(height: h, decoration: BoxDecoration(
                color: uvColor, borderRadius: BorderRadius.circular(6)))),
            const SizedBox(height: 7),
            Text(index == 0 ? 'Today' : DateFormat('EE').format(days[index].date),
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9)),
          ]),
        ));
      }),
    ));
  }
}

class _SunArcPainter extends CustomPainter {
  const _SunArcPainter({
    required this.progress,
    required this.trackColor,
    required this.sunColor,
    required this.glowColor,
    this.pulse = 0.0,
    this.rayRotation = 0.0,
  });

  final double progress;
  final double pulse;
  final double rayRotation;
  final Color trackColor;
  final Color sunColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Scale the complete illustration to its available bounds. The expanded
    // sheet is taller than the compact card, so it gets a larger, clearer sun
    // without clipping the halo or rays on narrow screens.
    final scale = (math.min(size.height / 150, size.width / 300))
        .clamp(0.62, 1.0)
        .toDouble();
    final radius = 7.5 * scale;
    final sideInset = math.max(22 * scale, radius + 4 * scale);
    final baseline = size.height - 24 * scale;
    final left = Offset(sideInset, baseline);
    final right = Offset(size.width - sideInset, baseline);
    final control = Offset(size.width / 2, math.max(14 * scale, size.height * 0.10));
    final path = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(control.dx, control.dy, right.dx, right.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * scale
        ..strokeCap = StrokeCap.round,
    );

    final t = progress.clamp(0.0, 1.0);
    final traveled = Path();
    for (var i = 0; i <= 48; i++) {
      final p = i / 48 * t;
      final x = math.pow(1 - p, 2) * left.dx +
          2 * (1 - p) * p * control.dx + math.pow(p, 2) * right.dx;
      final y = math.pow(1 - p, 2) * left.dy +
          2 * (1 - p) * p * control.dy + math.pow(p, 2) * right.dy;
      if (i == 0) {
        traveled.moveTo(x.toDouble(), y.toDouble());
      } else {
        traveled.lineTo(x.toDouble(), y.toDouble());
      }
    }
    canvas.drawPath(
      traveled,
      Paint()
        ..color = sunColor.withValues(alpha: 0.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * scale
        ..strokeCap = StrokeCap.round,
    );

    final x = math.pow(1 - t, 2) * left.dx +
        2 * (1 - t) * t * control.dx + math.pow(t, 2) * right.dx;
    final y = math.pow(1 - t, 2) * left.dy +
        2 * (1 - t) * t * control.dy + math.pow(t, 2) * right.dy;
    final center = Offset(x.toDouble(), y.toDouble());

    // Keep the halo, corona and rotating rays proportionate at both sizes.
    canvas.drawCircle(
      center,
      (17 + pulse * 4) * scale,
      Paint()..color = glowColor.withValues(alpha: 0.55 + pulse * 0.45),
    );
    canvas.drawCircle(
      center,
      12 * scale,
      Paint()
        ..color = sunColor.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );
    final rayPaint = Paint()
      ..color = sunColor.withValues(alpha: 0.88)
      ..strokeWidth = 1.8 * scale
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 + rayRotation;
      final inner = Offset(
        center.dx + math.cos(angle) * 10 * scale,
        center.dy + math.sin(angle) * 10 * scale,
      );
      final outer = Offset(
        center.dx + math.cos(angle) * 15 * scale,
        center.dy + math.sin(angle) * 15 * scale,
      );
      canvas.drawLine(inner, outer, rayPaint);
    }
    canvas.drawCircle(center, radius, Paint()..color = sunColor);
    canvas.drawCircle(
      Offset(center.dx - 2.2 * scale, center.dy - 2.2 * scale),
      2 * scale,
      Paint()..color = Colors.white.withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant _SunArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.sunColor != sunColor ||
      oldDelegate.glowColor != glowColor ||
      oldDelegate.pulse != pulse ||
      oldDelegate.rayRotation != rayRotation;
}


class _WeatherWarningLine extends StatelessWidget {
  const _WeatherWarningLine({required this.items, required this.current});

  final List<HourForecast> items;
  final CurrentWeather current;

  @override
  Widget build(BuildContext context) {
    final storms = items
        .take(24)
        .where((item) => item.weatherCode >= 95)
        .toList();
    final heavyRain = items
        .take(24)
        .where((item) => const {65, 67, 82}.contains(item.weatherCode))
        .toList();
    final storm = storms.isEmpty ? null : storms.first;
    final rain = heavyRain.isEmpty ? null : heavyRain.first;
    final title = storm != null
        ? 'Thunderstorm possible'
        : rain != null
            ? 'Heavy rain possible'
            : current.temperature >= 38
                ? 'Extreme heat conditions'
                : null;
    if (title == null) return const SizedBox.shrink();

    final eventTime = storm?.time ?? rain?.time;
    final detail = eventTime == null
        ? 'Current temperature is ${formatTemperature(context, current.temperature)}'
        : 'Expected around ${DateFormat('h a').format(eventTime)}';
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: colors.tertiary, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$title  ',
                    style: TextStyle(color: colors.onSurface, fontSize: 12, fontWeight: FontWeight.w400),
                  ),
                  TextSpan(
                    text: detail,
                    style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RainTimelineCard extends StatelessWidget {
  const _RainTimelineCard({required this.items});
  final List<HourForecast> items;

  @override
  Widget build(BuildContext context) {
    final next = items.take(12).toList();
    if (next.isEmpty) return const SizedBox.shrink();
    final peak = next.fold<int>(
      0,
      (value, item) => item.precipitationProbability > value
          ? item.precipitationProbability
          : value,
    );
    final rainHours = next.where((item) => item.precipitationProbability >= 30).toList();
    final firstRain = rainHours.isEmpty ? null : rainHours.first;
    return _WeatherCard(
      enablePopup: false,
      title: 'RAIN OUTLOOK · NEXT 12 HOURS',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.water_drop_outlined, color: Theme.of(context).colorScheme.secondary, size: 22),
          const SizedBox(width: 9),
          Expanded(child: Text(
            firstRain == null ? 'No significant rain expected'
                : 'Rain possible from ${DateFormat('h a').format(firstRain.time)}',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w400),
          ),),
          Text(
            '$peak% peak',
            style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontSize: 12, fontWeight: FontWeight.w400),
          ),
        ],),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final item in next)
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: 34 * item.precipitationProbability / 100 + 3,
                  ),
                  duration: MediaQuery.of(context).disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  builder: (context, height, _) => Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondary.withValues(
                        alpha: 0.18 + 0.72 * item.precipitationProbability / 100,
                      ),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                if (next.indexOf(item) % 3 == 0)
                  Text(
                    DateFormat('ha').format(item.time).toLowerCase(),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11),
                  )
                else
                  const SizedBox(height: 13),
              ],),
            ),),
        ],),
      ],),
    );
  }
}


class _WeatherAlertStrip extends StatelessWidget {
  const _WeatherAlertStrip({required this.items, required this.current});

  final List<HourForecast> items;
  final CurrentWeather current;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final upcoming = items
        .where((item) => item.time.isAfter(current.time))
        .take(6)
        .toList(growable: false);
    final next = upcoming.isNotEmpty
        ? upcoming.first
        : (items.isNotEmpty ? items.first : null);
    final hasNextHourChance =
        next?.values.containsKey('precipitation_probability') ?? false;
    final chance = hasNextHourChance
        ? next!.precipitationProbability
        : current.values.containsKey('precipitation_probability')
            ? current.value('precipitation_probability').round()
            : null;
    final laterMax = upcoming.fold<int>(
      chance ?? 0,
      (highest, item) => math.max(highest, item.precipitationProbability),
    );
    final isStorm = current.weatherCode >= 95;
    bool isSnowCode(int code) =>
        (code >= 71 && code <= 77) || code == 85 || code == 86;
    final isSnowNow = isSnowCode(current.weatherCode);
    final snowMax = upcoming
        .where((item) => isSnowCode(item.weatherCode))
        .fold<int>(
          0,
          (highest, item) =>
              math.max(highest, item.precipitationProbability),
        );
    final snowLikely = snowMax >= 30;
    final isWetNow = (current.weatherCode >= 51 &&
            current.weatherCode <= 67) ||
        (current.weatherCode >= 80 && current.weatherCode <= 82);
    final message = isStorm
        ? 'Thunderstorm conditions are active.'
        : isSnowNow
            ? 'Snow is being reported now.'
            : isWetNow
                ? 'Wet conditions are being reported now.'
                : snowLikely
                    ? snowMax >= 60
                        ? 'Snow is likely within the next few hours.'
                        : 'Snow may develop within the next few hours.'
                    : laterMax >= 60
                        ? 'Rain is likely within the next few hours.'
                        : laterMax >= 30
                            ? 'A chance of showers is developing.'
                            : 'No significant precipitation is expected soon.';
    final tint = isStorm || laterMax >= 60
        ? const Color(0xFFE6A34A)
        : colors.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          tint.withValues(alpha: 0.075),
          colors.surface,
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: tint.withValues(alpha: 0.20),
          width: 0.8,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            isStorm
                ? Icons.thunderstorm_rounded
                : (isSnowNow || snowLikely)
                    ? Icons.ac_unit_rounded
                    : Icons.info_outline_rounded,
            size: 18,
            color: tint,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 11,
                height: 1.35,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                chance == null ? '—' : '$chance%',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'PRECIP · 1H',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 8,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.55,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MoonPhasePainter extends CustomPainter {
  const _MoonPhasePainter({
    required this.illumination,
    required this.waxing,
    required this.shadowColor,
    required this.lightColor,
    this.glow = 1.0,
  });

  final double glow;
  final double illumination;
  final bool waxing;
  final Color shadowColor;
  final Color lightColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) / 2 - 5;
    final center = Offset(size.width / 2, size.height / 2);
    final disc = Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(
      center,
      radius + 5,
      Paint()
        ..color = lightColor.withValues(alpha: 0.07 + 0.06 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    // A dark lunar disc underneath the illuminated portion keeps the phase
    // readable against both light and dark weather-card surfaces.
    canvas.drawPath(disc, Paint()..color = shadowColor);
    if (illumination > 0.005) {
      canvas.save();
      if (!waxing) {
        // Mirror the drawing so the left side is lit.
        canvas.translate(center.dx * 2, 0);
        canvas.scale(-1, 1);
      }
      final circle = Rect.fromCircle(center: center, radius: radius);
      final terminator = Rect.fromCenter(
        center: center,
        width: math.max(0.01, 2 * radius * (1 - 2 * illumination).abs()),
        height: 2 * radius,
      );
      final lit = Path()
        ..arcTo(circle, -math.pi / 2, math.pi, false)
        ..arcTo(
          terminator,
          math.pi / 2,
          illumination < 0.5 ? -math.pi : math.pi,
          false,
        )
        ..close();
      canvas.drawPath(lit, Paint()..color = lightColor);
      canvas.restore();
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = lightColor.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15,
    );
  }

  @override
  bool shouldRepaint(covariant _MoonPhasePainter oldDelegate) =>
      oldDelegate.illumination != illumination ||
      oldDelegate.waxing != waxing ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.lightColor != lightColor ||
      oldDelegate.glow != glow;
}

class _RollingTemperatureText extends StatefulWidget {
  const _RollingTemperatureText({
    required this.value,
    required this.style,
    required this.hapticValue,
  });

  final String value;
  final TextStyle style;
  final double hapticValue;

  @override
  State<_RollingTemperatureText> createState() =>
      _RollingTemperatureTextState();
}

class _RollingTemperatureTextState extends State<_RollingTemperatureText> {
  bool _rising = true;

  @override
  void didUpdateWidget(covariant _RollingTemperatureText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hapticValue != widget.hapticValue) {
      _rising = widget.hapticValue > oldWidget.hapticValue;
      AppHaptics.selection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return AnimatedSwitcher(
      duration: still ? Duration.zero : const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        // Warmer rolls upward, cooler rolls downward.
        final incoming = child.key == ValueKey(widget.value);
        final dy = (_rising == incoming) ? 0.22 : -0.22;
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: Offset(0, dy), end: Offset.zero)
                .animate(animation),
            child: child,
          ),
        );
      },
      child: Text(
        widget.value,
        key: ValueKey(widget.value),
        maxLines: 1,
        style: widget.style,
      ),
    );
  }
}

class _FloatingWeatherBar extends StatelessWidget {
  const _FloatingWeatherBar({
    required this.current,
    required this.progress,
    required this.refreshPull,
    required this.weatherScene,
    required this.onTap,
  });

  final CurrentWeather current;
  final ValueListenable<double> progress;
  final ValueListenable<double> refreshPull;
  final Widget weatherScene;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final temperature = formatTemperature(
      context,
      current.temperature,
      withUnit: false,
    ).replaceAll('°', '').trim();
    final digits = RegExp(r'\d').allMatches(temperature).length;
    final negative =
        temperature.startsWith('-') || temperature.startsWith('−');
    final compactSize = (digits <= 1 ? 34.0 : digits == 2 ? 31.0 : 27.0) -
        (negative ? 2.0 : 0.0);
    final screenWidth = math.min(MediaQuery.sizeOf(context).width, 1050.0);
    final statusTop = MediaQuery.paddingOf(context).top;

    return AnimatedBuilder(
      animation: Listenable.merge([progress, refreshPull]),
      builder: (context, _) {
        final colors = Theme.of(context).colorScheme;
        final t = progress.value.clamp(0.0, 1.0).toDouble();
        final settle = Curves.easeInOutCubic.transform(t);
        // The pill appears only in the second half of the collapse.
        final glass = Curves.easeOutCubic.transform(
          ((t - 0.34) / 0.66).clamp(0.0, 1.0).toDouble(),
        );

        final ink = Color.lerp(
          Color.lerp(colors.onSurface, colors.primary, 0.35),
          colors.onPrimaryContainer,
          glass,
        )!;

        final width = ui.lerpDouble(
          screenWidth - 40,
          math.min(screenWidth - 88, 250),
          settle,
        )!;
        final top = ui.lerpDouble(statusTop + 82, statusTop + 8, settle)! +
            refreshPull.value;
        final height = ui.lerpDouble(260, 52, settle)!;
        final radius = BorderRadius.circular(ui.lerpDouble(10, 26, settle)!);

        return Positioned(
          top: top,
          left: (screenWidth - width) / 2,
          width: width,
          height: height,
          child: IgnorePointer(
            ignoring: t < 0.98,
            child: Semantics(
              button: t >= 0.98,
              hint: 'Scroll to top',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                // Paint the shadow outside the clip so it remains visible.
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.10 * glass),
                        blurRadius: 18 * glass,
                        offset: Offset(0, 4 * glass),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(
                        sigmaX: 9 * glass,
                        sigmaY: 9 * glass,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          // A soft weather-tinted glass surface resolves only
                          // as the transparent hero becomes its compact bar.
                          color: Color.lerp(
                            Colors.transparent,
                            Color.alphaBlend(
                              colors.primary.withValues(alpha: 0.18),
                              colors.surface.withValues(alpha: 0.70),
                            ),
                            glass,
                          )!,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: ui.lerpDouble(2, 9, settle)!,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: ui.lerpDouble(0, 8, settle)!,
                                right: ui.lerpDouble(0, 148, settle)!,
                                top: 0,
                                bottom: ui.lerpDouble(58, 0, settle)!,

                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Transform.scale(
                                      scaleX: ui.lerpDouble(0.78, 1.0, settle)!,
                                      scaleY: ui.lerpDouble(1.16, 1.0, settle)!,
                                      child: _RollingTemperatureText(
                                      value: temperature,
                                      hapticValue: current.temperature,
                                      style: TextStyle(
                                        color: ink,
                                        fontFamily: GoogleFonts.manrope().fontFamily,
                                        // Stay hairline while the display first
                                        // contracts; only then gain weight as it
                                        // settles into the compact weather rail.
                                        fontWeight: FontWeight.lerp(
                                          FontWeight.w100,
                                          FontWeight.w600,
                                          Curves.easeInOutCubic.transform(
                                            ((t - 0.34) / 0.66).clamp(0.0, 1.0),
                                          ),
                                        )!,
                                        fontSize: ui.lerpDouble(
                                          190,
                                          ui.lerpDouble(
                                            82,
                                            compactSize,
                                            Curves.easeInOutCubic.transform(
                                              ((t - 0.34) / 0.66).clamp(0.0, 1.0),
                                            ),
                                          )!,
                                          Curves.easeOutCubic.transform(
                                            (t / 0.34).clamp(0.0, 1.0),
                                          ),
                                        )!,
                                        height: 0.82,
                                        letterSpacing: ui.lerpDouble(
                                          -8.5,
                                          -0.6,
                                          Curves.easeOutCubic.transform(
                                            (t / 0.34).clamp(0.0, 1.0),
                                          ),
                                        )!,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: ui.lerpDouble(148, 0, settle)!,
                                top: ui.lerpDouble(194, 10, settle)!,
                                height: 32,
                                child: Align(
                                  alignment: Alignment.lerp(
                                    Alignment.center,
                                    Alignment.centerRight,
                                    settle,
                                  )!,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: ui.lerpDouble(8, 0, settle)!,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        PulsarWeatherIcon(
                                          weatherCode: current.weatherCode,
                                          isDay: current.isDay,
                                          size: ui.lerpDouble(26, 22, settle)!,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            weatherDescription(current.weatherCode),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: ink,
                                              fontSize: ui.lerpDouble(17, 12, settle)!,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Keep animated sun, moon, clouds and
                              // precipitation in the reserved side rail.
                              // The temperature remains completely unobstructed.
                              Positioned(
                                right: 2,
                                top: ui.lerpDouble(52, 1, settle)!,
                                width: ui.lerpDouble(124, 34, settle)!,
                                height: ui.lerpDouble(118, 42, settle)!,
                                child: Opacity(
                                  opacity: (1 - settle) * 0.88,
                                  child: weatherScene,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CurrentWeatherHero extends StatelessWidget {
  const _CurrentWeatherHero({
    required this.current,
    required this.location,
    required this.collapseProgress,
    this.cachedAt,
  });

  final CurrentWeather current;
  final WeatherLocation location;
  final DateTime? cachedAt;
  final ValueListenable<double> collapseProgress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 2, 20, 12),
      child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _LocationHeader(location: location, current: current),
              if (cachedAt != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Saved at ${DateFormat('MMM d · h:mm a').format(cachedAt!.toLocal())}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant.withValues(alpha: 0.82),
                      fontSize: 11,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              const SizedBox(height: 260),
              const SizedBox(height: 12),
          ValueListenableBuilder<double>(
            valueListenable: collapseProgress,
            builder: (context, progress, _) {
              final fade = Curves.easeOutCubic.transform(
                (progress / 0.34).clamp(0.0, 1.0),
              );
              return Opacity(
                opacity: 1 - fade,
                child: Transform.translate(
                  offset: Offset(0, -4 * fade),
                  child: Text(
                    'Feels like ${formatTemperature(context, current.apparentTemperature)}',
                    style: TextStyle(
                      color: colors.onSurface.withValues(alpha: 0.90),
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.25,
                    ),
                  ),
                ),
              );
            },
          ),
            ],
        ),
    );
  }
}

class _WeatherScene extends StatefulWidget {
  const _WeatherScene({
    required this.weatherCode,
    required this.isDay,
    required this.windSpeed,
    required this.windDirection,
    required this.isDark,
  });

  final int weatherCode;
  final bool isDay;
  final double windSpeed;
  final double windDirection;
  final bool isDark;

  @override
  State<_WeatherScene> createState() => _WeatherSceneState();
}

class _WeatherSceneState extends State<_WeatherScene>
    with SingleTickerProviderStateMixin {
  late final RainParticleBridge _rainBridge = RainParticleBridge();
  ui.FragmentShader? _rainShader;

  @override
  void initState() {
    super.initState();
    final preloadedProgram = preloadedWeatherShaderProgram;
    if (preloadedProgram != null) {
      _rainShader = preloadedProgram.fragmentShader();
    } else {
      preloadWeatherShader().then((program) {
        if (!mounted || program == null) return;
        setState(() => _rainShader = program.fragmentShader());
      });
    }
  }

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.of(context).disableAnimations;
    final covered = !(ModalRoute.of(context)?.isCurrent ?? true);
    if (still || covered) {
      _controller.stop();
      if (still) _controller.value = 0.35;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _rainShader?.dispose();
    _rainBridge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _WeatherScenePainter(
            progress: (_controller.value * 5) % 1.0,
            slow: _controller.value,
            rainBridge: _rainBridge,
            rainShader: _rainShader,
            weatherCode: widget.weatherCode,
            isDay: widget.isDay,
            windSpeed: widget.windSpeed,
            windDirection: widget.windDirection,
            isDark: Theme.of(context).brightness == Brightness.dark,
          ),
        ),
      ),
    );
  }
}

class _WeatherScenePainter extends CustomPainter {
  static final List<(double, double)> _ambientParticleSeeds = (() {
    final random = math.Random(11);
    return List<(double, double)>.generate(
      48,
      (_) => (random.nextDouble(), random.nextDouble()),
      growable: false,
    );
  })();

  static final List<Offset> _nightStarPositions = (() {
    final random = math.Random(7);
    return List<Offset>.generate(
      30,
      (_) => Offset(random.nextDouble(), random.nextDouble() * 0.5),
      growable: false,
    );
  })();

  const _WeatherScenePainter({
    required this.progress,
    required this.slow,
    this.rainBridge,
    this.rainShader,
    required this.weatherCode,
    required this.isDay,
    required this.windSpeed,
    required this.windDirection,
    required this.isDark,
  });

  final double progress;
  final double slow;
  final RainParticleBridge? rainBridge;
  final ui.FragmentShader? rainShader;
  final int weatherCode;
  final bool isDay;
  final double windSpeed;
  final double windDirection;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final code = weatherCode;
    if (code < 0 || code > 99) return;
    final isSnow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    final isFreezing = code == 56 || code == 57 || code == 66 || code == 67;
    final isDrizzle = (code >= 51 && code <= 55) || isFreezing;
    final isRain = (code >= 61 && code <= 65) || (code >= 80 && code <= 82);
    final isStorm = code >= 95 && code <= 99;
    final isFog = code == 45 || code == 48;
    final isClear = code == 0 || code == 1;
    final isPartlyCloudy = code == 2;
    final opacity = isDay ? 0.56 : 0.46;
    final scenePalette = _weatherPalette(code, isDay, dark: isDark);
    final paint = Paint()..style = PaintingStyle.fill;
    // The scene lives in a compact side rail now. Scale its fixed-size
    // illustration geometry to the available canvas instead of clipping it.
    final sceneScale = (size.shortestSide / 180).clamp(0.62, 1.0).toDouble();
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(sceneScale);
    canvas.translate(-size.width / 2, -size.height / 2);

    final center = Offset(size.width * 0.55, size.height * 0.22);

    // Add subtle full-scene movement behind the main weather illustration.
    _paintAmbient(canvas, size);
    final shaderRain = _paintShaderRain(canvas, size);

    // One coherent weather illustration: never tile or scatter duplicate
    // suns, moons, or clouds across the background.
    if (isClear) {
      if (isDay) {
        paint.color = scenePalette.primary.withValues(alpha: opacity);
        canvas.drawCircle(
          center,
          39 + 3 * math.sin(progress * math.pi * 2),
          paint,
        );
        // Sparse, slow-moving sand motes add life to clear desert skies
        // without introducing a costly particle system.
        paint.color = const Color(0xFFFFE4B5).withValues(alpha: 0.20);
        for (var i = 0; i < 7; i++) {
          final x = i * size.width * 0.15 +
              math.sin(progress * math.pi * 2 + i) * size.width * 0.03;
          final y = size.height * (0.70 + (i % 3) * 0.045);
          canvas.drawCircle(Offset(x, y), i.isEven ? 1.35 : 0.9, paint);
        }
      } else {
        paint.color = scenePalette.glow.withValues(alpha: opacity * 1.7);
        canvas.drawCircle(center, 23, paint);
        paint.color = const Color(0xFF34445F).withValues(alpha: opacity * 1.8);
        canvas.drawCircle(center + const Offset(11, -8), 21, paint);

        // Seeded positions remain fixed; only their subtle brightness twinkles.
        for (var i = 0; i < _nightStarPositions.length; i++) {
          final normalized = _nightStarPositions[i];
          final star = Offset(
            normalized.dx * size.width,
            normalized.dy * size.height,
          );
          final glow =
              0.5 + 0.5 * math.sin(progress * math.pi * 4 + i);
          paint
            ..style = PaintingStyle.fill
            ..color = (isDark ? Colors.white : const Color(0xFF53657C)).withValues(alpha: (isDark ? 0.2 : 0.16) + (isDark ? 0.5 : 0.22) * glow);
          canvas.drawCircle(star, i % 5 == 0 ? 1.6 : 0.9, paint);
        }
      }
      canvas.restore();
      return;
    }

    if (isFog) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = (isDark ? Colors.white : const Color(0xFF71869A)).withValues(alpha: isDark ? opacity : 0.30);
      final drift = math.sin(progress * math.pi * 2) * 13;
      for (var i = 0; i < 3; i++) {
        final y = size.height * (0.25 + i * 0.13);
        canvas.drawLine(
          Offset(size.width * 0.59 + drift, y),
          Offset(size.width * 0.96 + drift, y),
          paint,
        );
      }
      canvas.restore();
      return;
    }

    final windFactor = (windSpeed / 60).clamp(0.0, 1.0).toDouble();
    // Meteorological direction is where wind comes from, so negate its
    // horizontal component to move the cloud and precipitation downwind.
    final windSideways =
        (-math.sin(windDirection * math.pi / 180) * windFactor).toDouble();
    final drift = (math.sin(progress * math.pi * 2) *
        (18 + (windSpeed / 2.5).clamp(0.0, 24.0))).toDouble();
    final cloudCenter = Offset(
      size.width * 0.55 + drift + windSideways * 8,
      size.height * 0.27,
    );
    final cloud = Path()
      ..moveTo(cloudCenter.dx - 48, cloudCenter.dy + 16)
      ..cubicTo(
        cloudCenter.dx - 65,
        cloudCenter.dy + 16,
        cloudCenter.dx - 66,
        cloudCenter.dy - 8,
        cloudCenter.dx - 49,
        cloudCenter.dy - 13,
      )
      ..cubicTo(
        cloudCenter.dx - 47,
        cloudCenter.dy - 34,
        cloudCenter.dx - 19,
        cloudCenter.dy - 43,
        cloudCenter.dx - 5,
        cloudCenter.dy - 25,
      )
      ..cubicTo(
        cloudCenter.dx + 14,
        cloudCenter.dy - 48,
        cloudCenter.dx + 48,
        cloudCenter.dy - 35,
        cloudCenter.dx + 48,
        cloudCenter.dy - 9,
      )
      ..cubicTo(
        cloudCenter.dx + 73,
        cloudCenter.dy - 5,
        cloudCenter.dx + 69,
        cloudCenter.dy + 19,
        cloudCenter.dx + 47,
        cloudCenter.dy + 19,
      )
      ..lineTo(cloudCenter.dx - 48, cloudCenter.dy + 19)
      ..close();

    if (isPartlyCloudy) {
      final skyBodyCenter = cloudCenter + const Offset(-30, -31);
      if (isDay) {
        paint.color = scenePalette.primary.withValues(alpha: opacity * 1.8);
        canvas.drawCircle(skyBodyCenter, 24, paint);
      } else {
        final crescent = Path()
          ..moveTo(skyBodyCenter.dx + 15, skyBodyCenter.dy - 20)
          ..quadraticBezierTo(
            skyBodyCenter.dx - 13,
            skyBodyCenter.dy - 20,
            skyBodyCenter.dx - 15,
            skyBodyCenter.dy + 3,
          )
          ..quadraticBezierTo(
            skyBodyCenter.dx - 11,
            skyBodyCenter.dy + 25,
            skyBodyCenter.dx + 15,
            skyBodyCenter.dy + 20,
          )
          ..quadraticBezierTo(
            skyBodyCenter.dx + 1,
            skyBodyCenter.dy + 5,
            skyBodyCenter.dx + 15,
            skyBodyCenter.dy - 20,
          )
          ..close();
        paint.color = const Color(0xFFDCEBFF).withValues(alpha: opacity * 1.7);
        canvas.drawPath(crescent, paint);
      }
    }

    double pulse(double at) =>
        (1 - (progress - at).abs() / 0.012).clamp(0.0, 1.0).toDouble();
    final flash = (isStorm
        ? math.max(pulse(0.50), pulse(0.54) * 0.6)
        : 0.0).toDouble();

    if (code == 3 || isRain || isDrizzle || isStorm) {
      canvas.save();
      canvas.translate(-size.width * 0.25, size.height * 0.075);
      canvas.scale(1.12, 0.86);
      paint.color = scenePalette.secondary.withValues(alpha: opacity * (code == 3 ? 0.58 : 0.34));
      canvas.drawPath(cloud, paint);
      canvas.restore();
      canvas.save();
      canvas.translate(-size.width * 0.06, size.height * 0.16);
      canvas.scale(0.78, 0.70);
      paint.color = scenePalette.tertiary.withValues(alpha: opacity * (code == 3 ? 0.48 : 0.25));
      canvas.drawPath(cloud, paint);
      canvas.restore();
    }
    paint.color = Color.lerp(scenePalette.secondary,
      isDark ? const Color(0xFFF1F4F5) : const Color(0xFFD9E1E5),
      isDark ? 0.48 : 0.30)!.withValues(alpha: isDay ? 0.90 : 0.78);
    canvas.drawPath(cloud, paint);
    if (flash > 0) {
      canvas.drawCircle(
        cloudCenter + const Offset(2, 8),
        43,
        Paint()
          ..color = const Color(0xFFFFE6A6).withValues(alpha: flash * 0.15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    if (isSnow || isRain || isDrizzle || isStorm) {
      final count = shaderRain ? 0 : isSnow ? 28 : isFreezing ? 20 : isDrizzle ? 24 : 30;
      final nearSpeed = isSnow || isFreezing ? 3 : isDrizzle ? 18 : 30;
      final farSpeed = isSnow || isFreezing ? 2 : isDrizzle ? 12 : 20;
      // Android computes the rain streak positions in Rust in one FFI batch.
      // Snow and unsupported platforms retain the original Dart implementation.
      final rustParticles = isSnow || shaderRain
          ? null
          : rainBridge?.compute(
              progress: progress,
              centerX: cloudCenter.dx,
              centerY: cloudCenter.dy,
              windSideways: windSideways,
              opacity: opacity,
              nearSpeed: nearSpeed.toDouble(),
              farSpeed: farSpeed.toDouble(),
              stormMultiplier: isStorm ? 1.15 : 1.0,
              particleCount: count,
            );
      if (rustParticles != null) {
        final particlesPerLayer = rustParticles.length ~/ 10;
        for (var i = 0; i < rustParticles.length ~/ 5; i++) {
          final offset = i * 5;
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = i < particlesPerLayer ? 1.15 : 1.8
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: rustParticles[offset + 3]);
          canvas.drawLine(
            Offset(rustParticles[offset], rustParticles[offset + 1]),
            Offset(
              rustParticles[offset] + rustParticles[offset + 4],
              rustParticles[offset + 1] + rustParticles[offset + 2],
            ),
            paint,
          );
        }
      } else {
        // Original renderer remains the Web / fallback implementation.
        for (var layer = 1; layer >= 0; layer--) {
          final near = layer == 0;
          for (var i = 0; i < count; i++) {
            final x = cloudCenter.dx - 42 + (i % 6) * 17;
            final fall = near ? nearSpeed : farSpeed;
            final phase = (progress * fall + i * 0.37) % 1.0;
            final y = cloudCenter.dy + 27 + phase * 80;
            final length = near ? 13.0 : 7.0;
            final fade = math.sin(phase * math.pi);
            if (isSnow || isFreezing) {
              paint
                ..style = PaintingStyle.fill
                ..color = scenePalette.glow.withValues(alpha: (near ? 0.38 : 0.22) * fade);
              canvas.drawCircle(
                Offset(x + windSideways * 4, y),
                near ? 1.8 : 1.2,
                paint,
              );
            } else {
              paint
                ..style = PaintingStyle.stroke
                ..strokeWidth = near ? 1.8 : 1.15
                ..strokeCap = StrokeCap.round
                ..color = Colors.white.withValues(
                  alpha: (near ? opacity * 2.05 : opacity * 1.25) *
                      (isStorm ? 1.15 : 1.0) * fade,
                );
              final slant = windSideways * 10;
              canvas.drawLine(
                Offset(x, y),
                Offset(x + slant, y + length),
                paint,
              );
            }
          }
        }
      }

      if (flash > 0) {
        final bolt = Path()
          ..moveTo(cloudCenter.dx + 9, cloudCenter.dy + 16)
          ..lineTo(cloudCenter.dx - 1, cloudCenter.dy + 37)
          ..lineTo(cloudCenter.dx + 8, cloudCenter.dy + 37)
          ..lineTo(cloudCenter.dx - 2, cloudCenter.dy + 55);
        paint
          ..color = const Color(0xFFFFE6A6).withValues(alpha: flash * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;
        canvas.drawPath(bolt, paint);
      }
    }
    canvas.restore();
  }

  bool _paintShaderRain(Canvas canvas, Size size) {
    final code = weatherCode;
    final drizzle = code >= 51 && code <= 57;
    final wet = drizzle ||
        (code >= 61 && code <= 67) ||
        (code >= 80 && code <= 82) ||
        (code >= 95 && code <= 99);
    final shader = rainShader;
    if (shader == null || !wet) return false;

    final heavy = code == 65 || code == 67 || code == 82 || code >= 95;
    final wind = -math.sin(windDirection * math.pi / 180) *
        (windSpeed / 60).clamp(0.0, 1.0);
    final color = isDay
        ? const Color(0xFF3F6C99)
        : const Color(0xFFCFE2FF);
    final values = <double>[
      size.width,
      size.height,
      progress,
      wind * 0.35,
      drizzle ? 0.35 : heavy ? 0.9 : 0.6,
      color.r,
      color.g,
      color.b,
      drizzle ? 0.58 : 0.82,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    return true;
  }

  void _paintAmbient(Canvas canvas, Size size) {
    final code = weatherCode;
    final snow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    final drizzle = code >= 51 && code <= 57;
    final rain = drizzle ||
        (code >= 61 && code <= 67) ||
        (code >= 80 && code <= 82) ||
        (code >= 95 && code <= 99);
    final fog = code == 45 || code == 48;
    final cloudy = code >= 2 && !fog;

    final paint = Paint()..style = PaintingStyle.fill;
    if (cloudy) {
      paint.color = (isDark ? Colors.white : const Color(0xFF8298AD)).withValues(alpha: isDark ? (isDay ? 0.19 : 0.13) : 0.16);
      for (var i = 0; i < 3; i++) {
        final phase = (slow * (i == 1 ? 2 : 1) + i * 0.37) % 1.0;
        final cloudCenter = Offset(
          -105 + phase * (size.width + 210),
          size.height * (0.12 + i * 0.105),
        );
        final cloud = Path()
          ..addOval(Rect.fromCenter(
            center: cloudCenter,
            width: 138,
            height: 31,
          ),)
          ..addOval(Rect.fromCircle(
            center: cloudCenter + const Offset(-24, -9),
            radius: 23,
          ),)
          ..addOval(Rect.fromCircle(
            center: cloudCenter + const Offset(17, -12),
            radius: 27,
          ),);
        canvas.drawPath(cloud, paint);
      }
    }

    if ((!rain && !snow) || fog || (rain && rainShader != null)) return;
    final wind = -math.sin(windDirection * math.pi / 180) *
        (windSpeed / 60).clamp(0.0, 1.0);
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = (isDay ? const Color(0xFF52779B) : Colors.white)
          .withValues(alpha: 0.38);
    for (var i = 0; i < _ambientParticleSeeds.length; i++) {
      final seed = _ambientParticleSeeds[i];
      final x0 = seed.$1 * size.width;
      final phase = (slow * (snow ? 1 : drizzle ? 4 : 5) + seed.$2) % 1.0;
      final y = phase * (size.height + 48) - 24;
      final sway = snow ? math.sin(progress * math.pi * 4 + i) * 11 : 0.0;
      final x = x0 + sway + wind * phase * 76;
      if (snow) {
        paint
          ..style = PaintingStyle.fill
          ..color = (isDark ? Colors.white : const Color(0xFF8CA4BB)).withValues(alpha: isDark ? 0.38 : 0.42);
        canvas.drawCircle(
          Offset(x, y),
          1.1 + (i % 3) * 0.45,
          paint,
        );
      } else {
        final length = drizzle ? 7.0 : 13.0;
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = drizzle ? 1.0 : 1.35
          ..color = (isDay ? const Color(0xFF52779B) : Colors.white)
              .withValues(alpha: drizzle ? 0.30 : 0.40);
        canvas.drawLine(
          Offset(x, y),
          Offset(x + wind * length * 0.7, y + length),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherScenePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.weatherCode != weatherCode ||
      oldDelegate.isDay != isDay ||
      oldDelegate.windSpeed != windSpeed ||
      oldDelegate.windDirection != windDirection ||
      oldDelegate.isDark != isDark ||
      oldDelegate.rainShader != rainShader;
}



class PulsarWeatherIcon extends StatelessWidget {
  const PulsarWeatherIcon({
    super.key,
    required this.weatherCode,
    this.isDay = true,
    this.size = 28,
    this.color,
  });

  final int weatherCode;
  final bool isDay;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = _weatherPalette(
      weatherCode,
      isDay,
      dark: Theme.of(context).brightness == Brightness.dark,
    );
    final cloud = color ?? palette.secondary;
    final sun = color ?? palette.primary;
    final rain = color ?? palette.tertiary;
    final code = weatherCode;
    final clear = code == 0 || code == 1;
    final partly = code == 2;
    final fog = code == 45 || code == 48;
    final snow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    final storm = code >= 95;
    final freezing = code == 56 || code == 57 || code == 66 || code == 67;
    final wet = (code >= 51 && code <= 67) || (code >= 80 && code <= 82);

    if (clear) {
      return Icon(
        isDay ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
        size: size,
        color: sun,
      );
    }
    if (fog) {
      return SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.dehaze_rounded, size: size * 0.92, color: cloud),
            Positioned(
              bottom: size * 0.08,
              child: Container(
                width: size * 0.82,
                height: 2,
                decoration: BoxDecoration(
                  color: rain.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (partly) {
      return SizedBox.square(
        dimension: size,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            top: 0,
            right: size * 0.02,
            child: Icon(
              isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              size: size * 0.66,
              color: sun,
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            child: Icon(Icons.cloud_rounded, size: size * 0.80, color: cloud),
          ),
        ]),
      );
    }
    if (storm || snow || wet) {
      return SizedBox.square(
        dimension: size,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            top: 0,
            left: size * 0.07,
            child: Icon(Icons.cloud_rounded, size: size * 0.86, color: cloud),
          ),
          if (storm)
            Positioned(
              bottom: -size * 0.03,
              left: size * 0.31,
              child: Icon(Icons.bolt_rounded, size: size * 0.50, color: sun),
            )
          else if (snow || freezing)
            Positioned(
              bottom: 0,
              left: size * 0.30,
              child: Icon(Icons.ac_unit_rounded, size: size * 0.46, color: rain),
            )
          else
            Positioned(
              bottom: -size * 0.02,
              left: size * 0.27,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.water_drop_rounded, size: size * 0.28, color: rain),
                  SizedBox(width: size * 0.04),
                  Icon(Icons.water_drop_rounded, size: size * 0.34, color: rain),
                  SizedBox(width: size * 0.04),
                  Icon(Icons.water_drop_rounded, size: size * 0.28, color: rain),
                ],
              ),
            ),
        ]),
      );
    }
    // Three overlapping cloud layers give overcast weather a fuller silhouette.
    return SizedBox.square(
      dimension: size,
      child: Stack(alignment: Alignment.center, children: [
        Positioned(
          left: 0,
          bottom: size * 0.08,
          child: Icon(Icons.cloud_rounded, size: size * 0.70, color: cloud.withValues(alpha: 0.72)),
        ),
        Positioned(
          right: 0,
          bottom: size * 0.08,
          child: Icon(Icons.cloud_rounded, size: size * 0.72, color: cloud),
        ),
        Positioned(
          top: size * 0.02,
          left: size * 0.18,
          child: Icon(Icons.cloud_rounded, size: size * 0.70, color: cloud.withValues(alpha: 0.88)),
        ),
      ]),
    );
  }
}

class _ForecastTapFeedback extends StatefulWidget {
  const _ForecastTapFeedback({
    required this.onTap,
    required this.child,
    required this.borderRadius,
  });

  final VoidCallback onTap;
  final Widget child;
  final BorderRadius borderRadius;

  @override
  State<_ForecastTapFeedback> createState() => _ForecastTapFeedbackState();
}

class _ForecastTapFeedbackState extends State<_ForecastTapFeedback> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return AnimatedScale(
      scale: _pressed && !reduceMotion ? 0.965 : 1,
      duration: reduceMotion
          ? Duration.zero
          : Duration(milliseconds: _pressed ? 105 : 440),
      curve: _pressed ? Curves.easeOutCubic : Curves.elasticOut,
      child: Material(
        color: Colors.transparent,
        borderRadius: widget.borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: widget.borderRadius,
          onTap: () {
            AppHaptics.selection();
            widget.onTap();
          },
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          child: widget.child,
        ),
      ),
    );
  }
}

class _OpenSource extends StatelessWidget {
  const _OpenSource({required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => ExpressivePressable(
        child: ExpandSource(
          child: Material(
            type: MaterialType.transparency,
            child: Builder(builder: builder),
          ),
        ),
      );
}

Future<void> _showForecastPopup(
  BuildContext context,
  Widget content, {
  required Object heroTag,
}) async {
  final source = context.findAncestorStateOfType<ExpandSourceState>();
  if (source == null) return;

  final navigator = Navigator.of(context, rootNavigator: true);
  final baseTheme = Theme.of(context);
  final text = baseTheme.textTheme;
  TextStyle? bold(TextStyle? style) =>
      style?.copyWith(fontWeight: FontWeight.w400);
  TextStyle? semi(TextStyle? style) =>
      style?.copyWith(fontWeight: FontWeight.w400);
  final detailTheme = baseTheme.copyWith(
    textTheme: text.copyWith(
      displayLarge: bold(text.displayLarge),
      displayMedium: bold(text.displayMedium),
      displaySmall: bold(text.displaySmall),
      headlineLarge: bold(text.headlineLarge),
      headlineMedium: bold(text.headlineMedium),
      headlineSmall: bold(text.headlineSmall),
      titleLarge: bold(text.titleLarge),
      titleMedium: bold(text.titleMedium),
      titleSmall: bold(text.titleSmall),
      bodyLarge: semi(text.bodyLarge),
      bodyMedium: semi(text.bodyMedium),
      bodySmall: semi(text.bodySmall),
      labelLarge: bold(text.labelLarge),
      labelMedium: bold(text.labelMedium),
      labelSmall: bold(text.labelSmall),
    ),
  );
  final colors = detailTheme.colorScheme;
  var closing = false;

  void close() {
    if (closing) return;
    closing = true;
    navigator.maybePop();
  }

  final page = Theme(
    data: detailTheme,
    child: Material(
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.black
          : colors.surfaceContainerHigh,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: Theme.of(context).brightness == Brightness.dark
                ? const [Colors.black, Colors.black, Colors.black]
                : [
                    colors.surfaceContainerHigh,
                    colors.surfaceContainerHigh,
                    colors.surfaceContainerLow,
                  ],
            stops: const [0, 0.42, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 18),
                  child: IconButton.filledTonal(
                    tooltip: 'Close forecast details',
                    onPressed: close,
                    icon: Icon(
                      Icons.close_rounded,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: NotificationListener<ScrollUpdateNotification>(
                  onNotification: (notification) {
                    if (notification.depth == 0 &&
                        notification.dragDetails != null &&
                        notification.metrics.pixels < -80) {
                      AppHaptics.lightImpact();
                      close();
                    }
                    return false;
                  },
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  await source.open(page);
}

class _HourlyWeatherIcon extends StatelessWidget {
  const _HourlyWeatherIcon({
    required this.weatherCode,
    required this.isDay,
    required this.size,
    required this.color,
  });

  final int weatherCode;
  final bool isDay;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // The same condition mapping is used in the hero and hourly forecast.
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: PulsarWeatherIcon(
          weatherCode: weatherCode,
          isDay: isDay,
          size: size,
          color: color,
        ),
      ),
    );
  }
}
class _HourlyCard extends StatelessWidget {
  const _HourlyCard({required this.items});

  final List<HourForecast> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final forecasts = items.take(24).toList();

    if (forecasts.isEmpty) {
      return _WeatherCard(
      enablePopup: false,
        title: 'HOURLY FORECAST',
        child: Text(
          'Hourly forecast is unavailable.',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
      );
    }

    final temperatures = forecasts.map((item) => item.temperature).toList();
    final minTemp = temperatures.reduce(math.min);
    final maxTemp = temperatures.reduce(math.max);
    final range = math.max(1.0, maxTemp - minTemp);

    return _WeatherCard(
      enablePopup: false,
      title: 'HOURLY FORECAST',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'NEXT 24 HOURS',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.75,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.swipe_rounded,
                size: 14,
                color: colors.onSurfaceVariant.withValues(alpha: 0.65),
              ),
              const SizedBox(width: 5),
              Text(
                'Swipe',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.8),
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            height: 174,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const cellWidth = 72.0;
                final contentWidth = math.max(
                  constraints.maxWidth,
                  cellWidth * forecasts.length,
                );
                return ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.black,
                      Colors.black,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.055, 0.945, 1.0],
                  ).createShader(bounds),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(
                      decelerationRate: ScrollDecelerationRate.fast,
                    ),
                    child: SizedBox(
                      width: contentWidth,
                      height: 174,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _HourlyTemperatureCurvePainter(
                                values: temperatures,
                                minValue: minTemp,
                                range: range,
                                color: colors.primary,
                                markerColor: colors.onSurface,
                              ),
                            ),
                          ),
                          for (var index = 0; index < forecasts.length; index++)
                            _buildHourlyTimelineItem(
                              context,
                              forecasts[index],
                              index,
                              cellWidth,
                              minTemp,
                              range,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Tap an hour for the detailed forecast',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant.withValues(alpha: 0.78),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHourlyTimelineItem(
    BuildContext context,
    HourForecast item,
    int index,
    double cellWidth,
    double minTemp,
    double range,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isCurrent = index == 0;
    final normalized = ((item.temperature - minTemp) / range).clamp(0.0, 1.0);
    final curveY = 132.0 - normalized * 36.0;
    final label = isCurrent ? 'Now' : DateFormat('ha').format(item.time);
    final probability = item.precipitationProbability;

    return Positioned(
      left: index * cellWidth,
      top: 0,
      width: cellWidth,
      height: 174,
      child: _EntranceMotion(
        delay: Duration(milliseconds: 18 * index),
        child: _OpenSource(
          builder: (tapContext) => Material(
          color: Colors.transparent,
          child: _ForecastTapFeedback(
            borderRadius: BorderRadius.circular(15),
            onTap: () => _showForecastPopup(
              tapContext,
              _HourlyDetailsSheet(item: item, label: label),
              heroTag: 'forecast-hour-${item.time.millisecondsSinceEpoch}',
            ),
            child: Hero(
              tag: 'forecast-hour-${item.time.millisecondsSinceEpoch}',
              createRectTween: (begin, end) => MaterialRectArcTween(
                begin: begin,
                end: end,
              ),
              child: Stack(
            children: [
              if (isCurrent)
                Positioned.fill(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(36),
                    ),
                  ),
                ),
              Positioned(
                top: 2,
                left: 0,
                right: 0,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isCurrent ? colors.primary : colors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: SizedBox(
                  height: 34,
                  child: Center(
                    child: _HourlyWeatherIcon(
                      weatherCode: item.weatherCode,
                      isDay: item.isDay,
                      size: 28,
                      color: isCurrent ? colors.primary : colors.onSurface,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: curveY - 27,
                left: 0,
                right: 0,
                child: Text(
                  formatTemperature(
                    context,
                    item.temperature,
                    withUnit: false,
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: isCurrent ? colors.primary : colors.onSurface,
                    fontSize: 15,
                    height: 1,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.65,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (probability >= 20)
                Positioned(
                  bottom: 3,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.water_drop_rounded,
                        size: 10,
                        color: colors.secondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '$probability%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.secondary,
                          fontSize: 9,
                          fontWeight: FontWeight.w400,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _HourlyTemperatureCurvePainter extends CustomPainter {
  const _HourlyTemperatureCurvePainter({
    required this.values,
    required this.minValue,
    required this.range,
    required this.color,
    required this.markerColor,
  });

  final List<double> values;
  final double minValue;
  final double range;
  final Color color;
  final Color markerColor;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;    const cellWidth = 72.0;
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          i * cellWidth + cellWidth / 2,
          132 - ((values[i] - minValue) / range).clamp(0.0, 1.0) * 36,
        ),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];
      final midpoint = (current.dx + next.dx) / 2;
      path.cubicTo(midpoint, current.dy, midpoint, next.dy, next.dx, next.dy);
    }

    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      if (i == 0) {
        canvas.drawCircle(
          point,
          5.2,
          Paint()..color = color.withValues(alpha: 0.18),
        );
      }
      canvas.drawCircle(
        point,
        i == 0 ? 3.4 : 2.4,
        Paint()..color = color,
      );
      canvas.drawCircle(
        point,
        i == 0 ? 1.6 : 1.1,
        Paint()..color = markerColor.withValues(alpha: 0.92),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyTemperatureCurvePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.minValue != minValue ||
      oldDelegate.range != range ||
      oldDelegate.color != color ||
      oldDelegate.markerColor != markerColor;
}

class _HourlyDetailsSheet extends StatelessWidget {
  const _HourlyDetailsSheet({required this.item, required this.label});
  final HourForecast item;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metrics = <(String, String, IconData)>[
      ('Feels like', formatTemperature(context, item.value('apparent_temperature')), Icons.thermostat_rounded),
      ('Humidity', '${item.value('relative_humidity_2m').round()}%', Icons.water_drop_rounded),
      ('Rain chance', '${item.precipitationProbability}%', Icons.umbrella_rounded),
      ('Wind', formatWindSpeed(context, item.value('wind_speed_10m')), Icons.air_rounded),
      ('Wind gusts', formatWindSpeed(context, item.value('wind_gusts_10m')), Icons.wind_power_rounded),
      ('UV index', item.value('uv_index').toStringAsFixed(1), Icons.wb_sunny_rounded),
    ];
    final isNow = label == 'Now';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EntranceMotion(
          delay: Duration.zero,
          child: _ForecastDetailHeading(
            eyebrow: isNow ? 'CURRENT CONDITIONS' : DateFormat('EEEE').format(item.time).toUpperCase(),
            title: isNow ? 'Right now' : DateFormat('h:mm a').format(item.time),
            subtitle: weatherDescription(item.weatherCode),
          ),
        ),
        const SizedBox(height: 20),
        _EntranceMotion(
          delay: const Duration(milliseconds: 55),
          child: _ForecastHeroPanel(
          child: Row(
            children: [
              PulsarWeatherIcon(
                weatherCode: item.weatherCode,
                isDay: item.isDay,
                size: 66,
                color: colors.onSurface,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatTemperature(context, item.temperature, withUnit: false),
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 54,
                          height: 1,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -2.2,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'FEELS LIKE ${formatTemperature(context, item.value('apparent_temperature'))}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
        const SizedBox(height: 22),
        const _ForecastSectionLabel(label: 'WEATHER DETAILS'),
        const SizedBox(height: 11),
        _EntranceMotion(
          delay: const Duration(milliseconds: 115),
          child: _ForecastMetricGrid(metrics: metrics),
        ),
      ],
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.items, required this.currentIsDay});

  final List<DayForecast> items;
  final bool currentIsDay;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final weekMin = items.map((item) => item.minTemperature).reduce(math.min);
    final weekMax = items.map((item) => item.maxTemperature).reduce(math.max);
    final weekRange = math.max(1.0, weekMax - weekMin);
    final colors = Theme.of(context).colorScheme;

    return _WeatherCard(
      enablePopup: false,
      title: '7-DAY FORECAST',
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(color: colors.outlineVariant.withValues(alpha: 0.42), height: 16),
            _EntranceMotion(
              delay: Duration(milliseconds: 28 * i),
              child: _OpenSource(
                builder: (tapContext) {
                  final tag = 'forecast-day-${items[i].date.millisecondsSinceEpoch}';
                  final rain = items[i].value('precipitation_probability_max').round();
                  return Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: _ForecastTapFeedback(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _showForecastPopup(
                        tapContext,
                        _DailyDetailsSheet(item: items[i], isToday: i == 0, isDay: i == 0 ? currentIsDay : true),
                        heroTag: tag,
                      ),
                      child: Hero(
                        tag: tag,
                        createRectTween: (begin, end) => MaterialRectArcTween(begin: begin, end: end),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                SizedBox(width: 43, child: Text(i == 0 ? 'Today' : DateFormat('EEE').format(items[i].date), style: TextStyle(color: colors.onSurface))),
                                PulsarWeatherIcon(weatherCode: items[i].weatherCode, isDay: i == 0 ? currentIsDay : true, size: 24, color: colors.onSurfaceVariant),
                                const SizedBox(width: 5),
                                SizedBox(width: 34, child: Text(rain >= 20 ? '$rain%' : '', textAlign: TextAlign.center, style: TextStyle(color: colors.secondary, fontSize: 10, fontWeight: FontWeight.w500))),
                                SizedBox(width: 34, child: Text(formatTemperature(context, items[i].minTemperature, withUnit: false), textAlign: TextAlign.start, style: TextStyle(color: colors.onSurfaceVariant))),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: SizedBox(
                                    height: 7,
                                    child: LayoutBuilder(
                                      builder: (context, constraints) {
                                        final start = ((items[i].minTemperature - weekMin) / weekRange) * constraints.maxWidth;
                                        final end = ((items[i].maxTemperature - weekMin) / weekRange) * constraints.maxWidth;
                                        return Stack(children: [
                                          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: colors.outlineVariant.withValues(alpha: 0.48), borderRadius: BorderRadius.circular(8)))),
                                          Positioned(left: start, width: math.max(4.0, end - start), top: 0, bottom: 0, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [colors.secondary, colors.primary]), borderRadius: BorderRadius.circular(8)))),
                                        ]);
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                SizedBox(width: 34, child: Text(formatTemperature(context, items[i].maxTemperature, withUnit: false), textAlign: TextAlign.end, style: TextStyle(color: colors.onSurface))),
                                Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyDetailsSheet extends StatelessWidget {
  const _DailyDetailsSheet({required this.item, required this.isToday, required this.isDay});

  final DayForecast item;
  final bool isToday;
  final bool isDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    DateTime? parse(String? value) => value == null ? null : DateTime.tryParse(value);
    final sunrise = parse(item.sunrise);
    final sunset = parse(item.sunset);
    final metrics = <(String, String, IconData)>[
      ('Rain chance', '${item.value('precipitation_probability_max').round()}%', Icons.umbrella_rounded),
      ('Rain amount', formatPrecipitation(context, item.value('precipitation_sum')), Icons.water_drop_rounded),
      ('Max wind', formatWindSpeed(context, item.value('wind_speed_10m_max')), Icons.air_rounded),
      ('UV index', item.value('uv_index_max').toStringAsFixed(1), Icons.wb_sunny_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EntranceMotion(
          delay: Duration.zero,
          child: _ForecastDetailHeading(
            eyebrow: isToday ? 'DAILY OUTLOOK · TODAY' : 'DAILY OUTLOOK',
            title: isToday ? 'Today' : DateFormat('EEEE, MMMM d').format(item.date),
            subtitle: weatherDescription(item.weatherCode),
          ),
        ),
        const SizedBox(height: 20),
        _EntranceMotion(
          delay: const Duration(milliseconds: 55),
          child: _ForecastHeroPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PulsarWeatherIcon(
                    weatherCode: item.weatherCode,
                    isDay: isDay,
                    size: 62,
                    color: colors.onSurface,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            formatTemperature(context, item.maxTemperature, withUnit: false),
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 52,
                              height: 1,
                              fontWeight: FontWeight.w400,
                              letterSpacing: -2,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        Text(
                          'DAYTIME HIGH',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 9,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Divider(color: colors.outlineVariant.withValues(alpha: 0.55), height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ForecastTemperatureRange(
                      label: 'LOW',
                      value: formatTemperature(context, item.minTemperature),
                      alignment: CrossAxisAlignment.start,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ForecastTemperatureRange(
                      label: 'HIGH',
                      value: formatTemperature(context, item.maxTemperature),
                      alignment: CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
        if (sunrise != null || sunset != null) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              if (sunrise != null)
                Expanded(
                  child: _SunTimeTile(
                    label: 'Sunrise',
                    time: sunrise,
                    icon: Icons.wb_twilight_rounded,
                  ),
                ),
              if (sunrise != null && sunset != null) const SizedBox(width: 10),
              if (sunset != null)
                Expanded(
                  child: _SunTimeTile(
                    label: 'Sunset',
                    time: sunset,
                    icon: Icons.nights_stay_outlined,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 22),
        const _ForecastSectionLabel(label: 'DAY AT A GLANCE'),
        const SizedBox(height: 11),
        _ForecastMetricGrid(metrics: metrics),
      ],
    );
  }
}

class _ForecastDetailHeading extends StatelessWidget {
  const _ForecastDetailHeading({required this.eyebrow, required this.title, required this.subtitle});
  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow, style: TextStyle(color: colors.primary, fontSize: 10, fontWeight: FontWeight.w400, letterSpacing: 1.4)),
        const SizedBox(height: 5),
        Text(title, style: TextStyle(color: colors.onSurface, fontSize: 29, height: 1.08, fontWeight: FontWeight.w400, letterSpacing: -0.9)),
        const SizedBox(height: 5),
        Text(subtitle, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.w400)),
      ],
    );
  }
}

class _ForecastHeroPanel extends StatelessWidget {
  const _ForecastHeroPanel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: child,
    );
  }
}

class _ForecastSectionLabel extends StatelessWidget {
  const _ForecastSectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 10,
        fontWeight: FontWeight.w400,
        letterSpacing: 1.35,
      ),
    );
  }
}

class _ForecastTemperatureRange extends StatelessWidget {
  const _ForecastTemperatureRange({required this.label, required this.value, required this.alignment});
  final String label;
  final String value;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(label, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9, fontWeight: FontWeight.w400, letterSpacing: 1)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment == CrossAxisAlignment.end ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(value, style: TextStyle(color: colors.onSurface, fontSize: 21, fontWeight: FontWeight.w400, fontFeatures: const [FontFeature.tabularFigures()])),
        ),
      ],
    );
  }
}

class _ForecastMetricGrid extends StatelessWidget {
  const _ForecastMetricGrid({required this.metrics});
  final List<(String, String, IconData)> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 440 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent:
                66 + MediaQuery.textScalerOf(context).scale(40),
          ),
          itemCount: metrics.length,
          itemBuilder: (_, index) => _ForecastMetricTile(
            label: metrics[index].$1,
            value: metrics[index].$2,
            icon: metrics[index].$3,
          ),
        );
      },
    );
  }
}

class _ForecastMetricTile extends StatelessWidget {
  const _ForecastMetricTile({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 11),
      decoration: BoxDecoration(color: colors.surfaceContainerLow, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.start, children: [
        Container(width: 29, height: 29, decoration: BoxDecoration(color: Color.alphaBlend(colors.primary.withValues(alpha: 0.16), colors.surfaceContainerHighest), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 16, color: colors.primary),),
        const SizedBox(height: 7),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colors.onSurface, fontSize: 17, fontWeight: FontWeight.w400, letterSpacing: -0.4, fontFeatures: const [FontFeature.tabularFigures()]),),
        const SizedBox(height: 2),
        Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 8, fontWeight: FontWeight.w400, letterSpacing: 0.55),),
      ],),
    );
  }
}

class _SunTimeTile extends StatelessWidget {
  const _SunTimeTile({required this.label, required this.time, required this.icon, this.trailing});

  final String label;
  final DateTime time;
  final IconData icon;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.tertiary, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11),
              ),
              Text(trailing ?? DateFormat('h:mm a').format(time), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BlurredSheet extends StatelessWidget {
  const _BlurredSheet({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(38)),
      ),
      child: child,
    );
  }
}

String _sentence(String value) {
  if (value.isEmpty) return value;
  return value[0].toUpperCase() + value.substring(1).toLowerCase();
}

class _WeatherCard extends StatelessWidget {
  const _WeatherCard({this.title, required this.child, this.enablePopup = true});

  final String? title;
  final Widget child;
  final bool enablePopup;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget card(BuildContext sourceContext) => Material(
      color: colors.surfaceContainerHigh,
      elevation: 1,
      shadowColor: colors.primary.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.primary.withValues(alpha: 0.15), width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(colors.primary.withValues(alpha: 0.10), colors.surfaceContainerHigh),
              Color.alphaBlend(colors.secondary.withValues(alpha: 0.08), colors.surfaceContainerHigh),
            ],
          ),
        ),
        child: InkWell(
          onTap: enablePopup
              ? () {
                  AppHaptics.selection();
                  _showForecastPopup(sourceContext, child, heroTag: title ?? 'weather-card');
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    _sentence(title!),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                child,
              ],
            ),
          ),
        ),
      ),
    );
    return enablePopup ? _OpenSource(builder: card) : card(context);
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.detail, required this.onRetry});

  final String message;
  final String detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 52, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}