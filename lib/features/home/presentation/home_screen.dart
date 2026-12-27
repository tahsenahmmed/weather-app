
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../weather/data/weather_location.dart';
import '../../weather/data/geocoding_service.dart';

import '../../weather/application/weather_providers.dart';
import '../../weather/data/weather_models.dart';
import '../../radar/presentation/radar_screen.dart';



Future<WeatherLocation> _resolveDeviceLocation() async {
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.medium,
      timeLimit: Duration(seconds: 15),
    ),
  );
  return GeocodingService().reverseGeocode(
    latitude: position.latitude,
    longitude: position.longitude,
  );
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
  // Anchor every surface to the same weather-tinted horizon used by the
  // backdrop, then vary only its brightness. This keeps every card in one
  // coherent color family as the live weather palette changes.
  final backdropBase = dark
      ? const Color(0xFF080F1D)
      : const Color(0xFFFFE5B7);
  final horizonSurface = Color.lerp(
    backdropBase,
    palette.primary,
    dark ? 0.54 : 0.34,
  )!;
  Color surfaceTone(double amount) =>
      Color.lerp(horizonSurface, palette.deep, amount)!;
  final scheme = original.copyWith(
    primary: palette.primary,
    onPrimary: dark ? const Color(0xFF101522) : Colors.white,
    primaryContainer: Color.lerp(horizonSurface, palette.primary, dark ? 0.22 : 0.16)!,
    onPrimaryContainer: dark ? Colors.white : palette.deep,
    secondary: palette.secondary,
    onSecondary: dark ? const Color(0xFF071522) : Colors.white,
    secondaryContainer: Color.lerp(horizonSurface, palette.secondary, dark ? 0.20 : 0.14)!,
    onSecondaryContainer: dark ? Colors.white : palette.deep,
    tertiary: palette.tertiary,
    onTertiary: dark ? const Color(0xFF171321) : Colors.white,
    tertiaryContainer: Color.lerp(horizonSurface, palette.tertiary, dark ? 0.18 : 0.12)!,
    onTertiaryContainer: dark ? Colors.white : palette.deep,
    surface: surfaceTone(dark ? 0.16 : 0.08),
    surfaceContainerLowest: surfaceTone(dark ? 0.23 : 0.12),
    surfaceContainerLow: surfaceTone(dark ? 0.11 : 0.055),
    surfaceContainer: surfaceTone(dark ? 0.07 : 0.025),
    surfaceContainerHigh: surfaceTone(dark ? 0.025 : 0.008),
    surfaceContainerHighest: Color.lerp(horizonSurface, palette.primary, dark ? 0.16 : 0.11)!,
    outlineVariant: Color.lerp(original.outlineVariant, palette.secondary, 0.34)!,
  );
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardTheme: base.cardTheme.copyWith(
      color: scheme.surfaceContainerHigh,
      shadowColor: palette.deep.withValues(alpha: dark ? 0.48 : 0.22),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.primary),
  );
}


class _WeatherBackdrop extends StatelessWidget {
  const _WeatherBackdrop({
    required this.child,
    required this.weatherCode,
    required this.isDay,
  });

  final Widget child;
  final int weatherCode;
  final bool isDay;

