// ignore_for_file: require_trailing_commas, prefer_const_constructors


import 'dart:math' as math;
import 'dart:ui' as ui;

import '../data/rain_particle_bridge_stub.dart'
    if (dart.library.io) '../data/rain_particle_bridge_native.dart';

import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/animation/weather_animation_resources.dart';

import '../../weather/data/weather_location.dart';
import '../../weather/data/geocoding_service.dart';

import '../../weather/application/weather_providers.dart';
import '../../weather/data/weather_models.dart';
import '../../radar/presentation/radar_screen.dart';
import 'expressive.dart';



Future<WeatherLocation> _resolveDeviceLocation() async {
  // Coordinates are the essential result. Address lookup is best-effort so
  // a geocoding outage cannot prevent weather from loading for this position.
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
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

_WeatherPalette _baseWeatherPalette(int code, bool isDay) {
  // Saturated colors are sampled from the visual character of each sky:
  // golden sunlight, cyan cloud breaks, steel-blue overcast, teal rain,
  // glacial snow and electric violet storm light.
  if (code == 0 || code == 1) {
    return isDay
        ? const _WeatherPalette(
            primary: Color(0xFFFFB52E),
            secondary: Color(0xFF20A8FF),
            tertiary: Color(0xFFFF7043),
            deep: Color(0xFF8C4D12),
            glow: Color(0xFFFFD166),
          )
        : const _WeatherPalette(
            primary: Color(0xFF9B91FF),
            secondary: Color(0xFF4C8DFF),
            tertiary: Color(0xFFFFA6D5),
            deep: Color(0xFF27265F),
            glow: Color(0xFF8D9BFF),
          );
  }
  if (code == 2) {
    return isDay
        ? const _WeatherPalette(
            primary: Color(0xFF24C5D8),
            secondary: Color(0xFFFFB547),
            tertiary: Color(0xFF6B8DFF),
            deep: Color(0xFF075B78),
            glow: Color(0xFF65E5E8),
          )
        : const _WeatherPalette(
            primary: Color(0xFF8C8CFF),
            secondary: Color(0xFF40C5D8),
            tertiary: Color(0xFFFF9DCA),
            deep: Color(0xFF292D70),
            glow: Color(0xFF8D9BFF),
          );
  }
  if (code == 3) {
    return const _WeatherPalette(
      primary: Color(0xFF729DCC),
      secondary: Color(0xFFB2C9E8),
      tertiary: Color(0xFF8D8CEB),
      deep: Color(0xFF304D75),
      glow: Color(0xFF91B8E8),
    );
  }
  if (code == 45 || code == 48) {
    return const _WeatherPalette(
      primary: Color(0xFF8DCFCB),
      secondary: Color(0xFFB7A8F4),
      tertiary: Color(0xFFE3D9FF),
      deep: Color(0xFF426D78),
      glow: Color(0xFFA5E7DE),
    );
  }
  if (code >= 51 && code <= 57) {
    return const _WeatherPalette(
      primary: Color(0xFF28C6C8),
      secondary: Color(0xFF55A8FF),
      tertiary: Color(0xFF8BE8D5),
      deep: Color(0xFF075D70),
      glow: Color(0xFF48E0D2),
    );
  }
  if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
    return const _WeatherPalette(
      primary: Color(0xFF348BFF),
      secondary: Color(0xFF22D0E8),
      tertiary: Color(0xFF7A8CFF),
      deep: Color(0xFF123E83),
      glow: Color(0xFF4DBBFF),
    );
  }
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
    return const _WeatherPalette(
      primary: Color(0xFF8BCBFF),
      secondary: Color(0xFFC2B8FF),
      tertiary: Color(0xFF65E0E8),
      deep: Color(0xFF3B6092),
      glow: Color(0xFFB5E6FF),
    );
  }
  if (code >= 95 && code <= 99) {
    return const _WeatherPalette(
      primary: Color(0xFF9B72FF),
      secondary: Color(0xFF39C9FF),
      tertiary: Color(0xFFFFD34E),
      deep: Color(0xFF35206F),
      glow: Color(0xFFB18AFF),
    );
  }
  return const _WeatherPalette(
    primary: Color(0xFF42B8E8),
    secondary: Color(0xFF8D9BFF),
    tertiary: Color(0xFFFFC36B),
    deep: Color(0xFF245C80),
    glow: Color(0xFF62D5F2),
  );
}

_WeatherPalette _weatherPalette(int code, bool isDay, {bool dark = false}) {
  final base = _baseWeatherPalette(code, isDay);
  // Keep each WMO condition recognizable while tuning contrast for the
  // selected app appearance (independent of whether the sun is up).
  if (dark) {
    return _WeatherPalette(
      primary: Color.lerp(base.primary, Colors.white, 0.07)!,
      secondary: Color.lerp(base.secondary, Colors.white, 0.05)!,
      tertiary: Color.lerp(base.tertiary, Colors.white, 0.02)!,
      deep: Color.lerp(base.deep, const Color(0xFF070D18), 0.24)!,
      glow: Color.lerp(base.glow, Colors.white, 0.10)!,
    );
  }
  return _WeatherPalette(
    primary: Color.lerp(base.primary, Colors.white, 0.025)!,
    secondary: Color.lerp(base.secondary, Colors.white, 0.02)!,
    tertiary: Color.lerp(base.tertiary, Colors.white, 0.06)!,
    deep: Color.lerp(base.deep, Colors.black, 0.10)!,
    glow: base.glow,
  );
}

