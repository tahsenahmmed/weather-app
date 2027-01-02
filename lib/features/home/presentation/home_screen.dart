// ignore_for_file: require_trailing_commas, prefer_const_constructors


import 'dart:math' as math;
import 'dart:ui' as ui;

import '../data/rain_particle_bridge_stub.dart'
    if (dart.library.io) '../data/rain_particle_bridge_native.dart';

import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:material_ui/material_ui.dart';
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
import 'details_page.dart';



part 'hero/hero.dart';
part 'hourly/hourly.dart';
part 'daily/daily.dart';
part 'astronomy/astronomy.dart';
part 'theme/weather_theme.dart';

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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final palette = _baseWeatherPalette(weatherCode, isDay);
    final surface = scheme.surface;
    return ColoredBox(
      color: surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      palette.primary.withValues(alpha: dark ? 0.20 : 0.16),
                      surface,
                    ),
                    Color.alphaBlend(
                      palette.secondary.withValues(alpha: dark ? 0.13 : 0.11),
                      surface,
                    ),
                    Color.alphaBlend(
                      palette.tertiary.withValues(alpha: dark ? 0.09 : 0.07),
                      surface,
                    ),
                  ],
                  stops: const [0.0, 0.56, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: Opacity(
                  opacity: 0.52,
                  child: _WeatherScene(
                    weatherCode: weatherCode,
                    isDay: isDay,
                    windSpeed: windSpeed,
                    windDirection: windDirection,
                    scrollProgress: scrollProgress,
                  ),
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
    _heroCollapse.value = (offset / 280).clamp(0.0, 1.0).toDouble();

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
    try {
      // GPS mode is live: resolve the device again before requesting weather.
      // A location failure must not prevent refreshing the last known position.
      if (ref.read(usesCurrentLocationProvider)) {
        try {
          if (await Geolocator.isLocationServiceEnabled()) {
            final permission = await Geolocator.checkPermission();
            if (permission == LocationPermission.whileInUse ||
                permission == LocationPermission.always) {
              final latestLocation = await _resolveDeviceLocation();
              if (mounted) {
                ref.read(selectedLocationProvider.notifier).state =
                    latestLocation;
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

      await ref.read(weatherProvider.notifier).refresh();
      _keepStale = false;
      if (gpsUpdateFailed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update GPS location. Refreshed the last known location.'),
          ),
        );
      }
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

  void _openCitySearch() {
    AppHaptics.selection();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => const _BlurredSheet(child: _CitySearchSheet()),
    );
  }

  void _selectNavigationDestination(int index) {
    if (index == 0) return;
    AppHaptics.selection();
    if (index == 1) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Theme(
            data: Theme.of(context),
            child: RadarScreen(
              location: ref.read(selectedLocationProvider),
            ),
          ),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _BlurredSheet(child: _SettingsSheet()),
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
                          136,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                      _WeatherAlertStrip(
                        items: hourly,
                        current: snapshot.current,
                      ),
                      const SizedBox(height: 14),
                      _WeatherWarningLine(
                        items: hourly,
                        current: snapshot.current,
                      ),
                      const SizedBox(height: 18),
                      _HourlyCard(items: hourly),
                      const SizedBox(height: 18),
                      _RainTimelineCard(items: hourly),
                      const SizedBox(height: 18),
                      _DailyCard(
                        items: snapshot.daily,
                        currentIsDay: snapshot.current.isDay,
                      ),
                      if (snapshot.daily.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        AirQualityCard(airQuality: snapshot.airQuality),
                        const SizedBox(height: 18),
                        RadarEntryCard(
                          location: ref.watch(selectedLocationProvider),
                        ),
                        const SizedBox(height: 18),
                        _DayNightCycleCard(
                          current: snapshot.current,
                          day: snapshot.daily.first,
                        ),
                      ] else ...[
                        const SizedBox(height: 18),
                        AirQualityCard(airQuality: snapshot.airQuality),
                        const SizedBox(height: 18),
                        RadarEntryCard(
                          location: ref.watch(selectedLocationProvider),
                        ),
                      ],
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
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 10 + MediaQuery.paddingOf(context).bottom,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: _FloatingNavigationDock(
                              onSearch: _openCitySearch,
                              onDestinationSelected: _selectNavigationDestination,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 104,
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

class _FloatingNavigationDock extends StatelessWidget {
  const _FloatingNavigationDock({
    required this.onSearch,
    required this.onDestinationSelected,
  });

  final VoidCallback onSearch;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dockTint = Color.lerp(colors.primary, colors.tertiary, 0.38)!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.surfaceContainerHigh.withValues(alpha: dark ? 0.82 : 0.86),
                colors.surfaceContainerLow.withValues(alpha: dark ? 0.76 : 0.80),
              ],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Color.lerp(colors.outlineVariant, dockTint, 0.42)!
                  .withValues(alpha: 0.58),
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: dockTint.withValues(alpha: dark ? 0.14 : 0.12),
                blurRadius: 28,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.18 : 0.08),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.primaryContainer.withValues(alpha: 0.96),
                        colors.tertiaryContainer.withValues(alpha: 0.88),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      onTap: onSearch,
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                        height: 64,
                        width: 104,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_rounded, size: 20, color: colors.onPrimaryContainer),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Search',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: colors.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: NavigationBar(
                    height: 72,
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    indicatorColor: colors.secondaryContainer.withValues(alpha: 0.96),
                    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                    selectedIndex: 0,
                    onDestinationSelected: onDestinationSelected,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.cloud_outlined),
                        selectedIcon: Icon(Icons.cloud_rounded),
                        label: 'Weather',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.radar_outlined),
                        selectedIcon: Icon(Icons.radar_rounded),
                        label: 'Radar',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.tune_rounded),
                        selectedIcon: Icon(Icons.tune_rounded),
                        label: 'Settings',
                      ),
                    ],
                  ),
                ),
              ],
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

class _EntranceMotionState extends State<_EntranceMotion>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  )..forward();
  late final CurvedAnimation _fade =
      CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _fade.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return FadeTransition(opacity: _fade, child: widget.child);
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

class _LocationHeaderState extends ConsumerState<_LocationHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _menuEntrance;
  bool _menuOpen = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _menuEntrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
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
                                  style: TextStyle(fontFamily: 'Manrope',
                                    color: locationInk,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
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
                                style: TextStyle(fontFamily: 'Manrope',
                                  color: locationInk,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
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
                    style: TextStyle(fontFamily: 'Manrope',color: colors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w400),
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
                  fontSize: 11,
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
      scale: _pressed && !reduceMotion ? 0.975 : 1,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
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
  final text = baseTheme.textTheme
      .apply(fontFamily: 'Manrope');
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
      color: colors.surfaceContainerHigh,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(
                colors.primary.withValues(alpha: 0.0),
                colors.surfaceContainerHigh,
              ),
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
  });

  final String title;
  final Widget child;
  final bool enablePopup;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    Widget card(BuildContext sourceContext) => Material(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enablePopup
                ? () => _showForecastPopup(
                      sourceContext,
                      child,
                      heroTag: title,
                    )
                : null,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _sentence(title),
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 14),
                  child,
                ],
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