  @override
  Widget build(BuildContext context) {
    // Open-Meteo uses WMO weather codes. Keep the palette specific to
    // the actual condition instead of grouping every precipitation type.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final atmosphere = _weatherPalette(weatherCode, isDay, dark: isDark).primary;
    final base = isDark ? const Color(0xFF080F1D) : const Color(0xFFFFF8EC);
    final horizon = isDark
        ? Color.lerp(base, atmosphere, 0.66)!
        : Color.lerp(const Color(0xFFFFE5B7), atmosphere, 0.44)!;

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
                isDark ? Color.lerp(base, atmosphere, 0.78)! : Color.lerp(const Color(0xFFFFF0D9), atmosphere, 0.40)!,
                isDark ? horizon : Color.lerp(const Color(0xFFF5D5A0), atmosphere, 0.32)!,
                isDark ? Color.lerp(base, _weatherPalette(weatherCode, isDay, dark: isDark).deep, 0.38)! : Color.lerp(const Color(0xFFF4DFC1), _weatherPalette(weatherCode, isDay).deep, 0.10)!,
              ],
              stops: const [0, 0.48, 1],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: isDay ? 0.46 : 0.38,
              child: RepaintBoundary(
                child: _WeatherScene(
                  weatherCode: weatherCode,
                  isDay: isDay,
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
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _heroCollapse = ValueNotifier<double>(0);

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    // Ignore tiny touch jitter, then give the hero-to-pill transition a
    // longer scroll runway so it feels deliberate rather than snapping in.
    // Drive the hero directly from the finger's scroll position. No dead
    // zone or delayed easing: the hero should move from the first pixel.
    final progress = (_scrollController.offset / 260).clamp(0.0, 1.0);
    if ((_heroCollapse.value - progress).abs() > 0.001) {
      _heroCollapse.value = progress;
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
    _heroCollapse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final weather = ref.watch(weatherProvider);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    ref.listen(selectedLocationProvider, (_, next) {
      saveSelectedLocation(next);
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reactiveTheme = _weatherReactiveTheme(
      Theme.of(context),
      weather.valueOrNull?.current,
    );
    return Theme(
      data: reactiveTheme,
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
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: weather.when(
                skipLoadingOnRefresh: true,
                skipLoadingOnReload: true,
                loading: () => Center(
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                error: (error, stack) => _ErrorView(
                  message: 'Weather data could not be loaded.',
                  detail: error.toString(),
                  onRetry: () => ref.invalidate(weatherProvider),
                ),
                data: (snapshot) => RefreshIndicator(
                  onRefresh: () => ref.refresh(weatherProvider.future),
                  color: Theme.of(context).colorScheme.primary,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomScrollView(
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
                          nextHour: snapshot.hourly.length > 1 ? snapshot.hourly[1] : null,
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
                        delay: const Duration(milliseconds: 145),
                        child: RadarEntryCard(
                          location: ref.watch(selectedLocationProvider),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 145),
                        child: _WeatherWarningLine(
                          items: snapshot.hourly,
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
                                delay: const Duration(milliseconds: 190),
                                child: _HourlyCard(items: snapshot.hourly),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _EntranceMotion(
                                delay: const Duration(milliseconds: 235),
                                child: _DailyCard(items: snapshot.daily),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _EntranceMotion(
                                delay: const Duration(milliseconds: 280),
                                child: _DayNightCycleCard(
                                  current: snapshot.current,
                                  day: snapshot.daily.isEmpty
                                      ? null
                                      : snapshot.daily.first,
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),

                          ],
                        ),
                      ] else ...[
                        const SizedBox(height: 18),
                        _EntranceMotion(
                          delay: const Duration(milliseconds: 190),
                          child: _HourlyCard(items: snapshot.hourly),
                        ),
                        const SizedBox(height: 18),
                        _EntranceMotion(
                          delay: const Duration(milliseconds: 235),
                          child: _DailyCard(items: snapshot.daily),
                        ),
                        if (snapshot.daily.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          _EntranceMotion(
                            delay: const Duration(milliseconds: 280),
                            child: _DayNightCycleCard(
                              current: snapshot.current,
                              day: snapshot.daily.first,
                            ),
                          ),

                        ],
                      ],
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 360),
                        child: _RainTimelineCard(items: snapshot.hourly),
                      ),
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 400),
                        child: _DetailsEntryCard(
                          current: snapshot.current,
                          airQuality: snapshot.airQuality,
                        ),
                      ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                      _FloatingWeatherBar(
                        current: snapshot.current,
                        progress: _heroCollapse,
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 1;
        return;
      }
      if (widget.delay > Duration.zero) {
        await Future<void>.delayed(widget.delay);
      }
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, _) {
        // Keep entrance motion consistent across cards: a restrained rise
        // and fade avoids the alternating sideways movement that felt abrupt.
        const beginOffset = Offset(0, 0.045);
        const beginScale = 0.985;
        final motion = CurvedAnimation(
          parent: _controller,
          curve: Curves.easeOutCubic,
        );

        return FadeTransition(
          opacity: motion,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: beginOffset,
              end: Offset.zero,
            ).animate(motion),
            child: ScaleTransition(
              scale: Tween<double>(
                begin: beginScale,
                end: 1,
              ).animate(motion),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}

enum _HeaderAction { useCurrentLocation, toggleSaved, settings }

class _HeaderGlassSurface extends StatelessWidget {
  const _HeaderGlassSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14, tileMode: TileMode.clamp),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.075),
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.onSurface.withValues(alpha: dark ? 0.12 : 0.09),
              width: 0.8,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _LocationHeader extends ConsumerWidget {
  const _LocationHeader({required this.location});

  final WeatherLocation location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final isSaved = ref.watch(savedLocationsProvider.notifier).contains(location);
    final savedLocations = ref.watch(savedLocationsProvider);

    return SizedBox(
      height: 48,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _HeaderGlassSurface(
            child: PopupMenuButton<Object>(
              tooltip: 'Menu',
              padding: EdgeInsets.zero,
              iconSize: 21,
              icon: const Icon(Icons.menu_rounded),
              style: IconButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: colors.onSurface,
                fixedSize: const Size(48, 48),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              color: colors.surfaceContainerHigh,
              surfaceTintColor: colors.surface,
              elevation: 14,
              shadowColor: Colors.black.withValues(alpha: 0.20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: 0.42),
                  width: 0.7,
                ),
              ),
              offset: const Offset(0, 10),
              onSelected: (selection) {
                if (selection is WeatherLocation) {
                  ref.read(selectedLocationProvider.notifier).state = selection;
                  ref.invalidate(weatherProvider);
                } else if (selection == _HeaderAction.useCurrentLocation) {
                  _useCurrentLocation(context, ref);
                } else if (selection == _HeaderAction.toggleSaved) {
                  ref.read(savedLocationsProvider.notifier).toggle(location);
                } else if (selection == _HeaderAction.settings) {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const _BlurredSheet(child: _SettingsSheet()),
                  );
                }
              },
              itemBuilder: (context) => <PopupMenuEntry<Object>>[
                if (savedLocations.isEmpty)
                  PopupMenuItem<Object>(
                    enabled: false,
                    child: Text('No saved places yet', style: TextStyle(color: colors.onSurfaceVariant)),
                  )
                else ...[
                  for (final city in savedLocations)
                    PopupMenuItem<Object>(
                      value: city,
                      child: Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 18),
                          const SizedBox(width: 10),
                          Text(city.name),
                        ],
                      ),
                    ),
                ],
                const PopupMenuDivider(),
                const PopupMenuItem<Object>(
                  value: _HeaderAction.useCurrentLocation,
                  child: Row(
                    children: [
                      Icon(Icons.my_location_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Use current location'),
                    ],
                  ),
                ),
                PopupMenuItem<Object>(
                  value: _HeaderAction.toggleSaved,
                  child: Row(
                    children: [
                      Icon(isSaved ? Icons.bookmark_remove_rounded : Icons.bookmark_add_outlined, size: 18),
                      const SizedBox(width: 10),
                      Text(isSaved ? 'Remove saved place' : 'Save this place'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<Object>(
                  value: _HeaderAction.settings,
                  child: Row(
                    children: [
                      Icon(Icons.tune_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Settings'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _HeaderGlassSurface(
            child: IconButton(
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
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                barrierColor: Colors.black.withValues(alpha: 0.32),
                builder: (_) => const _BlurredSheet(child: _CitySearchSheet()),
              ),
              icon: const Icon(Icons.search_rounded, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _useCurrentLocation(BuildContext context, WidgetRef ref) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('Turn on location services and try again.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('Location permission was not granted.');
      }
      final location = await _resolveDeviceLocation();
      ref.read(selectedLocationProvider.notifier).state = location;
      ref.invalidate(weatherProvider);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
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
            Text('APPEARANCE', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
            const SizedBox(height: 10),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_rounded)),
                ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
              ],
              selected: {themeMode},
              onSelectionChanged: (value) => ref.read(themeModeProvider.notifier).setMode(value.first),
            ),
            const SizedBox(height: 25),
            Text('TEMPERATURE UNIT', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
            const SizedBox(height: 10),
            SegmentedButton<TemperatureUnit>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: TemperatureUnit.celsius, label: Text('Celsius  °C')),
                ButtonSegment(value: TemperatureUnit.fahrenheit, label: Text('Fahrenheit  °F')),
              ],
              selected: {unit},
              onSelectionChanged: (value) => ref.read(temperatureUnitProvider.notifier).setUnit(value.first),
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
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 22, 20, bottom + 20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Find a city', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 21, fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: InputDecoration(
                hintText: 'Search city or town',
                hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.onSurfaceVariant),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              onChanged: _search,
            ),
            const SizedBox(height: 12),
            if (_loading) Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.onSurface)),
            if (_error != null) Text(_error!, style: const TextStyle(color: Color(0xFFFFC4C4))),
            if (!_loading && _error == null && _controller.text.trim().length >= 2 && _results.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('No matching cities found.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ),
            if (_results.isNotEmpty)
              SizedBox(
                height: 280,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final city = _results[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.location_city, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      title: Text(city.name, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                      subtitle: Text(city.subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      onTap: () {
                        ref.read(selectedLocationProvider.notifier).state = city;
                        ref.invalidate(weatherProvider);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
          ],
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
      title: _page == 1 ? 'MOON PHASE' : 'SUN POSITION',
      child: SizedBox(
        height: 116,
        child: PageView(
          controller: _pageController,
          physics: const PageScrollPhysics(),
          onPageChanged: (page) => setState(() => _page = page),
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 78,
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
    final left = Offset(18, size.height - 12);
    final right = Offset(size.width - 18, size.height - 12);
    final control = Offset(size.width / 2, -size.height * 0.72);
    final path = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(control.dx, control.dy, right.dx, right.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    final t = progress.clamp(0.0, 1.0);
    final x = math.pow(1 - t, 2) * left.dx +
        2 * (1 - t) * t * control.dx +
        math.pow(t, 2) * right.dx;
    final y = math.pow(1 - t, 2) * left.dy +
        2 * (1 - t) * t * control.dy +
        math.pow(t, 2) * right.dy;
    final center = Offset(x.toDouble(), y.toDouble());
    canvas.drawCircle(center, 15, Paint()..color = glowColor);
    canvas.drawCircle(center, 8, Paint()..color = sunColor);
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = sunColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SunArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.sunColor != sunColor;
}


class _WeatherWarningLine extends StatelessWidget {
  const _WeatherWarningLine({required this.items, required this.current});

  final List<HourForecast> items;
  final CurrentWeather current;

  @override
  Widget build(BuildContext context) {
    final storms = items.where((item) => item.weatherCode >= 95).toList();
    final heavyRain = items.where((item) => item.precipitationProbability >= 80).toList();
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
                    style: GoogleFonts.poppins(color: colors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w500),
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
                AnimatedContainer(
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  height: 34 * item.precipitationProbability / 100 + 3,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondary.withValues(
                      alpha: 0.18 + 0.72 * item.precipitationProbability / 100,
                    ),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  DateFormat('ha').format(item.time).toLowerCase(),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 8),
                ),
              ],),
            ),),
        ],),
      ],),
    );
  }
}


class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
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
    final rain = nextHour?.precipitationProbability;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weather conditions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('The moisture, airflow and precipitation shaping conditions outside.', style: TextStyle(color: colors.onSurfaceVariant, height: 1.45)),
        const SizedBox(height: 16),
        _InfoLine(label: 'Dew point', value: formatTemperature(context, current.value('dew_point_2m'))),
        _InfoLine(label: 'Wind speed', value: '${current.windSpeed.round()} km/h'),
        _InfoLine(label: 'Wind direction', value: '${current.value('wind_direction_10m').round()}°'),
        _InfoLine(label: 'Humidity', value: '${current.humidity}%'),
        _InfoLine(label: 'Rain chance next hour', value: rain == null ? 'Unavailable' : '$rain%'),
        _InfoLine(label: 'Precipitation', value: '${current.precipitation.toStringAsFixed(1)} mm'),
        _InfoLine(label: 'Pressure', value: '${current.value('pressure_msl').round()} hPa'),
      ],
    );

    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: () => _showForecastPopup(context, current.weatherCode, details),
      child: _WeatherCard(
        enablePopup: false,
        title: 'WEATHER CONDITIONS',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _ConditionMetric(
                    icon: Icons.water_drop_outlined,
                    label: 'DEW POINT',
                    value: formatTemperature(context, current.value('dew_point_2m')),
                    tint: colors.secondary,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _ConditionMetric(
                    icon: Icons.air_rounded,
                    label: 'WIND',
                    value: '${current.windSpeed.round()} km/h',
                    tint: colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _ConditionMetric(
                    icon: Icons.water_outlined,
                    label: 'HUMIDITY',
                    value: '${current.humidity}%',
                    tint: colors.tertiary,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _ConditionMetric(
                    icon: Icons.umbrella_outlined,
                    label: 'RAIN · NEXT HOUR',
                    value: rain == null ? '—' : '$rain%',
                    tint: const Color(0xFF55A8FF),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConditionMetric extends StatelessWidget {
  const _ConditionMetric({required this.icon, required this.label, required this.value, required this.tint});

  final IconData icon;
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.32)),
      ),
      child: Row(
        children: [
          Icon(icon, color: tint, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.45)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: TextStyle(color: colors.onSurface, fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                ),
              ],
            ),
          ),
        ],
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

    return InkWell(
      borderRadius: BorderRadius.circular(27),
      onTap: () => _showForecastPopup(context, 0, details),
      child: _WeatherCard(
        enablePopup: false,
        title: 'AIR QUALITY',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  value?.toString() ?? '—',
                  style: TextStyle(color: colors.onSurface, fontSize: 52, height: 0.98, fontWeight: FontWeight.w700, letterSpacing: -2.8),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_category(value), style: TextStyle(color: tint, fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('US AQI', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                    ],
                  ),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: tint.withValues(alpha: 0.13), shape: BoxShape.circle),
                  child: Icon(Icons.air_rounded, color: tint, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final position = ((value ?? 0).clamp(0, 300) / 300) * constraints.maxWidth;
                return SizedBox(
                  height: 13,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Row(
                        children: [
                          for (final color in const [
                            Color(0xFF36A66A),
                            Color(0xFFE2B83F),
                            Color(0xFFE58A36),
                            Color(0xFFD9534F),
                            Color(0xFF8B63B6),
                            Color(0xFF795548),
                          ])
                            Expanded(child: Container(color: color)),
                        ],
                      ),
                      Positioned(
                        left: (position - 5).clamp(0, constraints.maxWidth - 10),
                        top: -3,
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
                        color: colors.surfaceContainerLow.withValues(alpha: 0.82),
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
    final marker = (value ?? 0).clamp(0, 300) / 300;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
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
                  Text(value?.toString() ?? '—', style: TextStyle(color: colors.onSurface, fontSize: 64, height: 0.95, fontWeight: FontWeight.w300, letterSpacing: -3)),
                  const SizedBox(width: 13),
                  Padding(padding: const EdgeInsets.only(bottom: 7), child: Text(category, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w700))),
                ],),
                const SizedBox(height: 18),
                LayoutBuilder(builder: (context, constraints) => SizedBox(
                  height: 9,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Row(children: [for (final segment in scaleColors) Expanded(child: ColoredBox(color: segment))],),
                    Positioned(
                      left: (constraints.maxWidth * marker - 5).clamp(0, constraints.maxWidth - 10),
                      top: -4,
                      child: Container(width: 10, height: 17, decoration: BoxDecoration(color: colors.onSurface, borderRadius: BorderRadius.circular(5), border: Border.all(color: colors.surface, width: 2))),
                    ),
                  ],),
                ),),
                const SizedBox(height: 9),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('0 · Good', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9)),
                  Text('300+ · Hazardous', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 9)),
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
            Row(children: [
              Expanded(child: _AirDetailValue(label: 'US AQI', value: value?.toString() ?? '—', color: color)),
              const SizedBox(width: 10),
              Expanded(child: _AirDetailValue(label: 'EU AQI', value: airQuality?.values['european_aqi']?.round().toString() ?? '—', color: colors.onSurface)),
            ],),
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
    canvas.drawCircle(
      center,
      radius + 4,
      Paint()..color = lightColor.withValues(alpha: 0.12),
    );
    canvas.drawCircle(center, radius, Paint()..color = lightColor);
    final shadowOffset = (illumination * 2 * radius) *
        (waxing ? -1.0 : 1.0);
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawCircle(
      Offset(center.dx + shadowOffset, center.dy),
      radius,
      Paint()..color = shadowColor,
    );
    canvas.restore();
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = lightColor.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _MoonPhasePainter oldDelegate) =>
      oldDelegate.illumination != illumination ||
      oldDelegate.waxing != waxing ||
      oldDelegate.shadowColor != shadowColor;
}