ThemeData _weatherReactiveTheme(
  ThemeData base,
  CurrentWeather? current, {
  int? weatherCode,
  bool isDay = true,
}) {
  if (current == null && weatherCode == null) return base;
  final dark = base.brightness == Brightness.dark;
  final palette = _weatherPalette(
    current?.weatherCode ?? weatherCode!,
    current?.isDay ?? isDay,
    dark: dark,
  );
  final original = base.colorScheme;
  final controlInk = dark ? palette.primary : palette.deep;
  // Keep the whole interface inside the active weather palette. Light mode
  // uses a visibly tinted pastel surface rather than near-neutral white cards;
  // dark mode retains its deeper, higher-contrast weather treatment.
  final backdropBase = dark
      ? const Color(0xFF080F1D)
      : const Color(0xFFDBE7DF);
  final horizonSurface = Color.lerp(
    backdropBase,
    palette.primary,
    dark ? 0.46 : 0.38,
  )!;
  final lightWeatherSurface = Color.lerp(
    backdropBase,
    palette.primary,
    0.15,
  )!;
  final cardSurface = dark
      ? Color.lerp(backdropBase, palette.deep, 0.46)!
      : Color.lerp(lightWeatherSurface, palette.deep, 0.035)!;
  final scheme = original.copyWith(
    // Keep light-mode accent text dark enough against pale weather surfaces.
    primary: dark ? palette.primary : palette.deep,
    onPrimary: dark ? const Color(0xFF101522) : Colors.white,
    primaryContainer: Color.lerp(horizonSurface, palette.primary, dark ? 0.22 : 0.16)!,
    onPrimaryContainer: dark ? Colors.white : palette.deep,
    secondary: palette.secondary,
    onSecondary: dark ? const Color(0xFF071522) : palette.deep,
    secondaryContainer: Color.lerp(horizonSurface, palette.secondary, dark ? 0.20 : 0.14)!,
    onSecondaryContainer: dark ? Colors.white : palette.deep,
    tertiary: palette.tertiary,
    onTertiary: dark ? const Color(0xFF171321) : palette.deep,
    tertiaryContainer: Color.lerp(horizonSurface, palette.tertiary, dark ? 0.18 : 0.12)!,
    onTertiaryContainer: dark ? Colors.white : palette.deep,
    surface: backdropBase,
    surfaceContainerLowest: Color.lerp(cardSurface, backdropBase, 0.12)!,
    surfaceContainerLow: Color.lerp(cardSurface, backdropBase, 0.10)!,
    surfaceContainer: cardSurface,
    surfaceContainerHigh: Color.lerp(cardSurface, palette.deep, 0.018)!,
    surfaceContainerHighest: Color.lerp(cardSurface, palette.deep, 0.045)!,
    outlineVariant: dark
        ? Color.lerp(original.outlineVariant, palette.secondary, 0.20)!
        : Color.lerp(const Color(0xFFD8C8B1), palette.secondary, 0.19)!,
  );
  return base.copyWith(
    colorScheme: scheme,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    scaffoldBackgroundColor: scheme.surface,
    cardTheme: base.cardTheme.copyWith(
      color: scheme.surfaceContainerHigh,
      shadowColor: palette.deep.withValues(alpha: dark ? 0.48 : 0.10),
    ),
    iconButtonTheme: IconButtonThemeData(
      variant: StyleVariant.material3Expressive,
      style: IconButton.styleFrom(
        foregroundColor: controlInk,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      variant: StyleVariant.material3Expressive,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      variant: StyleVariant.material3Expressive,
      style: OutlinedButton.styleFrom(
        foregroundColor: controlInk,
        side: BorderSide(color: controlInk.withValues(alpha: 0.58)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: controlInk,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.primary),
  );
}


class _WeatherBackdrop extends StatelessWidget {
  const _WeatherBackdrop({
    required this.child,
    required this.weatherCode,
    required this.isDay,
    required this.windSpeed,
    required this.windDirection,
    required this.weatherTime,
    required this.sunrise,
    required this.sunset,
    required this.scrollProgress,
    required this.refreshPull,
  });

  final Widget child;
  final int weatherCode;
  final bool isDay;
  final double windSpeed;
  final double windDirection;
  final DateTime? weatherTime;
  final String? sunrise;
  final String? sunset;
  final ValueListenable<double> scrollProgress;
  final ValueListenable<double> refreshPull;

  double _twilightStrength(DateTime? now, String? eventTime) {
    if (now == null || eventTime == null) return 0;
    final event = DateTime.tryParse(eventTime);
    if (event == null) return 0;
    return (1 - now.difference(event).inMinutes.abs() / 45)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  @override
  Widget build(BuildContext context) {
    // Open-Meteo returns the current time and solar events in the selected
    // city's local wall-clock time. Parse them consistently on this device.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rawAtmosphere =
        _weatherPalette(weatherCode, isDay, dark: isDark).primary;
    final twilight = math.max(
      _twilightStrength(weatherTime, sunrise),
      _twilightStrength(weatherTime, sunset),
    ).toDouble();
    final atmosphere = Color.lerp(
      rawAtmosphere,
      const Color(0xFFFFA45B),
      twilight * 0.4,
    )!;
    final base = isDark ? const Color(0xFF080F1D) : const Color(0xFFDBE7DF);
    final palette = _weatherPalette(weatherCode, isDay, dark: isDark);
    // Keep the very top neutral so the expanded hero stays visually clean,
    // then let the assigned condition palette become clearly visible across
    // the forecast background instead of appearing only near the bottom.
    final weatherHorizon = Color.lerp(
      base,
      atmosphere,
      isDark ? 0.82 : 0.46,
    )!;
    final weatherDepth = Color.lerp(
      weatherHorizon,
      palette.deep,
      isDark ? 0.32 : 0.12,
    )!;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeInOutCubic,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Theme.of(context).colorScheme.surface,
                weatherHorizon,
                weatherDepth,
              ],
              // Preserve the clean expanded hero while giving the forecast
              // area a stronger, condition-specific atmosphere.
              stops: const [0, 0.40, 1],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([scrollProgress, refreshPull]),
                builder: (context, scene) {
                  final rawProgress = scrollProgress.value;
                  final refreshOffset = refreshPull.value;
                  // During a hard pull-down, keep the weather artwork attached
                  // to the floating temperature hero instead of leaving it
                  // visually behind. Normal upward scrolling retains its
                  // subtle parallax movement.
                  final offsetY = refreshOffset +
                      (rawProgress > 0 ? -rawProgress * 30 : 0.0);
                  return Transform.translate(
                    offset: Offset(0, offsetY),
                    child: scene,
                  );
                },
                child: _WeatherScene(
                  weatherCode: weatherCode,
                  isDay: isDay,
                  windSpeed: windSpeed,
                  windDirection: windDirection,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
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

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final offset = _scrollController.offset;
    _heroCollapse.value = (offset / 280).clamp(0.0, 1.0).toDouble();

    // Read the same overscroll value that positions the scrollable content.
    // No independent accumulation, release controller, or artificial clamp.
    final pull = math.max(0.0, -offset);
    _refreshPull.value = pull;

    final armed = pull >= _trigger;
    if (armed && !_armed && !_refreshing) {
      HapticFeedback.mediumImpact();
    }
    _armed = armed;
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    _keepStale = true;
    try {
      await ref.refresh(weatherProvider.future).then<void>((_) {});
      _keepStale = false;
    } catch (_) {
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
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _refreshPull.dispose();
    _heroCollapse.dispose();
    super.dispose();
  }

  void _snapHero() {
    if (!_scrollController.hasClients) return;
    if (MediaQuery.of(context).disableAnimations) return;
    final offset = _scrollController.offset;
    final end = math.min(340.0, _scrollController.position.maxScrollExtent);
    if (offset <= 0 || offset >= end) return;
    _scrollController.animateTo(
      offset < end / 2 ? 0 : end,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _scrollToTop() {
    HapticFeedback.selectionClick();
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
    HapticFeedback.selectionClick();
    ref.read(selectedLocationProvider.notifier).state = locations[nextIndex];
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final weather = ref.watch(weatherProvider);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    ref.listen(selectedLocationProvider, (_, next) {
      _keepStale = false;
      saveSelectedLocation(next);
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
        weatherCode: weather.valueOrNull?.current.weatherCode ?? -1,
        isDay: weather.valueOrNull?.current.isDay ?? true,
        windSpeed: weather.valueOrNull?.current.windSpeed ?? 0,
        windDirection:
            weather.valueOrNull?.current.value('wind_direction_10m') ?? 0,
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
                duration: const Duration(milliseconds: 420),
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
                          if (notification is ScrollEndNotification &&
                              notification.depth == 0) {
                            Future.microtask(() {
                              if (mounted) _snapHero();
                            });
                          }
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
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 95),
                        child: _WeatherConditionsCard(
                          current: snapshot.current,
                          nextHour: hourly.length > 1 ? hourly[1] : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 110),
                        child: _WeatherAlertStrip(
                          items: hourly,
                          current: snapshot.current,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 108),
                        child: _AirPollutionCard(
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
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 110),
                        child: _WeatherWarningLine(
                          items: hourly,
                          current: snapshot.current,
                        ),
                      ),
                      if (wide) ...[
                        const SizedBox(height: 18),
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
                                child: _DailyCard(items: snapshot.daily, currentIsDay: snapshot.current.isDay),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _EntranceMotion(
                          delay: const Duration(milliseconds: 120),
                          child: _DayNightCycleCard(
                            current: snapshot.current,
                            day: snapshot.daily.isEmpty
                                ? null
                                : snapshot.daily.first,
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 18),
                        _EntranceMotion(
                          delay: const Duration(milliseconds: 115),
                          child: _HourlyCard(items: hourly),
                        ),
                        const SizedBox(height: 18),
                        _EntranceMotion(
                          delay: const Duration(milliseconds: 120),
                          child: _DailyCard(items: snapshot.daily, currentIsDay: snapshot.current.isDay),
                        ),
                        if (snapshot.daily.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          _EntranceMotion(
                            delay: const Duration(milliseconds: 120),
                            child: _DayNightCycleCard(
                              current: snapshot.current,
                              day: snapshot.daily.first,
                            ),
                          ),

                        ],
                      ],
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 120),
                        child: _RainTimelineCard(items: hourly),
                      ),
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
                        onTap: _scrollToTop,
                      ),
                      _PullIndicator(
                        pull: _refreshPull,
                        refreshing: _refreshing,
                        trigger: _trigger,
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
  const _EntranceMotion({
    required this.child,
    required this.delay,
  });

  final Widget child;
  final Duration delay;

  @override
  State<_EntranceMotion> createState() => _EntranceMotionState();
}

class _EntranceMotionState extends State<_EntranceMotion>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final AnimationController _controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final total = widget.delay + const Duration(milliseconds: 420);
    _controller = AnimationController(vsync: this, duration: total);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (MediaQuery.of(context).disableAnimations) return widget.child;

    final delayMs = widget.delay.inMilliseconds;
    final totalMs = delayMs + 420;
    final start = totalMs == 0 ? 0.0 : delayMs / totalMs;
    final motion = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: motion,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(motion),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(motion),
          child: RepaintBoundary(child: widget.child),
        ),
      ),
    );
  }
}

BoxDecoration _headerGlassDecoration(
  BuildContext context, {
  required Color weatherTint,
  bool circular = false,
}) {
  final colors = Theme.of(context).colorScheme;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: colors.primaryContainer.withValues(alpha: 0.82),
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
      duration: const Duration(milliseconds: 420),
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
    final weatherPalette = _baseWeatherPalette(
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
                    side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.42), width: 0.7),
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
                    onPressed: () => _useCurrentLocation(context, ref),
                    child: const Text('Use current location'),
                  ),
                ),
                _MenuEntrance(
                  animation: _menuEntrance,
                  start: (savedLocations.length + 2) * 0.055,
                  child: MenuItemButton(
                    leadingIcon: Icon(isSaved ? Icons.bookmark_remove_rounded : Icons.bookmark_add_outlined, size: 18),
                    onPressed: () => ref.read(savedLocationsProvider.notifier).toggle(location),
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
                                  style: GoogleFonts.getFont('Plus Jakarta Sans',
                                    color: locationInk,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                  ).copyWith(
                                    fontVariations: const [
                                      // Nunito uses the weight axis; the
                                      // remaining axes belonged to Google Sans Flex.
                                      FontVariation('wght', 540),
                                    ],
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
                                style: GoogleFonts.getFont('Plus Jakarta Sans',
                                  color: locationInk,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.2,
                                ).copyWith(
                                  fontVariations: const [
                                      // Nunito uses the weight axis; the
                                      // remaining axes belonged to Google Sans Flex.
                                      FontVariation('wght', 540),
                                    ],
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
    final motion = CurvedAnimation(
      parent: animation,
      curve: Interval(
        start.clamp(0.0, 0.82).toDouble(),
        1.0,
        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
      ),
    );
    return FadeTransition(
      opacity: motion,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.10),
          end: Offset.zero,
        ).animate(motion),
        child: ScaleTransition(
          alignment: Alignment.topCenter,
          scale: Tween<double>(begin: 0.94, end: 1).animate(motion),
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7, tileMode: TileMode.clamp),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.38),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: colors.onSurface.withValues(alpha: 0.12),
              width: 0.8,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final unit = ref.watch(temperatureUnitProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Settings', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
              ],
            ),
            const SizedBox(height: 22),
            _SettingsGlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('APPEARANCE', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_rounded)),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (value) => ref.read(themeModeProvider.notifier).setMode(value.first),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SettingsGlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TEMPERATURE UNIT', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<TemperatureUnit>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: TemperatureUnit.celsius, label: Text('Celsius  °C')),
                        ButtonSegment(value: TemperatureUnit.fahrenheit, label: Text('Fahrenheit  °F')),
                      ],
                      selected: {unit},
                      onSelectionChanged: (value) => ref.read(temperatureUnitProvider.notifier).setUnit(value.first),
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
                fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.72),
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
  const _DayNightCycleCard({required this.current, required this.day});

  final CurrentWeather current;
  final DayForecast? day;

  @override
  State<_DayNightCycleCard> createState() => _DayNightCycleCardState();
}

