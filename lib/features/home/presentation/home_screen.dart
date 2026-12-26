
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

import '../../weather/data/geocoding_service.dart';
import '../../weather/data/weather_location.dart';

import '../../weather/application/weather_providers.dart';
import '../../weather/data/weather_models.dart';
import '../../radar/presentation/radar_screen.dart';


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

_WeatherPalette _weatherPalette(int code, bool isDay) {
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

ThemeData _weatherReactiveTheme(
  ThemeData base,
  CurrentWeather? current, {
  int? weatherCode,
  bool isDay = true,
}) {
  if (current == null && weatherCode == null) return base;
  final palette = _weatherPalette(
    current?.weatherCode ?? weatherCode!,
    current?.isDay ?? isDay,
  );
  final dark = base.brightness == Brightness.dark;
  final original = base.colorScheme;
  Color tint(Color color, double amount) =>
      Color.lerp(dark ? const Color(0xFF101B2B) : Colors.white, color, amount)!;
  final scheme = original.copyWith(
    primary: palette.primary,
    onPrimary: dark ? const Color(0xFF101522) : Colors.white,
    primaryContainer: tint(palette.primary, dark ? 0.34 : 0.19),
    onPrimaryContainer: dark ? Colors.white : palette.deep,
    secondary: palette.secondary,
    onSecondary: dark ? const Color(0xFF071522) : Colors.white,
    secondaryContainer: tint(palette.secondary, dark ? 0.27 : 0.16),
    onSecondaryContainer: dark ? Colors.white : palette.deep,
    tertiary: palette.tertiary,
    onTertiary: dark ? const Color(0xFF171321) : Colors.white,
    tertiaryContainer: tint(palette.tertiary, dark ? 0.24 : 0.15),
    onTertiaryContainer: dark ? Colors.white : palette.deep,
    surface: tint(palette.deep, dark ? 0.34 : 0.055),
    surfaceContainerLowest: tint(palette.deep, dark ? 0.25 : 0.025),
    surfaceContainerLow: tint(palette.deep, dark ? 0.39 : 0.065),
    surfaceContainer: tint(palette.deep, dark ? 0.47 : 0.085),
    surfaceContainerHigh: tint(palette.deep, dark ? 0.56 : 0.11),
    surfaceContainerHighest: tint(palette.deep, dark ? 0.64 : 0.15),
    outlineVariant: Color.lerp(original.outlineVariant, palette.secondary, 0.42)!,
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
    final atmosphere = _weatherPalette(weatherCode, isDay).primary;
    final base = isDark ? const Color(0xFF000000) : const Color(0xFFEAF6FF);
    final horizon = isDark
        ? Color.lerp(base, atmosphere, 0.62)!
        : Color.lerp(atmosphere, const Color(0xFFF3FAFF), 0.52)!;

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeInOutCubic,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                isDark ? Color.lerp(base, atmosphere, 0.98)! : atmosphere,
                isDark ? Color.lerp(base, atmosphere, 0.62)! : horizon,
                isDark ? base : const Color(0xFFEAF6FF),
              ],
              stops: const [0, 0.48, 1],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: isDay ? 0.40 : 0.31,
              child: _WeatherScene(
                weatherCode: weatherCode,
                isDay: isDay,
              ),
            ),
          ),
        ),
        child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 190,
          child: IgnorePointer(
            child: ClipRect(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.white, Colors.transparent],
                  stops: [0, 0.48, 1],
                ).createShader(bounds),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32, tileMode: TileMode.clamp),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          (isDark ? const Color(0xFF07111D) : const Color(0xFFF7FBFF)).withValues(alpha: 0.28),
                          (isDark ? const Color(0xFF07111D) : const Color(0xFFF7FBFF)).withValues(alpha: 0.13),
                          Colors.transparent,
                        ],
                        stops: const [0, 0.58, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<WeatherLocation> _resolveDeviceLocation() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw Exception('Location permission was not granted.');
  }
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw Exception('Turn on location services and try again.');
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
      name: 'Current area',
      country: '',
      latitude: position.latitude,
      longitude: position.longitude,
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
  bool _locationCompact = false;
  bool _startupLocationRequested = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestStartupLocation();
    });
  }

  Future<void> _requestStartupLocation() async {
    if (_startupLocationRequested || !mounted) return;
    _startupLocationRequested = true;
    final initialSelection = ref.read(selectedLocationProvider);
    try {
      final location = await _resolveDeviceLocation();
      if (!mounted || !identical(ref.read(selectedLocationProvider), initialSelection)) {
        return;
      }
      ref.read(selectedLocationProvider.notifier).state = location;
      ref.invalidate(weatherProvider);
    } catch (_) {
      // A denied permission or disabled location service must not block
      // access to the last selected city or the weather dashboard.
    }
  }

  void _handleScroll() {
    final compact = _scrollController.hasClients &&
        _scrollController.offset > 28;
    if (compact != _locationCompact && mounted) {
      setState(() => _locationCompact = compact);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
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
      floatingActionButton: weather.hasValue
          ? Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: MediaQuery.sizeOf(context).width - 32,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _FloatingLocationPill(
                      location: ref.watch(selectedLocationProvider),
                      compact: _locationCompact,
                    ),
                    _LocationHeader(
                      location: ref.watch(selectedLocationProvider),
                    ),
                  ],
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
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
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const ClampingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _CurrentConditionsHeaderDelegate(
                          current: snapshot.current,
                          location: ref.watch(selectedLocationProvider),
                          topInset: MediaQuery.paddingOf(context).top,
                          isDark: Theme.of(context).brightness == Brightness.dark,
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
                        child: _ComfortAirCard(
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
                        delay: const Duration(milliseconds: 125),
                        child: _WindHumidityRainCard(
                          current: snapshot.current,
                          nextHour: snapshot.hourly.length > 1 ? snapshot.hourly[1] : null,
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
                        delay: const Duration(milliseconds: 155),
                        child: _TemperatureTrendCard(
                          items: snapshot.hourly,
                          current: snapshot.current,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 145),
                        child: _WeatherAlertCard(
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
                            Expanded(
                              child: _EntranceMotion(
                                delay: const Duration(milliseconds: 320),
                                child: _MoonPhaseCard(
                                  time: snapshot.current.time,
                                ),
                              ),
                            ),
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
                          const SizedBox(height: 16),
                          _EntranceMotion(
                            delay: const Duration(milliseconds: 320),
                            child: _MoonPhaseCard(
                              time: snapshot.current.time,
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
      duration: const Duration(milliseconds: 640),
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
      builder: (context, constraints) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final cardWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : screenWidth;
        final isCompactCard = cardWidth < screenWidth * 0.72;
        final direction = isCompactCard
            ? (widget.delay.inMilliseconds ~/ 40).isEven
                ? -1.0
                : 1.0
            : 0.0;
        final travel = (cardWidth * 0.022).clamp(7.0, 13.0).toDouble();

        // SlideTransition offsets are fractions of the child's own size.
        // Dividing a vertical offset by the card width made full-width cards
        // move only 1–3 px because their height is much smaller than width.
        // Use a height-relative fraction vertically and a width-relative
        // distance horizontally so both directions remain perceptible.
        final beginOffset = isCompactCard
            ? Offset(direction * travel / math.max(cardWidth, 1), 0)
            : const Offset(0, 0.085);
        final beginScale = (1 - (cardWidth / screenWidth) * 0.028)
            .clamp(0.965, 0.982)
            .toDouble();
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

class _FloatingLocationPill extends StatelessWidget {
  const _FloatingLocationPill({
    required this.location,
    required this.compact,
  });

  final WeatherLocation location;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _HeaderGlassSurface(
      rounded: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        width: compact ? 48 : null,
        height: 48,
        padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 15),
        child: compact
            ? Icon(Icons.location_on_rounded, color: colors.onSurface, size: 20)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on_rounded, color: colors.onSurface, size: 18),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: Text(
                      location.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

enum _HeaderAction { useCurrentLocation, toggleSaved }

class _HeaderGlassSurface extends StatelessWidget {
  const _HeaderGlassSurface({required this.child, this.rounded = false});

  final Widget child;
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(rounded ? 28 : 100),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14, tileMode: TileMode.clamp),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.075),
            borderRadius: rounded ? BorderRadius.circular(28) : null,
            shape: rounded ? BoxShape.rectangle : BoxShape.circle,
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

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HeaderGlassSurface(
          child: IconButton(
          tooltip: 'Search city',
          style: IconButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: colors.onSurface,
            fixedSize: const Size(48, 48),
          ),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            barrierColor: Colors.black.withValues(alpha: 0.32),
            builder: (_) => const _BlurredSheet(child: _CitySearchSheet()),
          ),
          icon: const Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(width: 8),
        _HeaderGlassSurface(
          child: PopupMenuButton<Object>(
          tooltip: 'More location options',
          icon: const Icon(Icons.more_horiz_rounded),
          style: IconButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: colors.onSurface,
            fixedSize: const Size(48, 48),
          ),
          color: colors.surfaceContainerHigh,
          onSelected: (selection) {
            if (selection is WeatherLocation) {
              ref.read(selectedLocationProvider.notifier).state = selection;
              ref.invalidate(weatherProvider);
            } else if (selection == _HeaderAction.useCurrentLocation) {
              _useCurrentLocation(context, ref);
            } else if (selection == _HeaderAction.toggleSaved) {
              ref.read(savedLocationsProvider.notifier).toggle(location);
            }
          },
          itemBuilder: (context) => <PopupMenuEntry<Object>>[
            if (savedLocations.isEmpty)
              PopupMenuItem<Object>(
                enabled: false,
                child: Text(
                  'No saved places yet',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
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
                  Icon(
                    isSaved ? Icons.bookmark_remove_rounded : Icons.bookmark_add_outlined,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(isSaved ? 'Remove saved place' : 'Save this place'),
                ],
              ),
            ),
          ],
          ),
        ),
      ],
    );
  }

  Future<void> _useCurrentLocation(BuildContext context, WidgetRef ref) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        throw Exception('Turn on location services and try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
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


class _DayNightCycleCard extends StatelessWidget {
  const _DayNightCycleCard({required this.current, required this.day});

  final CurrentWeather current;
  final DayForecast? day;

  @override
  Widget build(BuildContext context) {
    final sunrise = day?.sunrise == null ? null : DateTime.tryParse(day!.sunrise!);
    final sunset = day?.sunset == null ? null : DateTime.tryParse(day!.sunset!);
    final now = current.time;
    final valid = sunrise != null && sunset != null && sunset.isAfter(sunrise);
    final progress = valid
        ? now.difference(sunrise).inSeconds /
            sunset.difference(sunrise).inSeconds
        : 0.5;
    final position = progress.clamp(0.0, 1.0).toDouble();
    final daylight = valid ? sunset.difference(sunrise) : Duration.zero;
    final remaining = valid && now.isBefore(sunset)
        ? sunset.difference(now)
        : Duration.zero;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.32),
        builder: (_) => _BlurredSheet(child: _SunInformationSheet(
          sunrise: sunrise, sunset: sunset, current: now, isDay: current.isDay,
          progress: position,
          daylight: daylight,
        ),),
      ),
      child: _WeatherCard(
        title: 'SUN POSITION',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.wb_sunny_rounded, color: colors.tertiary, size: 22),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    current.isDay ? 'The sun is above the horizon' : 'The sun is below the horizon',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(Icons.open_in_full_rounded, color: colors.onSurfaceVariant, size: 17),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 116,
              width: double.infinity,
              child: CustomPaint(
                painter: _SunArcPainter(
                  progress: position,
                  trackColor: colors.outlineVariant,
                  sunColor: const Color(0xFFFFC45C),
                  glowColor: const Color(0xFFFFC45C).withValues(alpha: 0.18),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SunTimeTile(
                  label: 'SUNRISE',
                  time: sunrise ?? now,
                  icon: Icons.wb_twilight_rounded,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      valid && current.isDay
                          ? '${remaining.inHours}h ${remaining.inMinutes.remainder(60)}m left'
                          : valid
                              ? '${daylight.inHours}h daylight'
                              : 'Solar times unavailable',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'SUNSET  ${sunset == null ? '—' : DateFormat('h:mm a').format(sunset)}',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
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
    canvas.drawCircle(center, 21, Paint()..color = glowColor);
    canvas.drawCircle(center, 12, Paint()..color = sunColor);
    canvas.drawCircle(
      center,
      15,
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

class _SunInformationSheet extends StatelessWidget {
  const _SunInformationSheet({
    required this.sunrise,
    required this.sunset,
    required this.current,
    required this.isDay,
    required this.progress,
    required this.daylight,
  });

  final DateTime? sunrise;
  final DateTime? sunset;
  final DateTime current;
  final bool isDay;
  final double progress;
  final Duration daylight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    String time(DateTime? value) =>
        value == null ? 'Unavailable' : DateFormat('h:mm a').format(value);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sun details', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              isDay ? 'Daylight is in progress.' : 'The sun is currently below the horizon.',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 145,
              child: CustomPaint(
                size: const Size(double.infinity, 145),
                painter: _SunArcPainter(
                  progress: progress,
                  trackColor: colors.outlineVariant,
                  sunColor: const Color(0xFFFFC45C),
                  glowColor: const Color(0xFFFFC45C).withValues(alpha: 0.18),
                ),
              ),
            ),
            _InfoLine(label: 'Sunrise', value: time(sunrise)),
            _InfoLine(label: 'Sunset', value: time(sunset)),
            _InfoLine(
              label: 'Daylight duration',
              value: daylight == Duration.zero
                  ? 'Unavailable'
                  : '${daylight.inHours}h ${daylight.inMinutes.remainder(60)}m',
            ),
            _InfoLine(label: 'Sun position', value: isDay ? 'Above horizon' : 'Below horizon'),
            _InfoLine(label: 'Local time', value: DateFormat('h:mm a').format(current)),
            const SizedBox(height: 10),
            Text(
              'Sunrise and sunset are calculated for the selected location.',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      ),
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: colors.onSurfaceVariant))),
          Text(value, style: TextStyle(color: colors.onSurface, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _WeatherAlertCard extends StatelessWidget {
  const _WeatherAlertCard({required this.items, required this.current});
  final List<HourForecast> items;
  final CurrentWeather current;

  @override
  Widget build(BuildContext context) {
    final storms = items.where((item) => item.weatherCode >= 95).toList();
    final heavyRain = items.where((item) => item.precipitationProbability >= 80).toList();
    final storm = storms.isEmpty ? null : storms.first;
    final rain = heavyRain.isEmpty ? null : heavyRain.first;
    final hot = current.temperature >= 38;
    final title = storm != null ? 'Thunderstorm possible'
        : rain != null ? 'Heavy rain possible'
        : hot ? 'Extreme heat conditions' : null;
    if (title == null) return const SizedBox.shrink();
    final eventTime = storm?.time ?? rain?.time;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _WeatherCard(
        title: 'FORECAST ALERT',
        child: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFFFD18A), size: 26),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              Text(
                eventTime == null ? 'Current temperature is ${current.temperature.round()}°C'
                    : 'Forecast around ${DateFormat('h a').format(eventTime)}',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
              ),
              const SizedBox(height: 3),
              Text(
                'Forecast-based notice, not an official warning.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10),
              ),
            ],
          ),),
        ],),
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
          const Icon(Icons.water_drop_outlined, color: Color(0xFF9EDBFF), size: 22),
          const SizedBox(width: 9),
          Expanded(child: Text(
            firstRain == null ? 'No significant rain expected'
                : 'Rain possible from ${DateFormat('h a').format(firstRain.time)}',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600),
          ),),
          Text(
            '$peak% peak',
            style: const TextStyle(color: Color(0xFF9EDBFF), fontSize: 12),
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
                    color: const Color(0xFF8FD5FF).withValues(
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


class _ComfortAirCard extends StatelessWidget {
  const _ComfortAirCard({required this.current});
  final CurrentWeather current;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: () => _showForecastPopup(
        context,
        current.weatherCode,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Thermal comfort', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('How warm or cool the air feels on your body, combining air temperature and moisture.', style: TextStyle(color: colors.onSurfaceVariant, height: 1.45)),
            const SizedBox(height: 18),
            _InfoLine(label: 'Air temperature', value: '${current.temperature.round()}°'),
            _InfoLine(label: 'Feels like', value: '${current.apparentTemperature.round()}°'),
            _InfoLine(label: 'Dew point', value: '${current.value('dew_point_2m').round()}°'),
            _InfoLine(label: 'Relative humidity', value: '${current.humidity}%'),
            _InfoLine(label: 'Wind speed', value: '${current.windSpeed.round()} km/h'),
            const SizedBox(height: 12),
            Text('A higher dew point generally means the air feels more humid. Wind can make the perceived temperature feel cooler.', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12, height: 1.45)),
          ],
        ),
      ),
      child: Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: colors.primary.withValues(alpha: isDark ? 0.48 : 0.34), width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.surfaceContainerHighest, colors.surfaceContainerHigh, colors.surfaceContainerLow],
          ),
        ),
        child: Padding(
        padding: const EdgeInsets.fromLTRB(19, 18, 19, 19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: isDark ? 0.22 : 0.13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.thermostat_rounded, color: colors.onSurface, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  'THERMAL COMFORT',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.05,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _ComfortMetric(
                    icon: Icons.device_thermostat_rounded,
                    label: 'FEELS LIKE',
                    value: '${current.apparentTemperature.round()}°',
                    tint: colors.primary,
                    footnote: 'Perceived temperature',
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _ComfortMetric(
                    icon: Icons.water_drop_outlined,
                    label: 'DEW POINT',
                    value: '${current.value('dew_point_2m').round()}°',
                    tint: colors.secondary,
                    footnote: 'Moisture in the air',
                  ),
                ),
              ],
            ),
          ],
        ),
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

  Color _color(int? value) {
    if (value == null) return Colors.grey;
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
    if (value <= 150) return 'Unhealthy for sensitive groups';
    if (value <= 200) return 'Unhealthy';
    if (value <= 300) return 'Very unhealthy';
    return 'Hazardous';
  }

  String _advice(int? value) {
    if (value == null) return 'Air-quality data is temporarily unavailable.';
    if (value <= 50) return 'Air quality is satisfactory. Enjoy outdoor activities.';
    if (value <= 100) return 'Generally acceptable; unusually sensitive people may notice effects.';
    if (value <= 150) return 'Sensitive groups should reduce prolonged or heavy outdoor exertion.';
    if (value <= 200) return 'Limit prolonged outdoor exertion. Consider a well-fitted mask outside.';
    if (value <= 300) return 'Avoid outdoor exertion where possible and keep windows closed.';
    return 'Avoid outdoor activity. Stay indoors in filtered air if possible.';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final aqi = _aqi();
    final tint = _color(aqi);
    final details = _AirPollutionDetails(
      airQuality: airQuality,
      category: _category(aqi),
      color: tint,
      advice: _advice(aqi),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: () => _showForecastPopup(context, 0, details),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: colors.primary.withValues(alpha: isDark ? 0.48 : 0.34), width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.surfaceContainerHighest, colors.surfaceContainerHigh, colors.surfaceContainerLow],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.air_rounded, color: tint, size: 21),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'AIR POLLUTION',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.open_in_full_rounded,
                      color: colors.onSurfaceVariant,
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tint.withValues(alpha: 0.14),
                        border: Border.all(color: tint, width: 3),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            aqi?.toString() ?? '—',
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 29,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                          Text(
                            'US AQI',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _category(aqi),
                            style: TextStyle(
                              color: tint,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _advice(aqi),
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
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
                      Expanded(
                        child: Container(height: 7, color: color),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '0 · Good',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 9,
                      ),
                    ),
                    Text(
                      '300+ · Hazardous',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  'POLLUTANT LEVELS',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 9),
                _AirPollutantGrid(airQuality: airQuality),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        airQuality == null
                            ? 'No recent reading available'
                            : "Provider update · ${DateFormat('h:mm a').format(airQuality!.time)}",
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Text(
                      'Tap for details',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
      ('pm2_5', 'PM2.5'),
      ('pm10', 'PM10'),
      ('ozone', 'Ozone'),
      ('nitrogen_dioxide', 'NO₂'),
      ('sulphur_dioxide', 'SO₂'),
      ('carbon_monoxide', 'CO'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 360 ? 2 : 3;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 2.25,
          children: [
            for (final item in pollutants)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  border: Border.all(
                    color: colors.outlineVariant.withValues(
                      alpha: Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.72,
                    ),
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.$2,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      airQuality?.values[item.$1] == null
                          ? '—'
                          : '${airQuality!.values[item.$1]!.toStringAsFixed(1)} µg/m³',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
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
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Air pollution details',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              category,
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              advice,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _AirDetailValue(
                    label: 'US AQI',
                    value: airQuality?.values['us_aqi']?.round().toString() ?? '—',
                    color: color,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AirDetailValue(
                    label: 'EU AQI',
                    value: airQuality?.values['european_aqi']?.round().toString() ?? '—',
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _AirPollutantGrid(airQuality: airQuality),
            const SizedBox(height: 14),
            Text(
              'AQI is an index, not a pollutant concentration. Pollutant concentrations are shown in µg/m³. These are provider model estimates and may differ from local monitoring stations.',
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AirDetailValue extends StatelessWidget {
  const _AirDetailValue({required this.label, required this.value, required this.color});
  final String label; final String value; final Color color;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF090909) : const Color(0xFFF0F5F9), border: Border.all(color: colors.outlineVariant.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.72)), borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11)), const SizedBox(height: 4), Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w800))]));
  }
}
class _WindHumidityRainCard extends StatelessWidget {
  const _WindHumidityRainCard({
    required this.current,
    required this.nextHour,
  });