({double elevation, double azimuth}) _solarPosition({
  required DateTime time,
  required double latitude,
  required double longitude,
}) {
  // NOAA's compact solar-position approximation. The API supplies local
  // wall-clock time; longitude determines the local standard-time meridian.
  final day = time.difference(DateTime(time.year, 1, 1)).inDays + 1;
  final hour = time.hour + time.minute / 60 + time.second / 3600;
  final timezone = time.timeZoneOffset.inMinutes / 60;
  final gamma = 2 * math.pi / 365 *
      (day - 1 + (hour - 12) / 24);
  final equationOfTime = 229.18 *
      (0.000075 +
          0.001868 * math.cos(gamma) -
          0.032077 * math.sin(gamma) -
          0.014615 * math.cos(2 * gamma) -
          0.040849 * math.sin(2 * gamma));
  final declination = 0.006918 -
      0.399912 * math.cos(gamma) +
      0.070257 * math.sin(gamma) -
      0.006758 * math.cos(2 * gamma) +
      0.000907 * math.sin(2 * gamma) -
      0.002697 * math.cos(3 * gamma) +
      0.00148 * math.sin(3 * gamma);
  final timeOffset = equationOfTime +
      4 * (longitude - timezone * 15);
  final trueSolarMinutes = (hour * 60 + timeOffset) % 1440;
  final hourAngle = (trueSolarMinutes / 4 - 180) *
      math.pi / 180;
  final lat = latitude * math.pi / 180;
  final cosZenith = (math.sin(lat) * math.sin(declination) +
          math.cos(lat) * math.cos(declination) * math.cos(hourAngle))
      .clamp(-1.0, 1.0);
  final elevation = 90 - math.acos(cosZenith) * 180 / math.pi;
  final azimuth = (math.atan2(
            math.sin(hourAngle),
            math.cos(hourAngle) * math.sin(lat) -
                math.tan(declination) * math.cos(lat),
          ) *
          180 /
          math.pi +
      180) %
      360;
  return (elevation: elevation, azimuth: azimuth);
}

class _SolarCardShadow extends StatelessWidget {
  const _SolarCardShadow({
    required this.current,
    required this.location,
    required this.dark,
  });

  final CurrentWeather current;
  final WeatherLocation location;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final sun = _solarPosition(
      time: current.time,
      latitude: location.latitude,
      longitude: location.longitude,
    );
    final elevation = sun.elevation;
    final daylight = ((elevation + 2) / 18).clamp(0.0, 1.0).toDouble();
    final cloudCover = current.value('cloud_cover').clamp(0, 100).toDouble() / 100;
    final weatherTransmission = 1 - cloudCover * 0.78;
    final strength = daylight * weatherTransmission *
        (current.isDay ? 1.0 : 0.0);
    if (strength < 0.015) return const SizedBox.shrink();

    // A low sun casts a longer, softer shadow. Its horizontal direction is
    // opposite the sun's azimuth, and its length contracts near solar noon.
    final lowSun = (1 - (elevation / 65).clamp(0.0, 1.0)).toDouble();
    final radians = sun.azimuth * math.pi / 180;
    final horizontal = (-math.sin(radians) * (12 + 40 * lowSun)).toDouble();
    final vertical = (5 + 13 * lowSun).toDouble();
    return IgnorePointer(
      child: SizedBox(
        width: 250,
        height: 30,
        child: CustomPaint(
          painter: _SolarShadowPainter(
            offset: Offset(horizontal, vertical),
            opacity: (strength * (dark ? 0.38 : 0.29)).clamp(0.0, 0.30).toDouble(),
            blur: 9 + 13 * lowSun,
          ),
        ),
      ),
    );
  }
}