class _DayNightCycleCardState extends State<_DayNightCycleCard> {
  late final PageController _pageController;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final time = widget.current.time;
    final referenceNewMoon = DateTime.utc(2000, 1, 6, 18, 14);
    const synodicMonthDays = 29.530588853;
    final age = ((time.toUtc().difference(referenceNewMoon).inMilliseconds /
                    Duration.millisecondsPerDay) %
                synodicMonthDays +
            synodicMonthDays) %
        synodicMonthDays;
    final cycle = age / synodicMonthDays;
    final illumination = (1 - math.cos(2 * math.pi * cycle)) / 2;
    final waxing = age < synodicMonthDays / 2;
    final phase = age < 1.85
        ? 'New moon'
        : age < 5.54
            ? 'Waxing crescent'
            : age < 9.23
                ? 'First quarter'
                : age < 12.92
                    ? 'Waxing gibbous'
                    : age < 16.61
                        ? 'Full moon'
                        : age < 20.30
                            ? 'Waning gibbous'
                            : age < 23.99
                                ? 'Last quarter'
                                : age < 27.68
                                    ? 'Waning crescent'
                                    : 'New moon';
    final sunrise = widget.day?.sunrise == null ? null : DateTime.tryParse(widget.day!.sunrise!);
    final sunset = widget.day?.sunset == null ? null : DateTime.tryParse(widget.day!.sunset!);
    final valid = sunrise != null && sunset != null && sunset.isAfter(sunrise);
    final progress = valid
        ? (time.difference(sunrise).inSeconds / sunset.difference(sunrise).inSeconds)
            .clamp(0.0, 1.0).toDouble()
        : 0.5;
    final uv = widget.current.values['uv_index'];
    final uvLabel = uv == null
        ? 'Unavailable'
        : uv < 3
            ? 'Low'
            : uv < 6
                ? 'Moderate'
                : uv < 8
                    ? 'High'
                    : uv < 11
                        ? 'Very high'
                        : 'Extreme';