  final CurrentWeather current;
  final HourForecast? nextHour;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rainChance = nextHour?.precipitationProbability;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => _showForecastPopup(
        context,
        current.weatherCode,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Wind, humidity & rain', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('A closer look at the conditions shaping how the weather feels right now.', style: TextStyle(color: colors.onSurfaceVariant, height: 1.45)),
            const SizedBox(height: 18),
            _InfoLine(label: 'Wind speed', value: '${current.windSpeed.toStringAsFixed(1)} km/h'),
            _InfoLine(label: 'Wind direction', value: '${current.value('wind_direction_10m').round()}°'),
            _InfoLine(label: 'Humidity', value: '${current.humidity}%'),
            _InfoLine(label: 'Rain chance next hour', value: rainChance == null ? 'Unavailable' : '$rainChance%'),
            _InfoLine(label: 'Precipitation', value: '${current.value('precipitation').toStringAsFixed(1)} mm'),
            _InfoLine(label: 'Pressure', value: '${current.value('pressure_msl').round()} hPa'),
          ],
        ),
      ),
      child: Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.primary.withValues(alpha: isDark ? 0.48 : 0.34), width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.surfaceContainerHighest, colors.surfaceContainerHigh, colors.surfaceContainerLow],
          ),
        ),
        child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'WIND, HUMIDITY & RAIN',
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.15,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ComfortMetric(
                    icon: Icons.air_rounded,
                    label: 'WIND',
                    value: '${current.windSpeed.round()} km/h',
                    tint: colors.primary,
                    footnote: 'Wind speed',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ComfortMetric(
                    icon: Icons.water_drop_outlined,
                    label: 'HUMIDITY',
                    value: '${current.humidity}%',
                    tint: colors.secondary,
                    footnote: 'Relative humidity',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ComfortMetric(
                    icon: Icons.umbrella_outlined,
                    label: 'RAIN',
                    value: rainChance == null ? '—' : '$rainChance%',
                    tint: colors.tertiary,
                    footnote: 'Next-hour chance',
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
      ),
    );
  }
}