class _SolarShadowPainter extends CustomPainter {
  const _SolarShadowPainter({
    required this.offset,
    required this.opacity,
    required this.blur,
  });

  final Offset offset;
  final double opacity;
  final double blur;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2) + offset;
    final rect = Rect.fromCenter(
      center: center,
      width: size.width * 0.62,
      height: 10,
    );
    final paint = Paint()
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blur)
      ..shader = RadialGradient(
        colors: [
          Colors.black.withValues(alpha: opacity),
          Colors.black.withValues(alpha: opacity * 0.55),
          Colors.transparent,
        ],
        stops: const [0, 0.48, 1],
      ).createShader(rect);
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _SolarShadowPainter oldDelegate) =>
      oldDelegate.offset != offset ||
      oldDelegate.opacity != opacity ||
      oldDelegate.blur != blur;
}

double _quadraticLerp(double start, double control, double end, double t) {
  final inverse = 1 - t;
  return inverse * inverse * start +
      2 * inverse * t * control +
      t * t * end;
}

class _FloatingWeatherBar extends StatelessWidget {
  const _FloatingWeatherBar({required this.current, required this.progress});

  final CurrentWeather current;
  final ValueListenable<double> progress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final palette = _weatherPalette(current.weatherCode, current.isDay, dark: dark);
    final temperature = formatTemperature(context, current.temperature, withUnit: false);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final statusTop = MediaQuery.paddingOf(context).top;

    return ValueListenableBuilder<double>(
      valueListenable: progress,
      builder: (context, rawProgress, _) {
        // Keep the motion tied to the scroll position, but use one restrained
        // easing curve for every property so the text and capsule travel as a
        // single object instead of appearing to catch up with one another.
        // Every property follows the same live scroll fraction. This keeps
        // the temperature, condition and pill geometry physically connected
        // to the gesture instead of waiting for separate animation stages.
        final t = rawProgress.clamp(0.0, 1.0);
        final settle = t;
        final width = ui.lerpDouble(
          screenWidth - 40,
          math.min(screenWidth - 88, 220),
          settle,
        )!;
        final left = (screenWidth - width) / 2;
        final top = ui.lerpDouble(statusTop + 89, statusTop + 8, t)!;
        final height = ui.lerpDouble(210, 46, t)!;
        final radius = ui.lerpDouble(8, 21, t)!;
        final horizontalPadding = ui.lerpDouble(2, 9, t)!;
        final textSize = ui.lerpDouble(174, 25, t)!;
        final blurProgress = Curves.easeInOutQuart.transform(
          ((rawProgress - 0.24) / 0.76).clamp(0.0, 1.0),
        );

        return Positioned(
          top: top,
          left: left,
          width: width,
          height: height,
          child: IgnorePointer(
            ignoring: rawProgress < 0.98,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: 14 * blurProgress,
                  sigmaY: 14 * blurProgress,
                  tileMode: TileMode.clamp,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    // A compact translucent glass pill keeps the scene visible
                    // while giving the small floating text enough contrast.
                    color: (dark
                            ? const Color(0xFF111C2A)
                            : const Color(0xFFFFFAF1))
                        .withValues(alpha: 0.20 * blurProgress),
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: colors.onSurface.withValues(alpha: 0.08 * blurProgress),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.045 * blurProgress),
                        blurRadius: 12 * blurProgress,
                        offset: Offset(0, 3 * blurProgress),
                      ),
                    ],
                  ),
                  child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: ui.lerpDouble(0, 8, t)!,
                        right: ui.lerpDouble(0, 148, t)!,
                        top: 0,
                        bottom: ui.lerpDouble(36, 0, t)!,
                        child: Align(
                          alignment: Alignment.center,
                          child: Text(
                          temperature,
                          maxLines: 1,
                          softWrap: false,
                          style: GoogleFonts.fraunces(
                            color: colors.onSurface,
                            fontSize: textSize,
                            height: 0.98,
                            fontWeight: FontWeight.lerp(
                              FontWeight.w400,
                              FontWeight.w800,
                              t,
                            ),
                            letterSpacing: ui.lerpDouble(-6, -1.0, t)!,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            shadows: [
                              Shadow(
                                color: palette.glow.withValues(alpha: 0.16 * (1 - t)),
                                blurRadius: ui.lerpDouble(20, 0, t)!,
                              ),
                            ],
                          ),
                          ),
                        ),
                      ),
                      Positioned(
                        // The condition takes a rightward quadratic arc as the
                        // hero collapses, rather than sliding diagonally left.
                        top: _quadraticLerp(182, 78, 13, t),
                        left: _quadraticLerp(0, width * 0.68, 78, t),
                        right: ui.lerpDouble(0, 42, t)!,
                        height: ui.lerpDouble(24, 20, t)!,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            weatherDescription(current.weatherCode),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colors.onSurface.withValues(alpha: 0.90),
                              fontSize: ui.lerpDouble(17, 12, t)!,
                              fontWeight: FontWeight.lerp(
                                FontWeight.w600,
                                FontWeight.w700,
                                t,
                              ),
                              letterSpacing: ui.lerpDouble(-0.2, 0, t)!,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Opacity(
                          opacity: settle,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: PulsarWeatherIcon(
                              weatherCode: current.weatherCode,
                              isDay: current.isDay,
                              size: 20,
                              color: palette.primary,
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
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 2, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _LocationHeader(location: location),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on_rounded,
                size: 19,
                color: colors.onSurface.withValues(alpha: 0.78),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  location.name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: colors.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.45,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(
            height: 210,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  bottom: 5,
                  child: _SolarCardShadow(
                    current: current,
                    location: location,
                    dark: dark,
                  ),
                ),

              ],
            ),
          ),
          const SizedBox(height: 1),
          const SizedBox(height: 12),
          ValueListenableBuilder<double>(
            valueListenable: collapseProgress,
            builder: (context, progress, _) {
              final fade = Curves.easeInOutCubic.transform(
                (progress / 0.34).clamp(0.0, 1.0),
              );
              return Opacity(
                opacity: 1 - fade,
                child: Transform.translate(
                  offset: Offset(0, -4 * fade),
                  child: Text(
                    'Feels like ${formatTemperature(context, current.apparentTemperature)}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant.withValues(alpha: 0.92),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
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
  const _WeatherScene({required this.weatherCode, required this.isDay});

  final int weatherCode;
  final bool isDay;

  @override
  State<_WeatherScene> createState() => _WeatherSceneState();
}

class _WeatherSceneState extends State<_WeatherScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 0.35;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _WeatherScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weatherCode != widget.weatherCode ||
        oldWidget.isDay != widget.isDay) {
      // Keep the scene continuous while its weather elements transition.
      _controller.forward(from: _controller.value);
      if (!_controller.isAnimating &&
          !MediaQuery.of(context).disableAnimations) {
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _WeatherScenePainter(
            progress: _controller.value,
            weatherCode: widget.weatherCode,
            isDay: widget.isDay,
          ),
        ),
      ),
    );
  }
}

class _WeatherScenePainter extends CustomPainter {
  const _WeatherScenePainter({
    required this.progress,
    required this.weatherCode,
    required this.isDay,
  });