    return _WeatherCard(
      enablePopup: false,
      title: _page == 1 ? 'MOON PHASE' : 'SUN POSITION',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            // Reserve enough vertical room for the sun arc and its labels;
            // the old 116px viewport clipped the marker near the top/bottom.
            height: 140,
            child: PageView(
              controller: _pageController,
          physics: const PageScrollPhysics(),
          onPageChanged: (page) => setState(() => _page = page),
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 96,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SunArcPainter(
                      progress: progress,
                      trackColor: colors.outlineVariant.withValues(alpha: 0.72),
                      sunColor: const Color(0xFFFFC45C),
                      glowColor: const Color(0xFFFFC45C).withValues(alpha: 0.12),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(sunrise == null ? 'Sunrise —' : DateFormat('h:mm a').format(sunrise),
                        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(uv?.toStringAsFixed(1) ?? '—',
                            style: TextStyle(color: colors.onSurface, fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                        Text('UV $uvLabel',
                            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Text(sunset == null ? 'Sunset —' : DateFormat('h:mm a').format(sunset),
                        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 82,
                  height: 82,
                  child: CustomPaint(
                    painter: _MoonPhasePainter(
                      illumination: illumination,
                      waxing: waxing,
                      shadowColor: colors.surfaceContainerHighest,
                      lightColor: const Color(0xFFF4E9C9),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                         phase,
                         style: TextStyle(color: colors.onSurface, fontSize: 17, fontWeight: FontWeight.w600),
                       ),
                      const SizedBox(height: 5),
                      Text('${(illumination * 100).round()}% illuminated',
                          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                       ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left_rounded, color: colors.onSurfaceVariant, size: 22),
              ],
            ),
          ],
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var page = 0; page < 2; page++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _pageController.animateToPage(
                      page,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: _page == page ? 14 : 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _page == page
                            ? colors.primary
                            : colors.onSurfaceVariant.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SunArcPainter extends CustomPainter {
  const _SunArcPainter({
    required this.progress,
    required this.trackColor,
    required this.sunColor,
    required this.glowColor,
  });

  final double progress;
  final Color trackColor;
  final Color sunColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Keep the complete sun marker (including its halo and rays) inside the
    // painter bounds. The previous control point placed the arc apex above
    // the canvas, so the sun was clipped around midday.
    final left = Offset(22, size.height - 24);
    final right = Offset(size.width - 22, size.height - 24);
    final control = Offset(size.width / 2, -10);
    final path = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(control.dx, control.dy, right.dx, right.dy);
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, trackPaint);
    final t = progress.clamp(0.0, 1.0);
    final traveled = Path();
    // Sample the same quadratic curve so the elapsed arc stays perfectly
    // aligned with the sun marker instead of approximating it with a line.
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
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final x = math.pow(1 - t, 2) * left.dx +
        2 * (1 - t) * t * control.dx + math.pow(t, 2) * right.dx;
    final y = math.pow(1 - t, 2) * left.dy +
        2 * (1 - t) * t * control.dy + math.pow(t, 2) * right.dy;
    final center = Offset(x.toDouble(), y.toDouble());
    // Soft halo, crisp corona, and eight short rays give the sun a
    // consistent silhouette at every point along the arc.
    canvas.drawCircle(center, 19, Paint()..color = glowColor);
    canvas.drawCircle(
      center,
      12,
      Paint()
        ..color = sunColor.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final rayPaint = Paint()
      ..color = sunColor.withValues(alpha: 0.88)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final inner = Offset(
        center.dx + math.cos(angle) * 10,
        center.dy + math.sin(angle) * 10,
      );
      final outer = Offset(
        center.dx + math.cos(angle) * 13,
        center.dy + math.sin(angle) * 13,
      );
      canvas.drawLine(inner, outer, rayPaint);
    }
    canvas.drawCircle(center, 7.5, Paint()..color = sunColor);
    canvas.drawCircle(
      Offset(center.dx - 2.2, center.dy - 2.2),
      2,
      Paint()..color = Colors.white.withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant _SunArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.sunColor != sunColor ||
      oldDelegate.glowColor != glowColor;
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
                    style: TextStyle(color: colors.onSurface, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: detail,
                    style: GoogleFonts.getFont('Plus Jakarta Sans',color: colors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600),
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
    if (peak < 20) return const SizedBox.shrink();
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
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600),
          ),),
          Text(
            '$peak% peak',
            style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontSize: 12, fontWeight: FontWeight.w700),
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
                      : Duration(milliseconds: 650 + (next.indexOf(item) * 45)),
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


class _WeatherConditionsCard extends StatelessWidget {
  const _WeatherConditionsCard({required this.current, required this.nextHour});

  final CurrentWeather current;
  final HourForecast? nextHour;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rain = nextHour?.precipitationProbability ??
        current.value('precipitation_probability').round();

    Widget metric({
      required IconData icon,
      required String label,
      required String value,
      required Color tint,
      double? directionDegrees,
    }) => _ConditionMetric(
      icon: icon,
      label: label,
      value: value,
      tint: tint,
      directionDegrees: directionDegrees,
    );

    Widget metricGrid(List<Widget> children) => LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final columns = constraints.maxWidth >= 286 ? 2 : 1;
        final itemWidth = columns == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Weather conditions',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'A closer look at the conditions around you.',
          style: TextStyle(color: colors.onSurfaceVariant, height: 1.45),
        ),
        const SizedBox(height: 22),
        Text(
          'CURRENT CONDITIONS',
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.15,
          ),
        ),
        const SizedBox(height: 10),
        metricGrid([
          metric(
            icon: Icons.water_drop_outlined,
            label: 'DEW POINT',
            value: formatTemperature(context, current.value('dew_point_2m')),
            tint: colors.secondary,
          ),
          metric(
            icon: Icons.air_rounded,
            label: 'WIND',
            value: '${current.windSpeed.round()} km/h',
            tint: colors.primary,
            directionDegrees: current.value('wind_direction_10m'),
          ),
          metric(
            icon: Icons.water_outlined,
            label: 'HUMIDITY',
            value: '${current.humidity}%',
            tint: colors.tertiary,
          ),
          metric(
            icon: Icons.umbrella_outlined,
            label: 'RAIN · NEXT HOUR',
            value: '$rain%',
            tint: const Color(0xFF55A8FF),
          ),
        ]),
        const SizedBox(height: 22),
        Text(
          'ATMOSPHERIC DETAILS',
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 9),
        metricGrid([
          metric(
            icon: Icons.grain_rounded,
            label: 'PRECIPITATION',
            value: '${current.precipitation.toStringAsFixed(1)} mm',
            tint: colors.primary,
          ),
          metric(
            icon: Icons.speed_rounded,
            label: 'PRESSURE',
            value: '${current.value('pressure_msl').round()} hPa',
            tint: colors.tertiary,
          ),
        ]),
      ],
    );

    return _WeatherCard(
      onTap: (sourceContext) => _showForecastPopup(
        sourceContext,
        current.weatherCode,
        details,
      ),
      enablePopup: false,
      title: 'WEATHER CONDITIONS',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 9.0;
              final itemWidth = (constraints.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: metric(
                      icon: Icons.water_drop_outlined,
                      label: 'DEW POINT',
                      value: formatTemperature(
                        context,
                        current.value('dew_point_2m'),
                      ),
                      tint: colors.secondary,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: metric(
                      icon: Icons.air_rounded,
                      label: 'WIND',
                      value: '${current.windSpeed.round()} km/h',
                      tint: colors.primary,
                      directionDegrees: current.value('wind_direction_10m'),
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: metric(
                      icon: Icons.water_outlined,
                      label: 'HUMIDITY',
                      value: '${current.humidity}%',
                      tint: colors.tertiary,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: metric(
                      icon: Icons.umbrella_outlined,
                      label: 'RAIN · NEXT HOUR',
                      value: '$rain%',
                      tint: const Color(0xFF55A8FF),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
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
        : const Color(0xFF55A8FF);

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
                fontWeight: FontWeight.w500,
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
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'PRECIP · 1H',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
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

class _WindDirectionIcon extends StatefulWidget {
  const _WindDirectionIcon({required this.directionDegrees, required this.color});
  final double directionDegrees;
  final Color color;
  @override
  State<_WindDirectionIcon> createState() => _WindDirectionIconState();
}

class _WindDirectionIconState extends State<_WindDirectionIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late double _from = _normalize(widget.directionDegrees + 180);
  late double _to = _from;

  double _normalize(double angle) => (angle % 360 + 360) % 360;

  @override
  void didUpdateWidget(covariant _WindDirectionIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.directionDegrees == widget.directionDegrees) return;
    final current = _from + (_to - _from) * _controller.value;
    final target = _normalize(widget.directionDegrees + 180);
    final delta = (target - current + 540) % 360 - 180;
    _from = current;
    _to = current + delta;
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Transform.rotate(
      angle: (_from + (_to - _from) *
          Curves.easeOutCubic.transform(_controller.value)) * math.pi / 180,
      child: child,
    ),
    child: Icon(Icons.navigation_rounded, color: widget.color, size: 20),
  );
}

class _ConditionMetric extends StatelessWidget {
  const _ConditionMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    this.directionDegrees,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final double? directionDegrees;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Hero(
      tag: 'condition-metric-${label.toLowerCase()}',
      child: Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(minHeight: 112),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              tint.withValues(alpha: 0.14),
              colors.surfaceContainerHigh,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          directionDegrees == null
              ? Icon(icon, color: tint, size: 22)
              : _WindDirectionIcon(
                  directionDegrees: directionDegrees!,
                  color: tint,
                ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            _sentence(label),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
          ],
          ),
        ),
      ),
    );
  }
}

class _AirPollutionCard extends StatelessWidget {
  const _AirPollutionCard({required this.airQuality});
  final AirQuality? airQuality;

  int? _aqi() => airQuality?.values['us_aqi']?.round();

  Color _color(BuildContext context, int? value) {
    if (value == null) return Theme.of(context).colorScheme.onSurfaceVariant;
    if (value <= 50) return const Color(0xFF36A66A);
    if (value <= 100) return const Color(0xFFE2B83F);
    if (value <= 150) return const Color(0xFFE58A36);
    if (value <= 200) return const Color(0xFFD9534F);
    if (value <= 300) return const Color(0xFF8B63B6);
    return const Color(0xFF795548);
  }

  String _category(int? value) {
    if (value == null) return 'Unavailable';
    if (value <= 50) return 'Good';
    if (value <= 100) return 'Moderate';
    if (value <= 150) return 'Sensitive groups';
    if (value <= 200) return 'Unhealthy';
    if (value <= 300) return 'Very unhealthy';
    return 'Hazardous';
  }

  String _advice(int? value) {
    if (value == null) return 'Air-quality data is temporarily unavailable.';
    if (value <= 50) return 'Air is clean. Outdoor activities are generally fine.';
    if (value <= 100) return 'Air is acceptable for most people.';
    if (value <= 150) return 'Sensitive groups should limit prolonged outdoor exertion.';
    if (value <= 200) return 'Reduce prolonged outdoor activity.';
    if (value <= 300) return 'Avoid outdoor exertion where possible.';
    return 'Avoid outdoor activity and seek cleaner indoor air.';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final value = _aqi();
    final tint = _color(context, value);
    final details = _AirPollutionDetails(
      airQuality: airQuality,
      category: _category(value),
      color: tint,
      advice: _advice(value),
    );
    const pollutants = <(String, String)>[
      ('PM2.5', 'pm2_5'),
      ('PM10', 'pm10'),
      ('O₃', 'ozone'),
    ];
    const scaleColors = [
      Color(0xFF36A66A),
      Color(0xFFE2B83F),
      Color(0xFFE58A36),
      Color(0xFFD9534F),
      Color(0xFF8B63B6),
      Color(0xFF795548),
    ];
    const scaleWidths = [1, 1, 1, 1, 2, 1];

    return _WeatherCard(
      onTap: (sourceContext) => _showForecastPopup(
        sourceContext,
        0,
        details,
      ),
      enablePopup: false,
        title: 'AIR QUALITY',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Hero(
                  tag: 'air-quality-value',
                  child: Material(
                    color: Colors.transparent,
                    child: Text(
                      value?.toString() ?? '—',
                      style: TextStyle(color: colors.onSurface, fontSize: 52, height: 0.98, fontWeight: FontWeight.w700, letterSpacing: -2.8),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'air-quality-category',
                        child: Material(
                          color: Colors.transparent,
                          child: Text(_category(value), style: TextStyle(color: tint, fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('US AQI', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                    ],
                  ),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: Color.alphaBlend(tint.withValues(alpha: 0.16), colors.surfaceContainerHighest), shape: BoxShape.circle),
                  child: Icon(Icons.air_rounded, color: tint, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final position =
                    ((value ?? 0).clamp(0, 350) / 350).toDouble() *
                    constraints.maxWidth;
                return SizedBox(
                  height: 13,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < scaleColors.length; i++)
                            Expanded(
                              flex: scaleWidths[i],
                              child: ColoredBox(color: scaleColors[i]),
                            ),
                        ],
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: position),
                        duration: MediaQuery.of(context).disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        builder: (context, x, marker) => Positioned(
                          left: (x - 5)
                              .clamp(0.0, constraints.maxWidth - 10)
                              .toDouble(),
                          top: -3,
                          child: marker!,
                        ),
                        child: Container(
                          width: 10,
                          height: 19,
                          decoration: BoxDecoration(
                            color: colors.onSurface,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: colors.surface, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Text(_advice(value), style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12, height: 1.4)),
            const SizedBox(height: 17),
            Row(
              children: [
                for (var i = 0; i < pollutants.length; i++) ...[
                  if (i > 0) const SizedBox(width: 9),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pollutants[i].$1, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 5),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              airQuality?.values[pollutants[i].$2] == null
                                  ? '—'
                                  : airQuality!.values[pollutants[i].$2]!.toStringAsFixed(1),
                              style: TextStyle(color: colors.onSurface, fontSize: 17, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text('µg/m³', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Icon(Icons.schedule_rounded, size: 13, color: colors.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    airQuality == null
                        ? 'No recent reading available'
                        : 'Updated ${DateFormat('h:mm a').format(airQuality!.time)}',
                    style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
                  ),
                ),
                Text('Full report', style: TextStyle(color: colors.primary, fontSize: 10, fontWeight: FontWeight.w700)),
                const SizedBox(width: 3),
                Icon(Icons.arrow_forward_rounded, color: colors.primary, size: 13),
              ],
            ),
          ],
        ),
    );
  }
}

class _AirPollutionDetails extends StatelessWidget {
  const _AirPollutionDetails({
    required this.airQuality,
    required this.category,
    required this.color,
    required this.advice,
  });

  final AirQuality? airQuality;
  final String category;
  final Color color;
  final String advice;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final value = airQuality?.values['us_aqi']?.round();
    const scaleColors = [
      Color(0xFF36A66A),
      Color(0xFFE2B83F),
      Color(0xFFE58A36),
      Color(0xFFD9534F),
      Color(0xFF8B63B6),
      Color(0xFF795548),
    ];

    const scaleWidths = [1, 1, 1, 1, 2, 1];    final marker = ((value ?? 0).clamp(0, 350) / 350).toDouble();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AIR QUALITY REPORT', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
            const SizedBox(height: 7),
            Text('Air pollution', style: TextStyle(color: colors.onSurface, fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.35)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('CURRENT US AQI', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                const SizedBox(height: 8),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Hero(
                    tag: 'air-quality-value',
                    child: Material(
                      color: Colors.transparent,
                      child: Text(value?.toString() ?? '—', style: TextStyle(color: colors.onSurface, fontSize: 64, height: 0.95, fontWeight: FontWeight.w300, letterSpacing: -3)),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Hero(
                      tag: 'air-quality-category',
                      child: Material(
                        color: Colors.transparent,
                        child: Text(category, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ],),
                const SizedBox(height: 18),
                LayoutBuilder(builder: (context, constraints) => SizedBox(
                  height: 9,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < scaleColors.length; i++)
                          Expanded(
                            flex: scaleWidths[i],
                            child: ColoredBox(color: scaleColors[i]),
                          ),
                      ],
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: constraints.maxWidth * marker,
                      ),
                      duration: MediaQuery.of(context).disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (context, x, child) => Positioned(
                        left: (x - 5)
                            .clamp(0.0, constraints.maxWidth - 10)
                            .toDouble(),
                        top: -4,
                        child: child!,
                      ),
                      child: Container(
                        width: 10,
                        height: 17,
                        decoration: BoxDecoration(
                          color: colors.onSurface,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: colors.surface, width: 2),
                        ),
                      ),
                    ),
                  ],),
                ),),
                const SizedBox(height: 9),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('0 · Good', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9)),
                  Text('350 · Hazardous', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9)),
                ],),
                const SizedBox(height: 17),
                Text(advice, style: TextStyle(color: colors.onSurface, fontSize: 13, height: 1.45)),
              ],),
            ),
            const SizedBox(height: 24),
            Text('POLLUTANT LEVELS', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            _AirPollutantGrid(airQuality: airQuality),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _AirDetailValue(
                    label: 'EU AIR QUALITY INDEX',
                    value: airQuality?.values['european_aqi']?.round().toString() ?? '—',
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'AQI is an index, not a pollutant concentration. Pollutant concentrations are shown in µg/m³. These are provider model estimates and may differ from local monitoring stations.',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11, height: 1.5),
            ),
            const SizedBox(height: 12),
            Text(
              airQuality == null ? 'No recent reading available' : 'Last updated ${DateFormat('h:mm a').format(airQuality!.time)}',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _AirPollutantGrid extends StatelessWidget {
  const _AirPollutantGrid({required this.airQuality});

  final AirQuality? airQuality;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const pollutants = <(String, String)>[
      ('PM2.5', 'pm2_5'),
      ('PM10', 'pm10'),
      ('Ozone', 'ozone'),
      ('Nitrogen dioxide', 'nitrogen_dioxide'),
      ('Sulfur dioxide', 'sulphur_dioxide'),
      ('Carbon monoxide', 'carbon_monoxide'),
    ];
    final available = pollutants
        .where((item) => airQuality?.values[item.$2] != null)
        .toList();
    if (available.isEmpty) {
      return Text(
        'No pollutant measurements available.',
        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
      );
    }
    return LayoutBuilder(builder: (context, constraints) {
      final tileWidth = (constraints.maxWidth - 9) / 2;
      return Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          for (final pollutant in available)
            SizedBox(
              width: tileWidth,
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.35)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(pollutant.$1, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(airQuality!.values[pollutant.$2]!.toStringAsFixed(1), style: TextStyle(color: colors.onSurface, fontSize: 19, fontWeight: FontWeight.w700)),
                  Text('µg/m³', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9)),
                ],),
              ),
            ),
        ],
      );
    },);
  }
}