class _ComfortMetric extends StatelessWidget {
  const _ComfortMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    this.footnote,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(minHeight: 116),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.18 : 0.42),
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tint, size: 22),
          const SizedBox(height: 11),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.45,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 24,
                height: 1.05,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.7,
              ),
            ),
          ),
          if (footnote != null) ...[
            const SizedBox(height: 3),
            Text(
              footnote!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tint,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MoonPhaseCard extends StatelessWidget {
  const _MoonPhaseCard({required this.time});

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final referenceNewMoon = DateTime.utc(2000, 1, 6, 18, 14);
    const synodicMonthDays = 29.530588853;
    final utc = time.toUtc();
    final rawAge =
        (utc.difference(referenceNewMoon).inMilliseconds /
                Duration.millisecondsPerDay) %
            synodicMonthDays;
    final age = rawAge < 0 ? rawAge + synodicMonthDays : rawAge;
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
    final nextFull = (14.765294 - age + synodicMonthDays) % synodicMonthDays;
    final nextNew = (synodicMonthDays - age) % synodicMonthDays;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.32),
        builder: (_) => _BlurredSheet(child: _MoonInformationSheet(
          phase: phase, age: age, illumination: illumination, waxing: waxing,
          nextFull: nextFull,
          nextNew: nextNew,
          time: time,
        ),),
      ),
      child: _WeatherCard(
        title: 'MOON PHASE',
        child: Row(
          children: [
            SizedBox(
              width: 88,
              height: 88,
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    phase,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${(illumination * 100).round()}% illuminated',
                    style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Lunar age · ${age.toStringAsFixed(1)} days',
                    style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant, size: 25),
          ],
        ),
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

class _MoonInformationSheet extends StatelessWidget {
  const _MoonInformationSheet({
    required this.phase,
    required this.age,
    required this.illumination,
    required this.waxing,
    required this.nextFull,
    required this.nextNew,
    required this.time,
  });

  final String phase;
  final double age;
  final double illumination;
  final bool waxing;
  final double nextFull;
  final double nextNew;
  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Moon details', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 18),
            Center(
              child: SizedBox(
                width: 150,
                height: 150,
                child: CustomPaint(
                  painter: _MoonPhasePainter(
                    illumination: illumination,
                    waxing: waxing,
                    shadowColor: colors.surfaceContainerHighest,
                    lightColor: const Color(0xFFF4E9C9),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _InfoLine(label: 'Current phase', value: phase),
            _InfoLine(label: 'Illuminated', value: '${(illumination * 100).round()}%'),
            _InfoLine(label: 'Lunar age', value: '${age.toStringAsFixed(1)} days'),
            _InfoLine(label: 'Next full moon', value: 'In ${nextFull.toStringAsFixed(1)} days'),
            _InfoLine(label: 'Next new moon', value: 'In ${nextNew.toStringAsFixed(1)} days'),
            _InfoLine(label: 'Date', value: DateFormat('EEE, d MMM yyyy').format(time)),
            const SizedBox(height: 8),
            Text(
              'Phase and event timing are astronomical estimates based on the average lunar cycle.',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentConditionsHeaderDelegate extends SliverPersistentHeaderDelegate {
  _CurrentConditionsHeaderDelegate({
    required this.current,
    required this.location,
    required this.topInset,
    required this.isDark,
  });

  final CurrentWeather current;
  final WeatherLocation location;
  final double topInset;
  final bool isDark;

  static const double _expandedContentExtent = 410;
  static const double _collapsedContentExtent = 64;

  @override
  double get maxExtent => topInset + _expandedContentExtent;

  @override
  double get minExtent => topInset + _collapsedContentExtent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final range = maxExtent - minExtent;
    final progress = range <= 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    final blurProgress = Curves.easeInOutCubic.transform(progress);
    // Keep a strong, stable blur behind the pinned status bar and floating
    // hero. A fixed kernel avoids per-frame filter re-rasterization.
    const blurSigma = 0.0;
    final tintAlpha = ui.lerpDouble(isDark ? 0.10 : 0.12, isDark ? 0.18 : 0.20, blurProgress)!;
    final glassColor = isDark ? Colors.black : Colors.white;

    // Concentrate the glass treatment around the system status bar, then
    // feather it smoothly into the clear hero content below.
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: const [
                  Colors.white,
                  Colors.white,
                  Colors.transparent,
                ],
                stops: [
                  0,
                  (topInset + 34).clamp(0.0, bounds.height) / bounds.height,
                  (topInset + 210).clamp(0.0, bounds.height) / bounds.height,
                ],
              ).createShader(bounds),
              // Do not wrap BackdropFilter in Opacity: the extra compositing
              // layer can weaken backdrop sampling over the Android system bars.
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                  tileMode: TileMode.clamp,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          // One continuous glass band covers the status bar and grows
          // downward as the hero temperature morphs into its floating readout.
          // Keeping it as a single BackdropFilter avoids a visible seam where
          // two independently composited blur layers used to meet.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topInset + 18 + (42 * blurProgress),
            child: ClipRect(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: const [
                    Colors.white,
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [
                    0,
                    (topInset + 3).clamp(0.0, bounds.height) / bounds.height,
                    1,
                  ],
                ).createShader(bounds),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: 18,
                    sigmaY: 18,
                    tileMode: TileMode.clamp,
                  ),
                  child: ColoredBox(
                    color: glassColor.withValues(
                      alpha: ui.lerpDouble(
                        isDark ? 0.14 : 0.18,
                        isDark ? 0.20 : 0.24,
                        blurProgress,
                      )!,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      glassColor.withValues(alpha: tintAlpha),
                      glassColor.withValues(alpha: tintAlpha * 0.72),
                      Colors.transparent,
                    ],
                    stops: [
                      0,
                      (topInset + 42).clamp(0.0, 1.0e6) /
                          (topInset + 210).clamp(1.0, 1.0e6),
                      1,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: topInset),
            child: _CurrentConditions(
              current: current,
              location: location,
              progress: progress,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _CurrentConditionsHeaderDelegate oldDelegate) =>
      current != oldDelegate.current ||
      location != oldDelegate.location ||
      topInset != oldDelegate.topInset ||
      isDark != oldDelegate.isDark;
}

enum _HeroMorphSlot { location, temperature, status }

class _HeroMorphLayoutDelegate extends MultiChildLayoutDelegate {
  _HeroMorphLayoutDelegate({required this.progress});

  final double progress;

  @override
  void performLayout(Size size) {
    // The caller already applies the shared easing curve to every hero
    // property. Do not ease the layout a second time.
    final p = progress.clamp(0.0, 1.0);
    final temperatureWidth = ui.lerpDouble(size.width * 0.90, 112, p)!;
    final statusMaxWidth = ui.lerpDouble(size.width * 0.78, 190, p)!;

    final locationSize = layoutChild(
      _HeroMorphSlot.location,
      BoxConstraints(maxWidth: ui.lerpDouble(size.width * 0.82, 92, p)!, maxHeight: 34),
    );
    final temperatureSize = layoutChild(
      _HeroMorphSlot.temperature,
      BoxConstraints(maxWidth: temperatureWidth, maxHeight: size.height),
    );
    final statusSize = layoutChild(
      _HeroMorphSlot.status,
      BoxConstraints(maxWidth: statusMaxWidth, maxHeight: size.height),
    );

    const gap = 9.0;
    final compactGroupWidth = temperatureSize.width + gap + statusSize.width;
    final compactLeft = (size.width - compactGroupWidth) / 2;

    final temperatureExpandedCenter = Offset(
      size.width / 2,
      size.height * 0.39,
    );
    final temperatureCompactCenter = Offset(
      compactLeft + temperatureSize.width / 2,
      size.height / 2,
    );
    final statusExpandedCenter = Offset(
      size.width / 2,
      size.height - statusSize.height / 2 - 10,
    );
    final statusCompactCenter = Offset(
      compactLeft + temperatureSize.width + gap + statusSize.width / 2,
      size.height / 2,
    );

    final temperatureCenter = Offset.lerp(
      temperatureExpandedCenter,
      temperatureCompactCenter,
      p,
    )!;
    final interpolatedStatusCenter = Offset.lerp(
      statusExpandedCenter,
      statusCompactCenter,
      p,
    )!;
    // Both positions share the same eased progress. The previous collision
    // clamp forced the status label below the temperature even at the fully
    // collapsed horizontal layout, creating a visible last-moment jump.
    final statusCenter = interpolatedStatusCenter;

    // Anchor the city label at the top-center of the expanded hero.
    // It stays clear of the system status bar because this layout is already
    // inset below the safe area, then lifts into the compact header position.
    final locationCenter = Offset.lerp(
      Offset(size.width / 2, 12),
      Offset(size.width / 2, 10),
      p,
    )!;
    positionChild(
      _HeroMorphSlot.location,
      Offset(locationCenter.dx - locationSize.width / 2, locationCenter.dy - locationSize.height / 2),
    );
    positionChild(
      _HeroMorphSlot.temperature,
      Offset(
        temperatureCenter.dx - temperatureSize.width / 2,
        temperatureCenter.dy - temperatureSize.height / 2,
      ),
    );
    positionChild(
      _HeroMorphSlot.status,
      Offset(
        statusCenter.dx - statusSize.width / 2,
        statusCenter.dy - statusSize.height / 2,
      ),
    );
  }

  @override
  bool shouldRelayout(covariant _HeroMorphLayoutDelegate oldDelegate) =>
      progress != oldDelegate.progress;
}

class _CurrentConditions extends StatelessWidget {
  const _CurrentConditions({
    required this.current,
    required this.location,
    required this.progress,
  });

  final CurrentWeather current;
  final WeatherLocation location;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    // Ease out immediately so the hero responds to the first pixels of scroll
    // instead of appearing stationary before the morph starts.
    final p = Curves.easeOutCubic.transform(
      progress.clamp(0.0, 1.0),
    );
    final temperatureSize = ui.lerpDouble(300, 56, p)!;
    final statusIconSize = ui.lerpDouble(116, 24, p)!;
    final statusSize = ui.lerpDouble(19, 13, p)!;
    final weightProgress = Curves.easeInCubic.transform(p);
    // A light, modern display face gives the hero an airy editorial feel.
    // Its translucency gently increases as it settles into the compact bar.
    final weight = FontWeight.lerp(
      FontWeight.w200,
      FontWeight.w400,
      weightProgress,
    )!;
    final weatherPalette = _weatherPalette(current.weatherCode, current.isDay);
    final temperatureColor = (isDark
            ? Color.lerp(Colors.white, weatherPalette.glow, 0.30)!
            : Color.lerp(Colors.white, weatherPalette.deep, 0.18)!)
        .withValues(alpha: ui.lerpDouble(0.72, 0.94, p)!);
    final temperatureGlow = weatherPalette.glow.withValues(
      alpha: ui.lerpDouble(0.22, 0.40, p)!,
    );
    final letterSpacing = ui.lerpDouble(-6.4, -1.1, p)!;

    // Location is presented in the floating bottom-left control, not above
    // the temperature inside the hero.
    const locationTitle = SizedBox.shrink();

    final temperature = SizedBox(
      width: ui.lerpDouble(screenWidth * 0.90, 112, p)!,
      child: Center(
        child: Transform.scale(
          scaleX: 0.76,
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 520),
                  reverseDuration: const Duration(milliseconds: 360),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.24),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    alignment: Alignment.center,
                    children: [
                      ...previousChildren,
                      if (currentChild != null) currentChild,
                    ],
                  ),
                  child: Text(
                    '${current.temperature.round()}',
                    key: ValueKey(current.temperature.round()),
                    style: TextStyle(
                      color: temperatureColor,
                      fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
                      fontSize: temperatureSize,
                      height: 0.94,
                      fontWeight: weight,
                      letterSpacing: letterSpacing,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      shadows: [
                        Shadow(
                          color: temperatureGlow,
                          blurRadius: ui.lerpDouble(30, 12, p)!,
                          offset: const Offset(0, 3),
                        ),
                        Shadow(
                          color: weatherPalette.primary.withValues(alpha: 0.18),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: temperatureSize * 0.015,
                  ),
                  child: Transform.translate(
                    // Text's smaller font has proportionally larger ascent
                    // space. Lift the glyph enough to sit as a true superscript.
                    offset: Offset(0, -temperatureSize * 0.08),
                    child: Text(
                      '°',
                      style: TextStyle(
                        color: temperatureColor,
                        fontFamily: 'sans-serif',
                        fontSize: temperatureSize * 0.36,
                        height: 1,
                        fontWeight: weight,
                        shadows: [
                          Shadow(color: temperatureGlow, blurRadius: 16),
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
    );

    final status = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PulsarWeatherIcon(
          weatherCode: current.weatherCode,
          isDay: current.isDay,
          size: statusIconSize,
          color: colors.onSurfaceVariant,
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            weatherDescription(current.weatherCode),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurface,
              fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
              fontSize: statusSize,
              height: 1.2,
              letterSpacing: -0.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: ui.lerpDouble(8, 0, p)!),
      child: CustomMultiChildLayout(
        delegate: _HeroMorphLayoutDelegate(progress: p),
        children: [
          LayoutId(id: _HeroMorphSlot.location, child: locationTitle),
          LayoutId(id: _HeroMorphSlot.temperature, child: temperature),
          LayoutId(
            id: _HeroMorphSlot.status,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: ui.lerpDouble(screenWidth * 0.78, 190, p)!),
              child: status,
            ),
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
    2 => isDay ? 'partly-cloudy-day' : 'night',
    3 => 'cloud',
    45 || 48 => 'fog',
    51 || 53 || 55 || 56 || 57 || 61 => 'rain',
    63 || 65 || 66 || 67 || 80 || 81 || 82 => 'heavy-rain',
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
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (sheetContext) {
      final colors = Theme.of(sheetContext).colorScheme;
      return FractionallySizedBox(
        heightFactor: 0.84,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: Material(
            color: colors.surfaceContainerHigh,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.onSurfaceVariant.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Close details',
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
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
      );
    },
  );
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
    final visibleItems = widget.items.take(24).toList();

    return _WeatherCard(
      title: 'HOURLY FORECAST',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The next hours at a glance',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 166,
            child: ListView.builder(
              controller: _hourlyScrollController,
              itemCount: visibleItems.length,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(
                decelerationRate: ScrollDecelerationRate.fast,
              ),
              itemBuilder: (context, index) {
                final item = visibleItems[index];
                final label =
                    index == 0 ? 'Now' : DateFormat('ha').format(item.time);
                return SizedBox(
                  width: 88,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Material(
                      color: index == 0
                          ? theme.colorScheme.primaryContainer
                              .withValues(alpha: 0.30)
                          : theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(
                          color: Colors.white.withValues(
                            alpha: index == 0 ? 0.25 : 0.10,
                          ),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => _showForecastPopup(
                          context,
                          item.weatherCode,
                          _HourlyDetailsSheet(item: item, label: label),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                label,
                                maxLines: 1,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              PulsarWeatherIcon(
                                weatherCode: item.weatherCode,
                                size: 28,
                                color: theme.colorScheme.onSurface,
                              ),
                              Text(
                                '${item.temperature.round()}°',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${item.precipitationProbability}%',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: const Color(0xFF8FC9E4),
                                  fontWeight: FontWeight.w600,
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
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.touch_app_rounded,
                size: 15,
                color: theme.colorScheme.tertiary,
              ),
              const SizedBox(width: 6),
              Text(
                'Tap an hour for the full forecast',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
                '${selected.temperature.round()}°',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 38,
                  height: 1,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -1.8,
                  fontFamily: 'serif',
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
                '${minTemp.round()}° — ${maxTemp.round()}°',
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
      ('Feels like', '${item.value('apparent_temperature').round()}°', Icons.thermostat_outlined),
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
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              weatherDescription(item.weatherCode),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(Icons.thermostat_rounded, color: Color(0xFFFFD98A), size: 30),
                const SizedBox(width: 10),
                Text(
                  '${item.temperature.round()}°',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 42,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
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
              Divider(color: Colors.white.withValues(alpha: 0.10), height: 16),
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
                      '${items[i].minTemperature.round()}°',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 38,
                      child: Text(
                        '${items[i].maxTemperature.round()}°',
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
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                const Icon(Icons.thermostat_rounded, color: Color(0xFFFFD98A), size: 28),
                const SizedBox(width: 9),
                Text(
                  '${item.minTemperature.round()}°',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 27, fontWeight: FontWeight.w300),
                ),
                const SizedBox(width: 12),
                Text(
                  '${item.maxTemperature.round()}°',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 38, fontWeight: FontWeight.w300),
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
        Icon(icon, color: const Color(0xFFFFD98A), size: 20),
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
                        Text('${current.temperature.round()}°', style: TextStyle(color: c.onSurface, fontSize: 76, height: 0.95, fontWeight: FontWeight.w200, letterSpacing: -5)),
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
                      Expanded(child: _DetailsHeroStat(icon: Icons.thermostat_rounded, label: 'FEELS LIKE', value: '${current.apparentTemperature.round()}°')),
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    String value(String key, String unit, {int decimals = 0}) {
      final raw = current.values[key];
      if (raw == null) return '—';
      return (decimals == 0 ? raw.round().toString() : raw.toStringAsFixed(decimals)) + unit;
    }

    final metrics = switch (section) {
      _DetailsGroup.comfort => <(String, String, String, IconData)>[
        ('Feels like', '${current.apparentTemperature.round()}°', 'Perceived temperature', Icons.thermostat_rounded),
        ('Humidity', '${current.humidity}%', 'Relative moisture in the air', Icons.water_drop_outlined),
        ('Dew point', value('dew_point_2m', '°'), 'When air becomes saturated', Icons.grain_rounded),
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
      return Container(width: double.infinity, padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: dark ? const Color(0xFF101010) : Colors.white, borderRadius: BorderRadius.circular(21), border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4))), child: Text('Air-quality measurements are not available right now.', style: TextStyle(color: c.onSurfaceVariant, fontSize: 12),),);
    }

    return LayoutBuilder(builder: (context, constraints) {
      final width = (constraints.maxWidth - 10) / 2;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final metric in metrics)
          SizedBox(width: width, child: Container(
            constraints: const BoxConstraints(minHeight: 116),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: dark ? const Color(0xFF101010) : Colors.white, borderRadius: BorderRadius.circular(21), border: Border.all(color: c.outlineVariant.withValues(alpha: 0.38))),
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(colors.primary.withValues(alpha: dark ? 0.13 : 0.075), colors.surfaceContainerHigh),
            colors.surfaceContainerHigh.withValues(alpha: 0.96),
            Color.alphaBlend(colors.secondary.withValues(alpha: dark ? 0.075 : 0.045), colors.surfaceContainerLow),
          ],
          stops: const [0, 0.52, 1],
        ),
        border: Border.all(
          color: colors.primary.withValues(alpha: dark ? 0.25 : 0.20),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: dark ? 0.13 : 0.075),
            blurRadius: 30,
            spreadRadius: -4,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.16 : 0.035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: Stack(
          children: [
            Positioned(
              top: -64,
              right: -48,
              child: IgnorePointer(
                child: Container(
                  width: 164,
                  height: 164,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [colors.primary.withValues(alpha: dark ? 0.13 : 0.09), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 20, 21, 21),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 5,
                        height: 15,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [BoxShadow(color: colors.primary.withValues(alpha: 0.35), blurRadius: 9)],
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: colors.onSurfaceVariant.withValues(alpha: 0.92),
                            fontSize: 10,
                            letterSpacing: 1.35,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (enablePopup)
                        Icon(Icons.north_east_rounded, size: 14, color: colors.onSurfaceVariant.withValues(alpha: 0.55)),
                    ],
                  ),
                  const SizedBox(height: 19),
                  child,
                ],
              ),
            ),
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
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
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