  final double progress;
  final int weatherCode;
  final bool isDay;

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
    final opacity = isDay ? 0.19 : 0.15;
    final paint = Paint()..style = PaintingStyle.fill;
    final center = Offset(size.width * 0.80, size.height * 0.22);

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
          final x = (progress * size.width * 0.075 + i * size.width * 0.17) %
              size.width;
          final y = size.height * (0.70 + (i % 3) * 0.045);
          canvas.drawCircle(Offset(x, y), i.isEven ? 1.35 : 0.9, paint);
        }
      } else {
        paint.color = const Color(0xFFDCEBFF).withValues(alpha: opacity * 1.7);
        canvas.drawCircle(center, 23, paint);
        paint.color = const Color(0xFF34445F).withValues(alpha: opacity * 1.8);
        canvas.drawCircle(center + const Offset(11, -8), 21, paint);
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

    final drift = math.sin(progress * math.pi * 2) * 5;
    final cloudCenter = Offset(
      size.width * 0.79 + drift,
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

    paint.color = Colors.white.withValues(alpha: isDay ? 0.24 : 0.18);
    canvas.drawShadow(cloud, Colors.black.withValues(alpha: 0.08), 10, false);
    canvas.drawPath(cloud, paint);

    if (isSnow || isRain || isDrizzle || isStorm) {
      final count = isSnow ? 18 : isDrizzle ? 12 : 16;
      for (var i = 0; i < count; i++) {
        final x = cloudCenter.dx - 42 + (i % 6) * 17;
        final y = cloudCenter.dy + 27 + (i ~/ 6) * 17 +
            ((progress * 24 + i * 3) % 12);
        paint.color = Colors.white.withValues(
          alpha: isSnow ? 0.32 : opacity * (isStorm ? 1.5 : 1.1),
        );
        if (isSnow) {
          canvas.drawCircle(Offset(x, y), 1.8, paint);
        } else {
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = isDrizzle ? 0.9 : 1.2
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(Offset(x, y), Offset(x - 4, y + 11), paint);
          paint.style = PaintingStyle.fill;
        }
      }
      if (isStorm && progress > 0.48 && progress < 0.54) {
        final bolt = Path()
          ..moveTo(cloudCenter.dx + 9, cloudCenter.dy + 16)
          ..lineTo(cloudCenter.dx - 1, cloudCenter.dy + 37)
          ..lineTo(cloudCenter.dx + 8, cloudCenter.dy + 37)
          ..lineTo(cloudCenter.dx - 2, cloudCenter.dy + 55);
        paint
          ..color = const Color(0xFFFFE6A6).withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;
        canvas.drawPath(bolt, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherScenePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.weatherCode != weatherCode ||
      oldDelegate.isDay != isDay;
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
    return Image.network(
      url,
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

class _AnimatedWeatherIcon extends StatefulWidget {
  const _AnimatedWeatherIcon({required this.weatherCode, required this.isDay});

  final int weatherCode;
  final bool isDay;

  @override
  State<_AnimatedWeatherIcon> createState() => _AnimatedWeatherIconState();
}

class _AnimatedWeatherIconState extends State<_AnimatedWeatherIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -5 * _controller.value),
        child: Transform.scale(
          scale: 0.96 + (_controller.value * 0.08),
          child: child,
        ),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        child: PulsarWeatherIcon(
          key: ValueKey('${widget.weatherCode}-${widget.isDay}'),
          weatherCode: widget.weatherCode,
          isDay: widget.isDay,
          size: 116,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}

Future<void> _showForecastPopup(
  BuildContext context,
  int weatherCode,
  Widget content,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    showDragHandle: false,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (sheetContext) {
      final colors = Theme.of(sheetContext).colorScheme;
      final baseTheme = Theme.of(sheetContext);
      final roundedTextTheme = baseTheme.textTheme
          .apply(fontFamily: GoogleFonts.nunito().fontFamily)
          .copyWith(
            displayLarge: baseTheme.textTheme.displayLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            displayMedium: baseTheme.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            displaySmall: baseTheme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            headlineLarge: baseTheme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            headlineMedium: baseTheme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            headlineSmall: baseTheme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            titleLarge: baseTheme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            titleMedium: baseTheme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            titleSmall: baseTheme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            bodyLarge: baseTheme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            bodyMedium: baseTheme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            bodySmall: baseTheme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            labelLarge: baseTheme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            labelMedium: baseTheme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            labelSmall: baseTheme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          );
      final roundedTheme = baseTheme.copyWith(
        textTheme: roundedTextTheme,
      );
      return Theme(
        data: roundedTheme,
        child: ConstrainedBox(
          // Short detail cards stay compact; longer reports grow naturally
          // until they reach the viewport limit, then scroll internally.
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            child: Material(
              color: Colors.transparent,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.alphaBlend(colors.primary.withValues(alpha: 0.16), colors.surfaceContainerHigh),
                      colors.surfaceContainerHigh,
                      colors.surfaceContainerLow,
                    ],
                    stops: const [0, 0.38, 1],
                  ),
                  border: Border(
                    top: BorderSide(color: colors.primary.withValues(alpha: 0.34), width: 1.2),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: colors.onSurfaceVariant.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      fit: FlexFit.loose,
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
        ),
      );
    },
  );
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
    // The provider's is_day flag is hourly, not a property of the location's
    // current conditions. Explicitly render lunar symbols for clear nights.
    if (!isDay && (weatherCode == 0 || weatherCode == 1)) {
      return Icon(Icons.nights_stay_rounded, size: size, color: color);
    }
    if (!isDay && weatherCode == 2) {
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 0,
              right: 1,
              child: Icon(
                Icons.nightlight_round,
                size: size * 0.68,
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
    }
    return PulsarWeatherIcon(
      weatherCode: weatherCode,
      isDay: isDay,
      size: size,
      color: color,
    );
  }
}

class _HourlyCard extends StatefulWidget {
  const _HourlyCard({required this.items});

  final List<HourForecast> items;

  @override
  State<_HourlyCard> createState() => _HourlyCardState();
}

class _HourlyCardState extends State<_HourlyCard> {
  late final ScrollController _hourlyScrollController = ScrollController();

  @override
  void dispose() {
    _hourlyScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final items = widget.items.take(24).toList();
    if (items.isEmpty) {
      return _WeatherCard(
        title: 'HOURLY FORECAST',
        child: Text(
          'Hourly forecast is unavailable.',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
      );
    }

    final temperatures = items.map((item) => item.temperature).toList();
    final minTemp = temperatures.reduce(math.min);
    final maxTemp = temperatures.reduce(math.max);
    final range = math.max(1.0, maxTemp - minTemp);

    return _WeatherCard(
      title: 'HOURLY FORECAST',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'TEMPERATURE THROUGH THE DAY',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.65,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.swipe_rounded,
                size: 13,
                color: colors.onSurfaceVariant.withValues(alpha: 0.65),
              ),
              const SizedBox(width: 4),
              Text(
                'Swipe',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.75),
                  fontSize: 9,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 184,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const cellWidth = 72.0;
                final contentWidth = math.max(
                  constraints.maxWidth,
                  cellWidth * items.length,
                );
                return SingleChildScrollView(
                  controller: _hourlyScrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(
                    decelerationRate: ScrollDecelerationRate.fast,
                  ),
                  child: SizedBox(
                    width: contentWidth,
                    height: 184,
                    child: Stack(
                      clipBehavior: Clip.none,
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
                        for (var index = 0; index < items.length; index++)
                          _buildHourlyTimelineItem(
                            context,
                            items[index],
                            index,
                            cellWidth,
                            minTemp,
                            range,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Temperature trend',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontSize: 9,
                ),
              ),
              const Spacer(),
              Text(
                'Tap an hour for details',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.8),
                  fontSize: 9,
                ),
              ),
            ],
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
    final curveY = 126.0 - normalized * 38.0;
    final label = isCurrent ? 'Now' : DateFormat('ha').format(item.time);
    final probability = item.precipitationProbability;

    return Positioned(
      left: index * cellWidth,
      top: 0,
      width: cellWidth,
      height: 184,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showForecastPopup(
            context,
            item.weatherCode,
            _HourlyDetailsSheet(item: item, label: label),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 3,
                left: 0,
                right: 0,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isCurrent ? colors.primary : colors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              Positioned(
                top: 31,
                left: 0,
                right: 0,
                child: _HourlyWeatherIcon(
                  weatherCode: item.weatherCode,
                  isDay: item.isDay,
                  size: 27,
                  color: isCurrent ? colors.primary : colors.onSurface,
                ),
              ),
              Positioned(
                top: curveY - 17,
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
                    color: colors.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (probability >= 20)
                Positioned(
                  bottom: 5,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.water_drop_rounded,
                        size: 9,
                        color: colors.secondary,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$probability%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.secondary,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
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
    if (values.isEmpty) return;
    const cellWidth = 72.0;
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          i * cellWidth + cellWidth / 2,
          126 - ((values[i] - minValue) / range).clamp(0.0, 1.0) * 38,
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
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      canvas.drawCircle(
        point,
        i == 0 ? 4.5 : 3,
        Paint()..color = i == 0 ? color : markerColor.withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        point,
        i == 0 ? 2 : 1.3,
        Paint()..color = Colors.white.withValues(alpha: 0.95),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyTemperatureCurvePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.minValue != minValue ||
        oldDelegate.range != range ||
        oldDelegate.color != color ||
        oldDelegate.markerColor != markerColor;
  }
}

class _TemperatureTrendCard extends StatefulWidget {
  const _TemperatureTrendCard({
    required this.items,
    required this.current,
  });

  final List<HourForecast> items;
  final CurrentWeather current;

  @override
  State<_TemperatureTrendCard> createState() => _TemperatureTrendCardState();
}

class _TemperatureTrendCardState extends State<_TemperatureTrendCard> {
  int _selectedIndex = 0;

  @override
  void didUpdateWidget(covariant _TemperatureTrendCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length ||
        (widget.items.isNotEmpty &&
            oldWidget.items.first.time != widget.items.first.time)) {
      _selectedIndex = 0;
    } else if (_selectedIndex >= widget.items.length) {
      _selectedIndex = widget.items.isEmpty ? 0 : widget.items.length - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items.take(24).toList();
    if (items.length < 2) return const SizedBox.shrink();

    final index = _selectedIndex.clamp(0, items.length - 1).toInt();
    final selected = items[index];
    final colors = Theme.of(context).colorScheme;
    final minTemp = items.map((item) => item.temperature).reduce(math.min);
    final maxTemp = items.map((item) => item.temperature).reduce(math.max);
    final wind = selected.value('wind_speed_10m');

    return _WeatherCard(
      title: 'WEATHER PULSE · NEXT 24 HOURS',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatTemperature(context, selected.temperature, withUnit: false),
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 38,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.8,
                  fontFamily: GoogleFonts.poppins().fontFamily,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        index == 0 ? 'Right now' : DateFormat('EEE · h:mm a').format(selected.time),
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        weatherDescription(selected.weatherCode),
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${selected.precipitationProbability}%',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text('RAIN CHANCE', style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 9,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w700,
                  ),),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                _PulseLegend(color: colors.primary, label: 'TEMPERATURE'),
                const Spacer(),
                const _PulseLegend(color: Color(0xFF65B9D1), label: 'RAIN'),
                const Spacer(),
                Icon(Icons.air_rounded, size: 13, color: colors.tertiary),
                const SizedBox(width: 4),
                Text(
                  '${wind.round()} km/h WIND',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 9,
                    letterSpacing: 0.55,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 178,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 46.0;
                final chartWidth = math.max(
                  constraints.maxWidth,
                  (items.length - 1) * spacing + 30,
                );
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: chartWidth,
                    height: 178,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) {
                        final usableWidth = chartWidth - 30;
                        final next = ((details.localPosition.dx - 15) /
                                usableWidth * (items.length - 1))
                            .round()
                            .clamp(0, items.length - 1)
                            .toInt();
                        setState(() => _selectedIndex = next);
                      },
                      child: CustomPaint(
                        painter: _WeatherPulsePainter(
                          items: items,
                          selectedIndex: index,
                          minTemperature: minTemp - (maxTemp - minTemp < 2 ? 2 : 1),
                          maxTemperature: maxTemp + (maxTemp - minTemp < 2 ? 2 : 1),
                          temperatureColor: colors.primary,
                          temperatureFill: colors.primaryContainer,
                          rainColor: const Color(0xFF65B9D1),
                          windColor: colors.tertiary,
                          gridColor: colors.outlineVariant,
                          textColor: colors.onSurfaceVariant,
                          markerColor: colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Row(
            children: [
              Icon(Icons.touch_app_rounded, size: 14, color: colors.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Select any point to read the changing conditions',
                  style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
                ),
              ),
              Text(
                '${formatTemperature(context, minTemp, withUnit: false)} — ${formatTemperature(context, maxTemp, withUnit: false)}',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PulseLegend extends StatelessWidget {
  const _PulseLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 9,
        letterSpacing: 0.55,
        fontWeight: FontWeight.w700,
      ),),
    ],
  );
}

class _WeatherPulsePainter extends CustomPainter {
  const _WeatherPulsePainter({
    required this.items,
    required this.selectedIndex,
    required this.minTemperature,
    required this.maxTemperature,
    required this.temperatureColor,
    required this.temperatureFill,
    required this.rainColor,
    required this.windColor,
    required this.gridColor,
    required this.textColor,
    required this.markerColor,
  });

  final List<HourForecast> items;
  final int selectedIndex;
  final double minTemperature;
  final double maxTemperature;
  final Color temperatureColor;
  final Color temperatureFill;
  final Color rainColor;
  final Color windColor;
  final Color gridColor;
  final Color textColor;
  final Color markerColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 15.0;
    const right = 15.0;
    const top = 18.0;
    const rainBase = 139.0;
    const labelY = 157.0;
    final width = size.width - left - right;
    final step = width / (items.length - 1);
    const tempHeight = 83.0;
    final span = (maxTemperature - minTemperature).abs().clamp(0.1, 1000).toDouble();

    final points = <Offset>[];
    for (var i = 0; i < items.length; i++) {
      final normalized = ((items[i].temperature - minTemperature) / span)
          .clamp(0.0, 1.0).toDouble();
      points.add(Offset(left + step * i, top + tempHeight * (1 - normalized)));
    }

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = top + tempHeight * i / 2;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), gridPaint);
    }

    final curve = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final middle = (a.dx + b.dx) / 2;
      curve.cubicTo(middle, a.dy, middle, b.dy, b.dx, b.dy);
    }
    final area = Path.from(curve)
      ..lineTo(points.last.dx, rainBase - 8)
      ..lineTo(points.first.dx, rainBase - 8)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, top),
          const Offset(0, rainBase),
          [
            temperatureFill.withValues(alpha: 0.52),
            temperatureFill.withValues(alpha: 0.015),
          ],
        ),
    );
    canvas.drawPath(
      curve,
      Paint()
        ..color = temperatureColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < items.length; i++) {
      final x = points[i].dx;
      final probability = items[i].precipitationProbability.clamp(0, 100);
      final barHeight = probability / 100 * 28;
      final isSelected = i == selectedIndex;
      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 4, rainBase - barHeight, 8, barHeight),
        const Radius.circular(5),
      );
      canvas.drawRRect(
        barRect,
        Paint()..color = rainColor.withValues(alpha: probability == 0 ? 0.10 : 0.28 + probability / 180),
      );

      final wind = items[i].value('wind_speed_10m').clamp(0, 80);
      final dashLength = 4 + wind / 80 * 8;
      final flowPaint = Paint()
        ..color = windColor.withValues(alpha: isSelected ? 0.95 : 0.45)
        ..strokeWidth = isSelected ? 2 : 1.3
        ..strokeCap = StrokeCap.round;
      final flowY = 116.0 + (i.isEven ? 0 : 4);
      canvas.drawLine(Offset(x - dashLength / 2, flowY), Offset(x + dashLength / 2, flowY), flowPaint);
      canvas.drawCircle(points[i], isSelected ? 5.2 : 2.2, Paint()..color = isSelected ? markerColor : temperatureColor);
      if (isSelected) {
        canvas.drawCircle(
          points[i],
          8,
          Paint()
            ..color = temperatureColor.withValues(alpha: 0.16)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
      }

      if (i % 3 == 0 || i == items.length - 1) {
        final label = TextPainter(
          text: TextSpan(
            text: DateFormat('ha').format(items[i].time).toLowerCase(),
            style: TextStyle(
              color: textColor,
              fontSize: 9,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        label.paint(canvas, Offset(x - label.width / 2, labelY));
      }
    }

    final selectedX = points[selectedIndex].dx;
    canvas.drawLine(
      Offset(selectedX, top - 5),
      Offset(selectedX, rainBase + 3),
      Paint()
        ..color = temperatureColor.withValues(alpha: 0.48)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      Offset(selectedX, rainBase + 3),
      3,
      Paint()..color = rainColor,
    );
  }

  @override
  bool shouldRepaint(covariant _WeatherPulsePainter oldDelegate) =>
      oldDelegate.items != items ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.minTemperature != minTemperature ||
      oldDelegate.maxTemperature != maxTemperature ||
      oldDelegate.temperatureColor != temperatureColor;
}

class _HourlyDetailsSheet extends StatelessWidget {
  const _HourlyDetailsSheet({required this.item, required this.label});

  final HourForecast item;
  final String label;

  @override
  Widget build(BuildContext context) {
    final metrics = <(String, String, IconData)>[
      ('Feels like', formatTemperature(context, item.value('apparent_temperature')), Icons.thermostat_outlined),
      ('Humidity', '${item.value('relative_humidity_2m').round()}%', Icons.water_drop_outlined),
      ('Rain chance', '${item.precipitationProbability}%', Icons.umbrella_outlined),
      ('Wind', '${item.value('wind_speed_10m').round()} km/h', Icons.air_rounded),
      ('Wind gusts', '${item.value('wind_gusts_10m').round()} km/h', Icons.air),
      ('UV index', item.value('uv_index').toStringAsFixed(1), Icons.wb_sunny_outlined),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label == 'Now' ? 'Current hour' : DateFormat('EEEE, h a').format(item.time),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              weatherDescription(item.weatherCode),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.72),
                    Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: 0.48),
                  ],
                ),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                children: [
                  PulsarWeatherIcon(
                    weatherCode: item.weatherCode,
                    size: 54,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatTemperature(context, item.temperature, withUnit: false),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 48,
                            height: 1,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Feels like ${formatTemperature(context, item.value('apparent_temperature'))}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_outward_rounded,
                    color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                    size: 18,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.4,
              children: [
                for (final metric in metrics)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      children: [
                        Icon(metric.$3, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 18),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(metric.$2, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                              Text(metric.$1, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.items});

  final List<DayForecast> items;

  @override
  Widget build(BuildContext context) {
    return _WeatherCard(
      title: '7-DAY FORECAST',
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.42), height: 16),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _showForecastPopup(
                context,
                items[i].weatherCode,
                _DailyDetailsSheet(item: items[i], isToday: i == 0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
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
                      size: 24,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 14),
                    Text(
                      formatTemperature(context, items[i].minTemperature, withUnit: false),
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                    Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 18),
                  ],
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
  const _DailyDetailsSheet({required this.item, required this.isToday});

  final DayForecast item;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    DateTime? parse(String? value) =>
        value == null ? null : DateTime.tryParse(value);
    final sunrise = parse(item.sunrise);
    final sunset = parse(item.sunset);
    final metrics = <(String, String, IconData)>[
      ('Rain chance', '${item.value('precipitation_probability_max').round()}%', Icons.umbrella_outlined),
      ('Rain amount', '${item.value('precipitation_sum').toStringAsFixed(1)} mm', Icons.water_drop_outlined),
      ('Max wind', '${item.value('wind_speed_10m_max').round()} km/h', Icons.air_rounded),
      ('UV index', item.value('uv_index_max').toStringAsFixed(1), Icons.wb_sunny_outlined),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isToday ? 'Today' : DateFormat('EEEE, MMM d').format(item.date),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              weatherDescription(item.weatherCode),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.thermostat_rounded, color: Theme.of(context).colorScheme.tertiary, size: 28),
                const SizedBox(width: 9),
                Text(
                  formatTemperature(context, item.minTemperature, withUnit: false),
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 27, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 12),
                Text(
                  formatTemperature(context, item.maxTemperature, withUnit: false),
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 38, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            if (sunrise != null || sunset != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  if (sunrise != null)
                    Expanded(child: _SunTimeTile(label: 'Sunrise', time: sunrise, icon: Icons.wb_twilight_rounded)),
                  if (sunset != null)
                    Expanded(child: _SunTimeTile(label: 'Sunset', time: sunset, icon: Icons.nights_stay_outlined)),
                ],
              ),
            ],
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.4,
              children: [
                for (final metric in metrics)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      children: [
                        Icon(metric.$3, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 18),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(metric.$2, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                              Text(metric.$1, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
            Text(DateFormat('h:mm a').format(time), style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    );
  }
}

class _DetailsEntryCard extends StatelessWidget {
  const _DetailsEntryCard({required this.current, required this.airQuality});

  final CurrentWeather current;
  final AirQuality? airQuality;

  @override
  Widget build(BuildContext context) {
    final aqi = airQuality?.values['us_aqi'];
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _WeatherDetailsPage(
            current: current,
            airQuality: airQuality,
          ),
        ),
      ),
      child: _WeatherCard(
        title: 'WEATHER DETAILS',
        enablePopup: false,
        child: Row(
          children: [
            Icon(Icons.tune_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 25),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Explore all conditions', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    aqi == null ? 'Humidity, wind, UV and more' : 'Air quality index ${aqi.round()} · Humidity, wind and more',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 16),
          ],
        ),
      ),
    );
  }
}

class _WeatherDetailsPage extends StatelessWidget {
  const _WeatherDetailsPage({required this.current, required this.airQuality});
  final CurrentWeather current;
  final AirQuality? airQuality;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final aqi = airQuality?.values['us_aqi'];
    final aqiLabel = aqi == null ? 'Unavailable' : aqi <= 50 ? 'Good' : aqi <= 100 ? 'Moderate' : aqi <= 150 ? 'Sensitive groups' : aqi <= 200 ? 'Unhealthy' : 'Very unhealthy';
    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFF2F6FA),
      body: Stack(children: [
        Positioned(top: -120, left: -80, right: -80, height: 420, child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(colors: dark ? [const Color(0xFF19415D).withValues(alpha: 0.75), Colors.transparent] : [const Color(0xFFB8DDF8).withValues(alpha: 0.85), Colors.transparent]))))),
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(pinned: true, title: const Text('Weather details'), backgroundColor: (dark ? Colors.black : const Color(0xFFF2F6FA)).withValues(alpha: 0.84), surfaceTintColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate(
                  [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: dark ? const [Color(0xFF173348), Color(0xFF090F16)] : const [Color(0xFFD9EDFC), Color(0xFFFFFFFF)]),
                    border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Text('LIVE CONDITIONS', style: TextStyle(color: c.onSurfaceVariant, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.3)), const Spacer(), Icon(Icons.schedule_rounded, size: 13, color: c.onSurfaceVariant), const SizedBox(width: 5), Text(DateFormat('h:mm a').format(current.time), style: TextStyle(color: c.onSurfaceVariant, fontSize: 11))]),
                    const SizedBox(height: 22),
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(formatTemperature(context, current.temperature, withUnit: false), style: TextStyle(color: c.onSurface, fontSize: 76, height: 0.95, fontWeight: FontWeight.w200, letterSpacing: -5)),
                        const SizedBox(height: 8),
                        Text(weatherDescription(current.weatherCode), style: TextStyle(color: c.onSurface, fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(DateFormat('EEEE, d MMMM').format(current.time), style: TextStyle(color: c.onSurfaceVariant, fontSize: 12)),
                      ],),),
                      PulsarWeatherIcon(weatherCode: current.weatherCode, isDay: current.isDay, size: 100, color: c.onSurfaceVariant),
                    ],),
                    const SizedBox(height: 22),
                    Divider(color: c.outlineVariant.withValues(alpha: 0.5)),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: _DetailsHeroStat(icon: Icons.thermostat_rounded, label: 'FEELS LIKE', value: formatTemperature(context, current.apparentTemperature))),
                      Container(width: 1, height: 38, color: c.outlineVariant),
                      const SizedBox(width: 16),
                      Expanded(child: _DetailsHeroStat(icon: Icons.air_rounded, label: 'AIR QUALITY', value: aqi?.round().toString() ?? '—', subtitle: aqiLabel)),
                    ],),
                  ],),
                ),
                const SizedBox(height: 28),
                const _DetailsSectionHeading(eyebrow: 'THE FEEL OF THE AIR', title: 'Comfort', subtitle: 'How the weather interacts with your body.'),
                const SizedBox(height: 13),
                 _DetailsGrid(current: current, airQuality: airQuality, section: _DetailsGroup.comfort),
                const SizedBox(height: 26),
                const _DetailsSectionHeading(eyebrow: 'MOVEMENT & WATER', title: 'Wind and rain', subtitle: 'What is moving through your local atmosphere.'),
                const SizedBox(height: 13),
                 _DetailsGrid(current: current, airQuality: airQuality, section: _DetailsGroup.wind),
                const SizedBox(height: 26),
                const _DetailsSectionHeading(eyebrow: 'ABOVE THE HORIZON', title: 'Atmosphere', subtitle: 'Clouds, pressure and visibility conditions.'),
                const SizedBox(height: 13),
                 _DetailsGrid(current: current, airQuality: airQuality, section: _DetailsGroup.atmosphere),
                const SizedBox(height: 26),
                const _DetailsSectionHeading(eyebrow: 'WHAT YOU BREATHE', title: 'Air quality', subtitle: 'Measured pollutants and the overall air-quality index.'),
                const SizedBox(height: 13),
                 _DetailsGrid(current: current, airQuality: airQuality, section: _DetailsGroup.air),
                const SizedBox(height: 12),
                Text(
                  'Measurements are supplied by Open-Meteo. Some values may be unavailable or model-estimated.',
                  style: TextStyle(
                    color: c.onSurfaceVariant,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
                  ],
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

class _DetailsHeroStat extends StatelessWidget {
  const _DetailsHeroStat({required this.icon, required this.label, required this.value, this.subtitle});
  final IconData icon;
  final String label;
  final String value;
  final String? subtitle;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Row(children: [
      Icon(icon, size: 19, color: c.onSurfaceVariant),
      const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: c.onSurfaceVariant, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.7)),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(color: c.onSurface, fontSize: 20, fontWeight: FontWeight.w700)),
        if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.onSurfaceVariant, fontSize: 9),),
      ],),),
    ],);
  }
}