class _AirDetailValue extends StatelessWidget {
  const _AirDetailValue({required this.label, required this.value, required this.color});
  final String label; final String value; final Color color;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: colors.surfaceContainerLow, border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.35)), borderRadius: BorderRadius.circular(17)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w700)), const SizedBox(height: 5), Text(value, style: TextStyle(color: color, fontSize: 25, fontWeight: FontWeight.w700))]));
  }
}
class _MoonPhasePainter extends CustomPainter {
  const _MoonPhasePainter({
    required this.illumination,
    required this.waxing,
    required this.shadowColor,
    required this.lightColor,
  });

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
        ..color = lightColor.withValues(alpha: 0.10)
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
      oldDelegate.lightColor != lightColor;
}

class _RollingTemperatureText extends StatefulWidget {
  const _RollingTemperatureText({
    required this.value,
    required this.style,
  });

  final String value;
  final TextStyle style;

  @override
  State<_RollingTemperatureText> createState() => _RollingTemperatureTextState();
}

class _RollingTemperatureTextState extends State<_RollingTemperatureText> {
  int _rollDirection = -1;

  double? _numericValue(String value) {
    final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(value);
    if (match == null) return null;
    return double.tryParse(match.group(0)!.replaceAll(',', '.'));
  }

  @override
  void didUpdateWidget(covariant _RollingTemperatureText oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldValue = _numericValue(oldWidget.value);
    final newValue = _numericValue(widget.value);
    if (oldValue != null && newValue != null && oldValue != newValue) {
      // Rising temperatures roll upward; falling temperatures roll downward.
      _rollDirection = newValue > oldValue ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final glyphs = widget.value.split('');
    final style = widget.style;

    return AnimatedSize(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeInOutCubicEmphasized,
      alignment: Alignment.center,
      child: ClipRect(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var index = 0; index < glyphs.length; index++)
              AnimatedSwitcher(
                key: ValueKey('temperature-glyph-$index'),
                duration: const Duration(milliseconds: 520),
                reverseDuration: const Duration(milliseconds: 420),
                switchInCurve: Curves.easeOutQuart,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                ),
                transitionBuilder: (child, animation) => AnimatedBuilder(
                  animation: animation,
                  child: child,
                  builder: (context, child) {
                    final leaving = animation.status == AnimationStatus.reverse;
                    final progress = Curves.easeOutQuart.transform(
                      animation.value.clamp(0.0, 1.0),
                    );
                    final distance = (1 - progress) * 0.82;
                    final verticalOffset = leaving
                        ? -_rollDirection * distance
                        : _rollDirection * distance;
                    return Opacity(
                      opacity: animation.value.clamp(0.0, 1.0),
                      child: FractionalTranslation(
                        translation: Offset(0, verticalOffset),
                        child: child,
                      ),
                    );
                  },
                ),
                child: Text(
                  glyphs[index],
                  key: ValueKey(glyphs[index]),
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: style,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FloatingWeatherBar extends StatelessWidget {
  const _FloatingWeatherBar({
    required this.current,
    required this.progress,
    required this.refreshPull,
    required this.onTap,
  });

  final CurrentWeather current;
  final ValueListenable<double> progress;
  final ValueListenable<double> refreshPull;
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
        final dark = Theme.of(context).brightness == Brightness.dark;
        final t = progress.value.clamp(0.0, 1.0).toDouble();
        final settle = Curves.easeInOutSine.transform(t);
        // The pill appears only in the second half of the collapse.
        final glass = Curves.easeInOutCubic.transform(
          ((t - 0.35) / 0.65).clamp(0.0, 1.0).toDouble(),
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
        final top = ui.lerpDouble(statusTop + 89, statusTop + 8, settle)! +
            refreshPull.value;
        final height = ui.lerpDouble(210, 52, settle)!;
        final radius = BorderRadius.circular(ui.lerpDouble(8, 26, settle)!);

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
                        color: colors.primary.withValues(
                          alpha: (dark ? 0.28 : 0.20) * glass,
                        ),
                        blurRadius: 20 * glass,
                        offset: Offset(0, 6 * glass),
                        blurStyle: BlurStyle.outer,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: BackdropFilter(
                      enabled: glass > 0,
                      filter: ui.ImageFilter.blur(
                        sigmaX: 16 * glass,
                        sigmaY: 16 * glass,
                        tileMode: TileMode.clamp,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              colors.primaryContainer
                                  .withValues(alpha: 0.84 * glass),
                              Color.lerp(
                                colors.primaryContainer,
                                colors.tertiaryContainer,
                                0.6,
                              )!
                                  .withValues(alpha: 0.78 * glass),
                            ],
                          ),
                          border: Border.all(
                            color: colors.primary
                                .withValues(alpha: 0.28 * glass),
                          ),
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
                                bottom: ui.lerpDouble(36, 0, settle)!,
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: _RollingTemperatureText(
                                      value: temperature,
                                      style: GoogleFonts.getFont(
                                        'Plus Jakarta Sans', fontWeight: FontWeight.w800,
                                        color: ink,
                                        fontSize: ui.lerpDouble(
                                          174,
                                          compactSize,
                                          settle,
                                        )!,
                                        height: 0.98,
                                        letterSpacing: ui.lerpDouble(
                                          -5.5,
                                          -0.6,
                                          settle,
                                        )!,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ).copyWith(
                                        fontVariations: [
                                          FontVariation(
                                            'wght',
                                            ui.lerpDouble(300, 800, settle)!,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                top: ui.lerpDouble(178, 10, settle)!,
                                height: 32,
                                child: Align(
                                  alignment: Alignment.lerp(
                                    Alignment.center,
                                    Alignment.centerRight,
                                    settle,
                                  )!,
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      left: ui.lerpDouble(38, 80, settle)!,
                                      right: ui.lerpDouble(38, 0, settle)!,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            weatherDescription(
                                              current.weatherCode,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: ink,
                                              fontSize: ui.lerpDouble(
                                                17,
                                                12,
                                                settle,
                                              )!,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          width: 32,
                                          height: 32,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: colors.surface.withValues(
                                              alpha: 0.65 * glass,
                                            ),
                                          ),
                                          child: PulsarWeatherIcon(
                                            weatherCode: current.weatherCode,
                                            isDay: current.isDay,
                                            size: ui.lerpDouble(
                                              26,
                                              22,
                                              settle,
                                            )!,
                                            color: ink,
                                          ),
                                        ),
                                      ],
                                    ),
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
      },
    );
  }
}

class _CurrentWeatherHero extends StatelessWidget {
  const _CurrentWeatherHero({required this.current, required this.location, required this.collapseProgress});

  final CurrentWeather current;
  final WeatherLocation location;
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
          const SizedBox(height: 240),
          const SizedBox(height: 1),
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
                      fontWeight: FontWeight.w600,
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
  });

  final int weatherCode;
  final bool isDay;
  final double windSpeed;
  final double windDirection;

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
          ),
        ),
      ),
    );
  }
}

class _WeatherScenePainter extends CustomPainter {
  const _WeatherScenePainter({
    required this.progress,
    required this.slow,
    this.rainBridge,
    this.rainShader,
    required this.weatherCode,
    required this.isDay,
    required this.windSpeed,
    required this.windDirection,
  });

  final double progress;
  final double slow;
  final RainParticleBridge? rainBridge;
  final ui.FragmentShader? rainShader;
  final int weatherCode;
  final bool isDay;
  final double windSpeed;
  final double windDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final code = weatherCode;
    if (code < 0 || code > 99) return;
    final isSnow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    final isDrizzle = code >= 51 && code <= 57;
    final isRain = (code >= 61 && code <= 67) || (code >= 80 && code <= 82);
    final isStorm = code >= 95 && code <= 99;
    final isFog = code == 45 || code == 48;
    final isClear = code == 0 || code == 1;
    final isPartlyCloudy = code == 2;
    final opacity = isDay ? 0.40 : 0.32;
    final paint = Paint()..style = PaintingStyle.fill;
    final center = Offset(size.width * 0.80, size.height * 0.22);

    // Add subtle full-scene movement behind the main weather illustration.
    _paintAmbient(canvas, size);
    final shaderRain = _paintShaderRain(canvas, size);

    // One coherent weather illustration: never tile or scatter duplicate
    // suns, moons, or clouds across the background.
    if (isClear) {
      if (isDay) {
        paint.color = const Color(0xFFFFD98A).withValues(alpha: opacity);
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
        paint.color = const Color(0xFFDCEBFF).withValues(alpha: opacity * 1.7);
        canvas.drawCircle(center, 23, paint);
        paint.color = const Color(0xFF34445F).withValues(alpha: opacity * 1.8);
        canvas.drawCircle(center + const Offset(11, -8), 21, paint);

        // Seeded positions remain fixed; only their subtle brightness twinkles.
        final random = math.Random(7);
        for (var i = 0; i < 30; i++) {
          final star = Offset(
            random.nextDouble() * size.width,
            random.nextDouble() * size.height * 0.5,
          );
          final glow =
              0.5 + 0.5 * math.sin(progress * math.pi * 4 + i);
          paint
            ..style = PaintingStyle.fill
            ..color = Colors.white.withValues(alpha: 0.2 + 0.5 * glow);
          canvas.drawCircle(star, i % 5 == 0 ? 1.6 : 0.9, paint);
        }
      }
      return;
    }