class _DetailsSectionHeading extends StatelessWidget {
  const _DetailsSectionHeading({required this.eyebrow, required this.title, required this.subtitle});
  final String eyebrow;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(eyebrow, style: TextStyle(color: c.primary, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
      const SizedBox(height: 4),
      Text(title, style: TextStyle(color: c.onSurface, fontSize: 23, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
      const SizedBox(height: 3),
      Text(subtitle, style: TextStyle(color: c.onSurfaceVariant, fontSize: 11),),
    ],);
  }
}

enum _DetailsGroup { comfort, wind, atmosphere, air }

class _DetailsGrid extends StatelessWidget {
  const _DetailsGrid({required this.current, required this.airQuality, required this.section});
  final CurrentWeather current;
  final AirQuality? airQuality;
  final _DetailsGroup section;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    String value(String key, String unit, {int decimals = 0}) {
      final raw = current.values[key];
      if (raw == null) return '—';
      return (decimals == 0 ? raw.round().toString() : raw.toStringAsFixed(decimals)) + unit;
    }

    final metrics = switch (section) {
      _DetailsGroup.comfort => <(String, String, String, IconData)>[
        ('Feels like', formatTemperature(context, current.apparentTemperature), 'Perceived temperature', Icons.thermostat_rounded),
        ('Humidity', '${current.humidity}%', 'Relative moisture in the air', Icons.water_drop_outlined),
        ('Dew point', formatTemperature(context, current.value('dew_point_2m')), 'When air becomes saturated', Icons.grain_rounded),
        ('UV index', value('uv_index', '', decimals: 1), 'Ultraviolet radiation strength', Icons.wb_sunny_outlined),
      ],
      _DetailsGroup.wind => <(String, String, String, IconData)>[
        ('Wind speed', '${current.windSpeed.round()} km/h', 'Wind at standard height', Icons.air_rounded),
        ('Wind gusts', value('wind_gusts_10m', ' km/h'), 'Short bursts of stronger wind', Icons.cyclone_rounded),
        ('Direction', value('wind_direction_10m', '°'), 'Degrees clockwise from north', Icons.explore_outlined),
        ('Precipitation', value('precipitation', ' mm', decimals: 1), 'Recent precipitation amount', Icons.grain_rounded),
      ],
      _DetailsGroup.atmosphere => <(String, String, String, IconData)>[
        ('Cloud cover', value('cloud_cover', '%'), 'Share of sky covered by clouds', Icons.cloud_outlined),
        ('Pressure', value('pressure_msl', ' hPa'), 'Sea-level atmospheric pressure', Icons.speed_rounded),
        ('Visibility', value('visibility', ' km', decimals: 1), 'Horizontal visibility', Icons.visibility_outlined),
      ],
      _DetailsGroup.air => <(String, String, String, IconData)>[
        if (airQuality?.values['us_aqi'] != null) ('US AQI', airQuality!.values['us_aqi']!.round().toString(), 'Overall air-quality index', Icons.air_rounded),
        if (airQuality?.values['pm2_5'] != null) ('PM2.5', '${airQuality!.values['pm2_5']!.toStringAsFixed(1)} µg/m³', 'Fine inhalable particles', Icons.blur_on_rounded),
        if (airQuality?.values['pm10'] != null) ('PM10', '${airQuality!.values['pm10']!.toStringAsFixed(1)} µg/m³', 'Coarse inhalable particles', Icons.grain_rounded),
        if (airQuality?.values['ozone'] != null) ('Ozone', '${airQuality!.values['ozone']!.toStringAsFixed(1)} µg/m³', 'Ground-level ozone', Icons.wb_sunny_outlined),
        if (airQuality?.values['nitrogen_dioxide'] != null) ('Nitrogen dioxide', '${airQuality!.values['nitrogen_dioxide']!.toStringAsFixed(1)} µg/m³', 'Traffic-related pollutant', Icons.factory_outlined),
        if (airQuality?.values['sulphur_dioxide'] != null) ('Sulfur dioxide', '${airQuality!.values['sulphur_dioxide']!.toStringAsFixed(1)} µg/m³', 'Combustion-related pollutant', Icons.cloud_outlined),
        if (airQuality?.values['carbon_monoxide'] != null) ('Carbon monoxide', '${airQuality!.values['carbon_monoxide']!.toStringAsFixed(1)} µg/m³', 'Combustion-related gas', Icons.local_fire_department_outlined),
        if (airQuality?.values['european_aqi'] != null) ('European AQI', airQuality!.values['european_aqi']!.round().toString(), 'European air-quality index', Icons.public_rounded),
      ],
    };