    if (isFog) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: opacity);
      final drift = math.sin(progress * math.pi * 2) * 7;
      for (var i = 0; i < 3; i++) {
        final y = size.height * (0.25 + i * 0.13);
        canvas.drawLine(
          Offset(size.width * 0.59 + drift, y),
          Offset(size.width * 0.96 + drift, y),
          paint,
        );
      }
      return;
    }

    final windFactor = (windSpeed / 60).clamp(0.0, 1.0).toDouble();
    // Meteorological direction is where wind comes from, so negate its
    // horizontal component to move the cloud and precipitation downwind.
    final windSideways =
        (-math.sin(windDirection * math.pi / 180) * windFactor).toDouble();
    final drift = (math.sin(progress * math.pi * 2) *
        (12 + (windSpeed / 3).clamp(0.0, 18.0))).toDouble();
    final cloudCenter = Offset(
      size.width * 0.79 + drift + windSideways * 8,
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
        paint.color = const Color(0xFFFFD98A).withValues(alpha: opacity * 1.8);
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
      paint.color = (isDay ? const Color(0xFFDDE7F0) : const Color(0xFF8FA4BD))
          .withValues(alpha: opacity * (code == 3 ? 0.58 : 0.34));
      canvas.drawPath(cloud, paint);
      canvas.restore();
      canvas.save();
      canvas.translate(-size.width * 0.06, size.height * 0.16);
      canvas.scale(0.78, 0.70);
      paint.color = (isDay ? const Color(0xFFC9D8E8) : const Color(0xFF7186A2))
          .withValues(alpha: opacity * (code == 3 ? 0.48 : 0.25));
      canvas.drawPath(cloud, paint);
      canvas.restore();
    }
    paint.color = (isDay ? const Color(0xFFF5F8FC) : const Color(0xFFB9CBE2))
        .withValues(alpha: isDay ? 0.76 : 0.62);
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
      final count = shaderRain ? 0 : isSnow ? 28 : isDrizzle ? 24 : 30;
      final nearSpeed = isSnow ? 3 : isDrizzle ? 18 : 30;
      final farSpeed = isSnow ? 2 : isDrizzle ? 12 : 20;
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
            if (isSnow) {
              paint
                ..style = PaintingStyle.fill
                ..color = Colors.white.withValues(
                  alpha: (near ? 0.38 : 0.22) * fade,
                );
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
      drizzle ? 0.45 : 0.65,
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
      paint.color = Colors.white.withValues(alpha: isDay ? 0.075 : 0.045);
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
    final random = math.Random(11);
    final wind = -math.sin(windDirection * math.pi / 180) *
        (windSpeed / 60).clamp(0.0, 1.0);
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = (isDay ? const Color(0xFF52779B) : Colors.white)
          .withValues(alpha: 0.28);
    for (var i = 0; i < 48; i++) {
      final x0 = random.nextDouble() * size.width;
      final phase = (slow * (snow ? 1 : drizzle ? 4 : 5) +
              random.nextDouble()) %
          1.0;
      final y = phase * (size.height + 48) - 24;
      final sway = snow ? math.sin(progress * math.pi * 4 + i) * 11 : 0.0;
      final x = x0 + sway + wind * phase * 76;
      if (snow) {
        paint
          ..style = PaintingStyle.fill
          ..color = Colors.white.withValues(alpha: 0.38);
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
              .withValues(alpha: drizzle ? 0.22 : 0.30);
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
      oldDelegate.rainShader != rainShader;
}

String _skeuomorphicWeatherSlug(int code, {required bool isDay}) {
  // Keep the mapping aligned with the Icons8 Skeuomorphism weather family.
  // WMO codes stay distinct so rain, snow, fog and storms never share a glyph.
  return switch (code) {
    0 || 1 => isDay ? 'sun' : 'night',
    2 => isDay ? 'partly-cloudy-day' : 'partly-cloudy-night',
    3 => 'cloud',
    45 || 48 => 'fog',
    51 || 53 || 55 || 56 || 57 => 'drizzle',
    61 => 'rain',
    63 || 66 || 80 || 81 => 'rain',
    65 || 67 || 82 => 'heavy-rain',
    71 || 73 || 75 || 77 || 85 || 86 => 'snow',
    95 || 96 || 99 => 'stormy-weather',
    _ => 'cloud',
  };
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
    final slug = _skeuomorphicWeatherSlug(weatherCode, isDay: isDay);
    const pixels = 100;
    final url = 'https://img.icons8.com/skeuomorphism/$pixels/$slug.png';
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Image.network(
      url,
      key: ValueKey('$slug-$isDay'),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      cacheWidth: pixels,
      cacheHeight: pixels,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: child,
        );
      },
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : SizedBox(
              width: size,
              height: size,
              child: Center(
                child: Icon(
                  _fallbackWeatherIcon(weatherCode, isDay: isDay),
                  size: size * 0.82,
                  color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
      errorBuilder: (context, error, stackTrace) => Icon(
        _fallbackWeatherIcon(weatherCode, isDay: isDay),
        size: size,
        color: color ?? Theme.of(context).colorScheme.onSurface,
      ),
      ),
    );
  }
}

IconData _fallbackWeatherIcon(int code, {required bool isDay}) {
  if (code <= 1) return isDay ? Icons.wb_sunny_outlined : Icons.nightlight_round;
  if (code == 2) return Icons.cloud_queue_rounded;
  if (code == 3) return Icons.cloud_outlined;
  if (code == 45 || code == 48) return Icons.blur_on_rounded;
  if (code >= 95) return Icons.thunderstorm_outlined;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return Icons.ac_unit_rounded;
  if (code >= 51 && code <= 67 || (code >= 80 && code <= 82)) return Icons.water_drop_outlined;
  return Icons.cloud_outlined;
}

class _OpenSource extends StatefulWidget {
  const _OpenSource({required this.builder, this.radius = 25});

  final WidgetBuilder builder;
  final double radius;

  @override
  State<_OpenSource> createState() => _OpenSourceState();
}

class _OpenSourceState extends State<_OpenSource> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _opening = false;

  ui.Image? _capture() {
    try {
      final renderObject = _boundaryKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary ||
          !renderObject.hasSize ||
          renderObject.debugNeedsPaint) {
        return null;
      }
      return renderObject.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
    } catch (_) {
      // The detail route remains usable if a frame cannot be captured.
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => ExpressivePressable(
        child: Material(
          type: MaterialType.transparency,
          child: RepaintBoundary(
            key: _boundaryKey,
            child: Builder(builder: widget.builder),
          ),
        ),
      );
}

Future<void> _showForecastPopup(
  BuildContext context,
  int weatherCode,
  Widget content,
) async {
  final source = context.findAncestorStateOfType<_OpenSourceState>();
  if (source == null || !source.mounted || source._opening) return;

  final navigator = Navigator.of(context, rootNavigator: true);
  final overlay = navigator.overlay;
  final sourceBox = source._boundaryKey.currentContext?.findRenderObject();
  final overlayObject = overlay?.context.findRenderObject();
  if (sourceBox is! RenderBox ||
      overlayObject is! RenderBox ||
      !sourceBox.hasSize ||
      !overlayObject.hasSize) {
    return;
  }

  final sourceOrigin = sourceBox.localToGlobal(Offset.zero);
  final overlayOrigin = overlayObject.localToGlobal(Offset.zero);
  final from = (sourceOrigin - overlayOrigin) & sourceBox.size;
  if (!from.overlaps(Offset.zero & overlayObject.size)) return;

  // Capture the exact tapped card before pushing the route. The live source
  // remains mounted and visible throughout the transition (no hide/show
  // handoff), while this image supplies the first frame of the morph.
  final image = source._capture();
  source._opening = true;
  final reduceMotion = MediaQuery.of(context).disableAnimations;
  final baseTheme = Theme.of(context);
  final text = baseTheme.textTheme
      .apply(fontFamily: GoogleFonts.getFont('Plus Jakarta Sans').fontFamily);
  TextStyle? bold(TextStyle? style) =>
      style?.copyWith(fontWeight: FontWeight.w700);
  TextStyle? semi(TextStyle? style) =>
      style?.copyWith(fontWeight: FontWeight.w600);
  final roundedTheme = baseTheme.copyWith(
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
  final colors = roundedTheme.colorScheme;

  final page = Theme(
    data: roundedTheme,
    child: Material(
      color: colors.surfaceContainerHigh,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(
                colors.primary.withValues(alpha: 0.16),
                colors.surfaceContainerHigh,
              ),
              colors.surfaceContainerHigh,
              colors.surfaceContainerLow,
            ],
            stops: const [0, 0.38, 1],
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
                    onPressed: navigator.pop,
                    icon: Icon(
                      Icons.close_rounded,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
                  child: content,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  final route = PageRouteBuilder<void>(
    // The route owns the morph; prevent Navigator from taking a second,
    // potentially frozen snapshot of the animated page.
    allowSnapshotting: false,
    opaque: false,
    barrierDismissible: true,
    barrierLabel: 'Close forecast details',
    barrierColor: Colors.black.withValues(alpha: 0.32),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 450),
    reverseTransitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 350),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (routeContext, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;
      return LayoutBuilder(
        builder: (layoutContext, constraints) {
          final size = constraints.biggest;
          final fullRect = Offset.zero & size;
          return AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (context, detailPage) {
              // This is the original CL 654 motion: emphasized cubic
              // container expansion, delayed live-content reveal, and a
              // captured source-card image that hands off to the detail page.
              final t = Curves.easeInOutCubicEmphasized.transform(
                animation.value.clamp(0.0, 1.0),
              );
              final contentProgress =
                  const Interval(0.24, 0.78, curve: Curves.easeOutCubic)
                      .transform(t);
              final snapshotProgress =
                  1 - const Interval(0.08, 0.38, curve: Curves.easeInCubic)
                      .transform(t);
              final rect = Rect.lerp(from, fullRect, t)!;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fromRect(
                    rect: rect,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        source.widget.radius * (1 - t),
                      ),
                      child: ColoredBox(
                        color: colors.surfaceContainerHigh,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            OverflowBox(
                              alignment: Alignment.topLeft,
                              minWidth: size.width,
                              maxWidth: size.width,
                              minHeight: size.height,
                              maxHeight: size.height,
                              child: SizedBox(
                                width: size.width,
                                height: size.height,
                                child: Opacity(
                                  opacity: contentProgress,
                                  child: detailPage,
                                ),
                              ),
                            ),
                            if (image != null && snapshotProgress > 0)
                              IgnorePointer(
                                child: Opacity(
                                  opacity: snapshotProgress,
                                  child: RawImage(
                                    image: image,
                                    fit: BoxFit.fill,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );

  try {
    // Keep the source card mounted and visible. The captured card image
    // covers it during the morph, so there is no hide/show flash at either end.
    await navigator.push<void>(route);
  } finally {
    image?.dispose();
    if (source.mounted) source._opening = false;
  }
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
    // Every condition gets the same square viewport so different icon
    // compositions cannot shift the visual center of an hourly column.
    final Widget visual;
    if (!isDay && (weatherCode == 0 || weatherCode == 1)) {
      visual = Icon(Icons.nights_stay_rounded, size: size, color: color);
    } else if (!isDay && weatherCode == 2) {
      visual = SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 0,
              right: 0,
              child: Icon(
                Icons.nightlight_round,
                size: size * 0.66,
                color: color,
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              child: Icon(
                Icons.cloud_rounded,
                size: size * 0.66,
                color: color,
              ),
            ),
          ],
        ),
      );
    } else {
      visual = PulsarWeatherIcon(
        weatherCode: weatherCode,
        isDay: isDay,
        size: size,
        color: color,
      );
    }

    return SizedBox.square(
      dimension: size,
      child: Center(child: visual),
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
                  fontWeight: FontWeight.w700,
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
                  fontWeight: FontWeight.w600,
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
          radius: 15,
          builder: (tapContext) => Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () => _showForecastPopup(
              tapContext,
              item.weatherCode,
              _HourlyDetailsSheet(item: item, label: label),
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
                    fontWeight: FontWeight.w800,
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
                          fontWeight: FontWeight.w700,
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
      ..color = color.withValues(alpha: 0.16)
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
      ('Wind', '${item.value('wind_speed_10m').round()} km/h', Icons.air_rounded),
      ('Wind gusts', '${item.value('wind_gusts_10m').round()} km/h', Icons.wind_power_rounded),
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
                        style: GoogleFonts.getFont('Plus Jakarta Sans',
                          color: colors.onSurface,
                          fontSize: 54,
                          height: 1,
                          fontWeight: FontWeight.w700,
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
                      style: GoogleFonts.getFont('Plus Jakarta Sans',
                        color: colors.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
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
    final lows = items.map((item) => item.minTemperature);
    final highs = items.map((item) => item.maxTemperature);
    final weekMin = lows.reduce(math.min);
    final weekMax = highs.reduce(math.max);
    final weekRange = math.max(1.0, weekMax - weekMin);
    return _WeatherCard(
      enablePopup: false,
      title: '7-DAY FORECAST',
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.42),
                height: 16,
              ),
            _EntranceMotion(
              delay: Duration(milliseconds: 28 * i),
              child: _OpenSource(
                radius: 12,
                builder: (tapContext) => Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _showForecastPopup(
                    tapContext,
                    items[i].weatherCode,
                    _DailyDetailsSheet(
                      item: items[i],
                      isToday: i == 0,
                      isDay: i == 0 ? currentIsDay : true,
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              i == 0 ? 'Today' : DateFormat('EEE').format(items[i].date),
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                            ),
                          ),
                          PulsarWeatherIcon(
                            weatherCode: items[i].weatherCode,
                            isDay: i == 0 ? currentIsDay : true,
                            size: 24,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 46,
                            height: 5,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final start = ((items[i].minTemperature - weekMin) / weekRange) * constraints.maxWidth;
                                final end = ((items[i].maxTemperature - weekMin) / weekRange) * constraints.maxWidth;
                                return Stack(
                                  children: [
                                    Positioned.fill(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.48),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: start,
                                      width: math.max(4.0, end - start),
                                      top: 0,
                                      bottom: 0,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Theme.of(context).colorScheme.secondary,
                                              Theme.of(context).colorScheme.primary,
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 38,
                            child: Text(
                              formatTemperature(context, items[i].minTemperature, withUnit: false),
                              textAlign: TextAlign.start,
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 38,
                            child: Text(
                              formatTemperature(context, items[i].maxTemperature, withUnit: false),
                              textAlign: TextAlign.end,
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                ),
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
      ('Rain amount', '${item.value('precipitation_sum').toStringAsFixed(1)} mm', Icons.water_drop_rounded),
      ('Max wind', '${item.value('wind_speed_10m_max').round()} km/h', Icons.air_rounded),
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
                            style: GoogleFonts.getFont('Plus Jakarta Sans',
                              color: colors.onSurface,
                              fontSize: 52,
                              height: 1,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -2,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        Text(
                          'DAYTIME HIGH',
                          style: GoogleFonts.getFont('Plus Jakarta Sans',
                            color: colors.onSurfaceVariant,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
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
        Text(eyebrow, style: GoogleFonts.getFont('Plus Jakarta Sans',color: colors.primary, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
        const SizedBox(height: 5),
        Text(title, style: GoogleFonts.getFont('Plus Jakarta Sans',color: colors.onSurface, fontSize: 29, height: 1.08, fontWeight: FontWeight.w700, letterSpacing: -0.9)),
        const SizedBox(height: 5),
        Text(subtitle, style: GoogleFonts.getFont('Plus Jakarta Sans',color: colors.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.w500)),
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
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.42)),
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
      style: GoogleFonts.getFont('Plus Jakarta Sans',
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 10,
        fontWeight: FontWeight.w800,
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
        Text(label, style: GoogleFonts.getFont('Plus Jakarta Sans',color: colors.onSurfaceVariant, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment == CrossAxisAlignment.end ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(value, style: GoogleFonts.getFont('Plus Jakarta Sans',color: colors.onSurface, fontSize: 21, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()])),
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
      decoration: BoxDecoration(color: colors.surfaceContainerHigh, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.28)),),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.start, children: [
        Container(width: 29, height: 29, decoration: BoxDecoration(color: Color.alphaBlend(colors.primary.withValues(alpha: 0.16), colors.surfaceContainerHighest), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 16, color: colors.primary),),
        const SizedBox(height: 7),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: GoogleFonts.getFont('Plus Jakarta Sans',color: colors.onSurface, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.4, fontFeatures: const [FontFeature.tabularFigures()]),),
        const SizedBox(height: 2),
        Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
          style: GoogleFonts.getFont('Plus Jakarta Sans',color: colors.onSurfaceVariant, fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 0.55),),
      ],),
    );
  }
}

class _SunTimeTile extends StatelessWidget {
  const _SunTimeTile({required this.label, required this.time, required this.icon});

  final String label;
  final DateTime time;
  final IconData icon;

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
              Text(DateFormat('h:mm a').format(time), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600),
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
    // Search and settings are control surfaces, not weather cards.
    // Keep them translucent so the backdrop remains visible without making
    // the panel look like an opaque gray slab while search results update.
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(38)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: 16,
          sigmaY: 16,
          tileMode: TileMode.clamp,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: dark ? 0.78 : 0.72),
            border: Border(
              top: BorderSide(
                color: colors.onSurface.withValues(alpha: dark ? 0.14 : 0.10),
                width: 0.8,
              ),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

String _sentence(String value) {
  if (value.isEmpty) return value;
  return value[0].toUpperCase() + value.substring(1).toLowerCase();
}

class _WeatherCard extends StatelessWidget {
  const _WeatherCard({
    required this.title,
    required this.child,
    this.enablePopup = true,
    this.onTap,
  });

  final String title;
  final Widget child;
  final bool enablePopup;
  final ValueChanged<BuildContext>? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    Widget card(BuildContext sourceContext) => ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Material(
          color: colors.surfaceContainerHigh.withValues(alpha: 0.76),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.42),
              width: 0.8,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap == null && !enablePopup
                ? null
                : () {
                    if (onTap != null) {
                      onTap!(sourceContext);
                    } else {
                      _showForecastPopup(
                        sourceContext,
                        0,
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.getFont(
                                'Plus Jakarta Sans',
                                color: colors.onSurface,
                                fontSize: 13,
                                letterSpacing: 0.65,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 18),
                            child,
                          ],
                        ),
                      );
                    }
                  },
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _sentence(title),
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (enablePopup || onTap != null)
                        Icon(
                          Icons.north_east_rounded,
                          size: 14,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.55),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  child,
                ],
              ),
            ),
          ),
            ),
          ),
        );

    if (!enablePopup && onTap == null) return card(context);
    return _OpenSource(
      radius: 28,
      builder: (sourceContext) => card(sourceContext),
    );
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