    if (metrics.isEmpty) {
      return Container(width: double.infinity, padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.outlineVariant.withValues(alpha: 0.35))), child: Text('Air-quality measurements are not available right now.', style: TextStyle(color: c.onSurfaceVariant, fontSize: 12),),);
    }

    return LayoutBuilder(builder: (context, constraints) {
      final width = (constraints.maxWidth - 10) / 2;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final metric in metrics)
          SizedBox(width: width, child: Container(
            constraints: const BoxConstraints(minHeight: 116),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.outlineVariant.withValues(alpha: 0.35))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Icon(metric.$4, size: 17, color: c.primary), const Spacer(), Icon(Icons.more_horiz_rounded, size: 17, color: c.onSurfaceVariant.withValues(alpha: 0.55))]),
              const SizedBox(height: 12),
              Text(metric.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.onSurface, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
              const SizedBox(height: 3),
              Text(metric.$1, style: TextStyle(color: c.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(metric.$3, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.onSurfaceVariant.withValues(alpha: 0.8), fontSize: 9, height: 1.25),),
            ],),
          ),),
      ],);
    },);
  }
}

class _BlurredSheet extends StatelessWidget {
  const _BlurredSheet({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.94, end: 1),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          builder: (context, value, content) => Transform.translate(
            offset: Offset((1 - value) * 18, (1 - value) * 26),
            child: Transform.scale(scale: value, alignment: Alignment.bottomCenter, child: content),
          ),
          child: ColoredBox(
            color: colors.surfaceContainerHigh.withValues(alpha: 0.88),
            child: child,
          ),
        ),
      ),
    );
  }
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
    final card = Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.34), width: 0.8),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(19, 18, 19, 19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(title, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800))),
              if (enablePopup) Icon(Icons.north_east_rounded, size: 14, color: colors.onSurfaceVariant.withValues(alpha: 0.55)),
            ],),
            const SizedBox(height: 17),
            child,
          ],
        ),
      ),
    );

    if (!enablePopup) return card;
    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: () => _showForecastPopup(
        context,
        0,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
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
      ),
      child: card,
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
