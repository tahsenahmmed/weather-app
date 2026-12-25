
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

import '../../weather/data/geocoding_service.dart';
import '../../weather/data/weather_location.dart';

import '../../weather/application/weather_providers.dart';
import '../../weather/data/weather_models.dart';
import '../../radar/presentation/radar_screen.dart';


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
    final colors = Theme.of(context).colorScheme;
    final isWet = (weatherCode >= 51 && weatherCode <= 67) ||
        (weatherCode >= 80 && weatherCode <= 86) ||
        weatherCode >= 95;
    final isClear = weatherCode <= 1;
    final atmosphere = isWet
        ? const Color(0xFF527D91)
        : isClear
            ? const Color(0xFFD49A52)
            : const Color(0xFF78949C);
    final base = colors.surface;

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
                Color.lerp(base, atmosphere, isDay ? 0.105 : 0.075)!,
                base,
                base,
              ],
              stops: const [0, 0.48, 1],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: isDay ? 0.19 : 0.12,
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
                  stops: [0, 0.42, 1],
                ).createShader(bounds),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 13, sigmaY: 13),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          colors.surface.withValues(alpha: 0.28),
                          colors.surface.withValues(alpha: 0.10),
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

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    ref.listen(selectedLocationProvider, (_, next) {
      saveSelectedLocation(next);
    });

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: _WeatherBackdrop(
        weatherCode: weather.valueOrNull?.current.weatherCode ?? 0,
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
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      wide ? 28 : 20,
                      MediaQuery.paddingOf(context).top + 18,
                      wide ? 28 : 20,
                      36,
                    ),
                    children: [
                      _EntranceMotion(
                        delay: Duration.zero,
                        child: _LocationHeader(
                          location: ref.watch(selectedLocationProvider),
                        ),
                      ),
                      const SizedBox(height: 22),
                      _EntranceMotion(
                        delay: const Duration(milliseconds: 55),
                        child: _CurrentConditions(
                          current: snapshot.current,
                          airQuality: snapshot.airQuality,
                        ),
                      ),
                      const SizedBox(height: 14),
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
                          nextHour: snapshot.hourly.isEmpty ? null : snapshot.hourly.first,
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
                    ],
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
      duration: const Duration(milliseconds: 680),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 1;
        return;
      }
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: motion,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.055),
          end: Offset.zero,
        ).animate(motion),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(motion),
          child: widget.child,
        ),
      ),
    );
  }
}

enum _HeaderAction { useCurrentLocation, toggleSaved }

class _LocationHeader extends ConsumerWidget {
  const _LocationHeader({required this.location});

  final WeatherLocation location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final isSaved = ref.watch(savedLocationsProvider.notifier).contains(location);
    final savedLocations = ref.watch(savedLocationsProvider);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'WELCOME HOME,',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                location.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.35,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                location.subtitle.isEmpty
                    ? 'Your local weather'
                    : location.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Search city',
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            barrierColor: Colors.black.withValues(alpha: 0.32),
            builder: (_) => const _BlurredSheet(child: _CitySearchSheet()),
          ),
          icon: const Icon(Icons.search_rounded),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<Object>(
          tooltip: 'More location options',
          icon: const Icon(Icons.more_horiz_rounded),
          style: IconButton.styleFrom(
            backgroundColor: colors.surfaceContainerHighest,
            foregroundColor: colors.onSurfaceVariant,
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
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      ref.read(selectedLocationProvider.notifier).state = WeatherLocation(
        name: 'My location',
        country: 'Current position',
        latitude: position.latitude,
        longitude: position.longitude,
      );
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
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerHigh.withValues(alpha: 0.76),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'THERMAL COMFORT',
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
                      icon: Icons.device_thermostat_rounded,
                      label: 'FEELS LIKE',
                      value: '${current.apparentTemperature.round()}°',
                      tint: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ComfortMetric(
                      icon: Icons.water_drop_outlined,
                      label: 'DEW POINT',
                      value: '${current.value('dew_point_2m').round()}°',
                      tint: colors.secondary,
                    ),
                  ),
                ],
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
        color: colors.surfaceContainerHigh.withValues(alpha: 0.78),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: tint.withValues(alpha: 0.42), width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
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
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.78),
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
    return Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: colors.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11)), const SizedBox(height: 4), Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w800))]));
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
    final rainChance = nextHour?.precipitationProbability;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerHigh.withValues(alpha: 0.76),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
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
    return Container(
      constraints: const BoxConstraints(minHeight: 116),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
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

class _CurrentConditions extends StatelessWidget {
  const _CurrentConditions({
    required this.current,
    required this.airQuality,
  });

  final CurrentWeather current;
  final AirQuality? airQuality;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final code = current.weatherCode;
    final isSnow = code >= 71 && code <= 77 || code == 85 || code == 86;
    final isThunder = code >= 95;
    final isRain = (code >= 51 && code <= 67) || (code >= 80 && code <= 82);
    final isFog = code == 45 || code == 48;
    final icon = code == 0
        ? (current.isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round)
        : isThunder
            ? Icons.thunderstorm_rounded
            : isSnow
                ? Icons.ac_unit_rounded
                : isRain
                    ? Icons.water_drop_rounded
                    : isFog
                        ? Icons.blur_on_rounded
                        : Icons.cloud_rounded;
    final accent = isThunder
        ? colors.tertiary
        : (isRain || isSnow || isFog)
            ? colors.secondary
            : code <= 1
                ? const Color(0xFFE6B65D)
                : colors.primary;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      clipBehavior: Clip.antiAlias,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: _WeatherScene(
                weatherCode: current.weatherCode,
                isDay: current.isDay,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CURRENT WEATHER',
              style: TextStyle(
                color: colors.onPrimaryContainer.withValues(alpha: 0.78),
                fontSize: 11,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      AnimatedSwitcher(
                    duration: const Duration(milliseconds: 550),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.18),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(
                    '${current.temperature.round()}°',
                    key: ValueKey(current.temperature.round()),
                    maxLines: 1,
                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                      fontFamily: 'serif',
                      fontSize: 98,
                      height: 0.98,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -4.8,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    ),
                      ),
                      Positioned(
                        right: 2,
                        top: 2,
                        child: _TemperatureAtmosphere(
                          weatherCode: current.weatherCode,
                          isDay: current.isDay,
                        ),
                      ),
                    ],
                  ),
                ),
                _AnimatedWeatherIcon(icon: icon, color: accent),
              ],
            ),
            Text(
              weatherDescription(current.weatherCode),
              style: TextStyle(
                color: colors.onPrimaryContainer,
                fontFamily: 'sans-serif-medium',
                fontSize: 22,
                height: 1.18,
                letterSpacing: -0.25,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
          ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemperatureAtmosphere extends StatefulWidget {
  const _TemperatureAtmosphere({required this.weatherCode, required this.isDay});
  final int weatherCode;
  final bool isDay;
  @override
  State<_TemperatureAtmosphere> createState() => _TemperatureAtmosphereState();
}

class _TemperatureAtmosphereState extends State<_TemperatureAtmosphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this, duration: const Duration(seconds: 7),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _motion.value = 0.45;
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }
  @override
  void didUpdateWidget(covariant _TemperatureAtmosphere oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.weatherCode != widget.weatherCode ||
            oldWidget.isDay != widget.isDay) &&
        !MediaQuery.of(context).disableAnimations) {
      _motion.repeat();
    }
  }
  @override
  void dispose() { _motion.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      width: 112, height: 66,
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, _) => CustomPaint(
          painter: _TemperatureAtmospherePainter(
            progress: _motion.value, weatherCode: widget.weatherCode, isDay: widget.isDay,
          ),
        ),
      ),
    ),
  );
}

class _TemperatureAtmospherePainter extends CustomPainter {
  const _TemperatureAtmospherePainter({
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
    final fog = code == 45 || code == 48;
    final drizzle = code >= 51 && code <= 57;
    final rain = (code >= 61 && code <= 67) ||
        (code >= 80 && code <= 82) ||
        (code >= 95 && code <= 99);
    final snow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    final clear = code == 0;
    final partlyCloudy = code >= 1 && code <= 3;
    final paint = Paint()..style = PaintingStyle.fill;

    if (clear && isDay) {
      final center = Offset(size.width * 0.72, size.height * 0.39);
      final pulse = 0.5 + 0.5 * math.sin(progress * math.pi * 2);
      paint.shader = ui.Gradient.radial(center, 43, [
        const Color(0xFFFFE6A0).withValues(alpha: 0.46 + pulse * 0.08),
        const Color(0xFFFFE6A0).withValues(alpha: 0),
      ]);
      canvas.drawCircle(center, 43, paint);
      paint
        ..shader = null
        ..color = const Color(0xFFFFE8B0).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 + progress * 0.22;
        final start = center + Offset(math.cos(angle) * 23, math.sin(angle) * 23);
        final end = center + Offset(math.cos(angle) * 30, math.sin(angle) * 30);
        canvas.drawLine(start, end, paint);
      }
      paint
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFFFD77A).withValues(alpha: 0.9);
      canvas.drawCircle(center, 16, paint);
      return;
    }

    if (clear && !isDay) {
      final center = Offset(size.width * 0.72, size.height * 0.38);
      paint.color = const Color(0xFFDCEBFF).withValues(alpha: 0.9);
      canvas.drawCircle(center, 15, paint);
      paint.color = const Color(0xFF52647E).withValues(alpha: 0.9);
      canvas.drawCircle(center + const Offset(7, -6), 14, paint);
      for (var i = 0; i < 5; i++) {
        final x = (i * 19.0 + 8) % size.width;
        final y = 8.0 + (i * 13.0) % 42;
        paint.color = Colors.white.withValues(
          alpha: 0.35 + 0.35 * (0.5 + 0.5 * math.sin(progress * math.pi * 2 + i)),
        );
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
      return;
    }

    final cloudColor = isDay
        ? const Color(0xFFEAF3F5).withValues(alpha: 0.76)
        : const Color(0xFFB9C8D9).withValues(alpha: 0.48);
    final drift = math.sin(progress * math.pi * 2) * 5;
    paint.color = cloudColor;
    canvas.drawOval(Rect.fromLTWH(17 + drift, 23, 48, 18), paint);
    canvas.drawOval(Rect.fromLTWH(35 + drift, 13, 35, 27), paint);
    canvas.drawOval(Rect.fromLTWH(53 + drift, 24, 37, 16), paint);

    if (fog) {
      paint
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      for (var i = 0; i < 3; i++) {
        final y = 47.0 + i * 6 + math.sin(progress * math.pi * 2 + i) * 2;
        canvas.drawLine(Offset(12, y), Offset(size.width - 8, y), paint);
      }
    } else if (snow) {
      paint
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFE7F4FF).withValues(alpha: 0.9);
      for (var i = 0; i < 5; i++) {
        final x = 27.0 + i * 13 + math.sin(progress * math.pi * 2 + i) * 2;
        final y = 49.0 + ((progress * 14 + i * 8) % 15);
        canvas.drawCircle(Offset(x, y), 1.8, paint);
      }
    } else if (rain || drizzle) {
      paint
        ..color = const Color(0xFFBCE8FF).withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = drizzle ? 1.1 : 1.7
        ..strokeCap = StrokeCap.round;
      final drops = drizzle ? 3 : 5;
      for (var i = 0; i < drops; i++) {
        final x = 25.0 + i * 12 + drift * 0.25;
        final y = 47.0 + ((progress * (rain ? 24 : 13) + i * 6) % 16);
        canvas.drawLine(
          Offset(x, y),
          Offset(x - (rain ? 3 : 1), y + (rain ? 8 : 4)),
          paint,
        );
      }
    } else if (partlyCloudy) {
      final sun = Offset(size.width * 0.73, size.height * 0.32);
      paint
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFFFD77A).withValues(alpha: 0.82);
      canvas.drawCircle(sun, 12, paint);
      paint.color = cloudColor;
      canvas.drawOval(const Rect.fromLTWH(31, 25, 52, 22), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TemperatureAtmospherePainter old) =>
      old.progress != progress ||
      old.weatherCode != weatherCode ||
      old.isDay != isDay;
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
    final isSnow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    final isDrizzle = code >= 51 && code <= 57;
    final isRain = (code >= 61 && code <= 67) || (code >= 80 && code <= 82);
    final isStorm = code >= 95 && code <= 99;
    final isFog = code == 45 || code == 48;
    final isClear = code == 0;
    final isPartlyCloudy = code >= 1 && code <= 3;
    final opacity = isDay ? 0.17 : 0.12;
    final paint = Paint()..style = PaintingStyle.fill;

    if (isClear) {
      final center = Offset(size.width * 0.83, size.height * 0.22);
      if (isDay) {
        paint.color = const Color(0xFFFFE3A3).withValues(alpha: opacity);
        canvas.drawCircle(center, 46 + 4 * math.sin(progress * math.pi * 2), paint);
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFFFFE3A3).withValues(alpha: opacity * 1.6);
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4 + progress * 0.2;
          canvas.drawLine(
            center + Offset(math.cos(angle) * 55, math.sin(angle) * 55),
            center + Offset(math.cos(angle) * 67, math.sin(angle) * 67),
            paint,
          );
        }
      } else {
        paint.color = const Color(0xFFDCEBFF).withValues(alpha: opacity * 2.2);
        canvas.drawCircle(center, 19, paint);
        paint.color = const Color(0xFF52647E).withValues(alpha: opacity * 2.2);
        canvas.drawCircle(center + const Offset(9, -7), 18, paint);
        for (var i = 0; i < 18; i++) {
          final x = (i * 47.0 + 13) % size.width;
          final y = (i * 29.0 + 9) % (size.height * 0.65);
          paint.color = Colors.white.withValues(alpha: opacity * (0.7 + 0.3 * math.sin(progress * math.pi * 2 + i)));
          canvas.drawCircle(Offset(x, y), 1.1 + (i % 2) * 0.5, paint);
        }
      }
      return;
    }

    if (isFog) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 5; i++) {
        final y = size.height * (0.22 + i * 0.13) +
            math.sin(progress * math.pi * 2 + i) * 5;
        paint.color = Colors.white.withValues(alpha: opacity * (1.2 - i * 0.1));
        canvas.drawLine(Offset(-10, y), Offset(size.width + 10, y), paint);
      }
      return;
    }

    final cloudAlpha = isDay ? 0.18 : 0.13;
    final drift = math.sin(progress * math.pi * 2) * 12;
    paint.color = Colors.white.withValues(alpha: cloudAlpha);
    for (var i = 0; i < 4; i++) {
      final x = size.width * (0.56 + i * 0.12) + drift * (i.isEven ? 1 : -0.6);
      final y = size.height * (0.15 + (i % 2) * 0.12);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 82, height: 28),
        paint,
      );
    }

    if (isPartlyCloudy) {
      final sun = Offset(size.width * 0.82, size.height * 0.19);
      paint.color = const Color(0xFFFFE3A3).withValues(alpha: opacity * 2);
      canvas.drawCircle(sun, 22, paint);
      return;
    }

    if (isSnow || isRain || isDrizzle || isStorm) {
      final count = isSnow ? 24 : isDrizzle ? 18 : 30;
      for (var i = 0; i < count; i++) {
        final x = ((i * 37.0 + progress * (isSnow ? 30 : 92)) %
                (size.width + 24)) - 12;
        final y = ((i * 53.0 + progress * (isSnow ? 85 : 220)) %
                (size.height + 30)) - 15;
        paint.color = Colors.white.withValues(
          alpha: isSnow ? 0.32 : opacity * (isStorm ? 1.6 : 1.15),
        );
        if (isSnow) {
          canvas.drawCircle(Offset(x, y), 1.4 + (i % 3) * 0.6, paint);
        } else {
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = isDrizzle ? 0.8 : 1.2
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(Offset(x, y), Offset(x - 5, y + 13), paint);
          paint.style = PaintingStyle.fill;
        }
      }
      if (isStorm && progress > 0.48 && progress < 0.54) {
        final bolt = Path()
          ..moveTo(size.width * 0.76, 12)
          ..lineTo(size.width * 0.69, 38)
          ..lineTo(size.width * 0.75, 38)
          ..lineTo(size.width * 0.70, 58);
        paint
          ..color = const Color(0xFFFFE6A6).withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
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

class _AnimatedWeatherIcon extends StatefulWidget {
  const _AnimatedWeatherIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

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
        child: Icon(
          widget.icon,
          key: ValueKey(widget.icon),
          size: 76,
          color: widget.color,
        ),
      ),
    );
  }
}

Future<void> _showForecastPopup(
  BuildContext context,
  int weatherCode,
  Widget content,
) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close forecast details',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, animation, secondaryAnimation) {
      final colors = Theme.of(context).colorScheme;
      final accent = weatherCode >= 95
          ? const Color(0xFF9B8AE8)
          : (weatherCode >= 51 && weatherCode <= 86)
              ? const Color(0xFF78B9D2)
              : weatherCode <= 1
                  ? const Color(0xFFE6B65D)
                  : const Color(0xFF8CAEB0);
      return Stack(
        children: [
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 430,
                    maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                  ),
                  child: Material(
                    color: colors.surfaceContainerHigh.withValues(alpha: 0.94),
                    elevation: 18,
                    shadowColor: Colors.black.withValues(alpha: 0.16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                      side: BorderSide(color: accent.withValues(alpha: 0.42)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _HourlyCard extends StatelessWidget {
  const _HourlyCard({required this.items});

  final List<HourForecast> items;

  IconData _iconFor(int code) {
    if (code == 0) return Icons.wb_sunny_rounded;
    if (code >= 95) return Icons.thunderstorm_rounded;
    if (code >= 71 && code <= 86) return Icons.ac_unit_rounded;
    if (code >= 51 || (code >= 80 && code <= 82)) return Icons.water_drop_rounded;
    if (code == 45 || code == 48) return Icons.foggy;
    return Icons.cloud_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visibleItems = items.take(24).toList();

    return _WeatherCard(
      title: 'HOURLY FORECAST',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The next hours at a glance',
            style: theme.textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 166,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: visibleItems.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = visibleItems[index];
                final label = index == 0 ? 'Now' : DateFormat('ha').format(item.time);
                return SizedBox(
                  width: 78,
                  child: Material(
                    color: index == 0
                        ? theme.colorScheme.primaryContainer.withValues(alpha: 0.30)
                        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: index == 0 ? 0.25 : 0.10),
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
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            Icon(_iconFor(item.weatherCode), color: theme.colorScheme.tertiary, size: 24),
                            Text(
                              '${item.temperature.round()}°',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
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
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.touch_app_rounded, size: 15, color: theme.colorScheme.tertiary),
              const SizedBox(width: 6),
              Text(
                'Tap an hour for the full forecast',
                style: theme.textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                  )),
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
                _PulseLegend(color: const Color(0xFF65B9D1), label: 'RAIN'),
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
      )),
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
    final tempHeight = 83.0;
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
          textDirection: TextDirection.ltr,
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

class _TemperatureCurvePainter extends CustomPainter {
  const _TemperatureCurvePainter({
    required this.items,
    required this.selectedIndex,
    required this.minTemperature,
    required this.maxTemperature,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
    required this.textColor,
    required this.highlightColor,
  });

  final List<HourForecast> items;
  final int selectedIndex;
  final double minTemperature;
  final double maxTemperature;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;
  final Color textColor;
  final Color highlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 12.0;
    const right = 12.0;
    const top = 16.0;
    const bottom = 30.0;
    final chartHeight = size.height - top - bottom;
    final chartWidth = size.width - left - right;
    final step = chartWidth / (items.length - 1);
    final span = (maxTemperature - minTemperature).abs().clamp(0.1, 1000).toDouble();

    Offset pointAt(int index) {
      final value = items[index].temperature;
      final normalized = ((value - minTemperature) / span).clamp(0.0, 1.0).toDouble();
      return Offset(
        left + step * index,
        top + chartHeight * (1 - normalized),
      );
    }

    final points = List<Offset>.generate(items.length, pointAt);
    final baseline = size.height - bottom + 2;

    for (var i = 0; i < 3; i++) {
      final y = top + chartHeight * i / 2;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        Paint()
          ..color = gridColor.withValues(alpha: 0.45)
          ..strokeWidth = 1,
      );
    }

    final curve = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final middle = (previous.dx + current.dx) / 2;
      curve.cubicTo(middle, previous.dy, middle, current.dy, current.dx, current.dy);
    }

    final area = Path.from(curve)
      ..lineTo(points.last.dx, baseline)
      ..lineTo(points.first.dx, baseline)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, top),
          Offset(0, baseline),
          [
            fillColor.withValues(alpha: 0.48),
            fillColor.withValues(alpha: 0.015),
          ],
        ),
    );
    canvas.drawPath(
      curve,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final selectedPoint = points[selectedIndex.clamp(0, points.length - 1).toInt()];
    canvas.drawLine(
      Offset(selectedPoint.dx, top),
      Offset(selectedPoint.dx, baseline),
      Paint()
        ..color = highlightColor.withValues(alpha: 0.55)
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      selectedPoint,
      8,
      Paint()..color = highlightColor.withValues(alpha: 0.18),
    );
    canvas.drawCircle(selectedPoint, 4.5, Paint()..color = highlightColor);

    final labelStyle = TextStyle(
      color: textColor,
      fontSize: 10,
      fontWeight: FontWeight.w500,
    );
    for (var i = 0; i < items.length; i++) {
      if (i % 3 != 0 && i != items.length - 1) continue;
      final label = i == 0
          ? 'Now'
          : DateFormat('ha').format(items[i].time).toLowerCase();
      final painter = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          (points[i].dx - painter.width / 2)
              .clamp(0.0, size.width - painter.width),
          size.height - 17,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TemperatureCurvePainter oldDelegate) =>
      oldDelegate.items != items ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.minTemperature != minTemperature ||
      oldDelegate.maxTemperature != maxTemperature ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.fillColor != fillColor;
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
                    Icon(
                      items[i].weatherCode == 0
                          ? Icons.wb_sunny_outlined
                          : Icons.cloud_outlined,
                      color: const Color(0xFFFFE7A8),
                      size: 20,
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
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Weather details'),
        backgroundColor: Colors.transparent,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
      ),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [_DetailsGrid(current: current, airQuality: airQuality)],
      ),
    );
  }
}

const Map<String, String> _airQualityLabels = {
  'us_aqi': 'US AIR QUALITY INDEX',
  'european_aqi': 'EU AIR QUALITY INDEX',
  'pm2_5': 'PM2.5',
  'pm10': 'PM10',
  'carbon_monoxide': 'CARBON MONOXIDE',
  'carbon_dioxide': 'CARBON DIOXIDE',
  'nitrogen_dioxide': 'NITROGEN DIOXIDE',
  'sulphur_dioxide': 'SULFUR DIOXIDE',
  'ozone': 'OZONE',
  'aerosol_optical_depth': 'AEROSOL OPTICAL DEPTH',
  'dust': 'DUST',
  'ammonia': 'AMMONIA',
  'methane': 'METHANE',
  'uv_index': 'AIR UV INDEX',
  'uv_index_clear_sky': 'CLEAR-SKY UV INDEX',
  'alder_pollen': 'ALDER POLLEN',
  'birch_pollen': 'BIRCH POLLEN',
  'grass_pollen': 'GRASS POLLEN',
  'mugwort_pollen': 'MUGWORT POLLEN',
  'olive_pollen': 'OLIVE POLLEN',
  'ragweed_pollen': 'RAGWEED POLLEN',
};

class _DetailsGrid extends StatelessWidget {
  const _DetailsGrid({required this.current, required this.airQuality});

  final CurrentWeather current;
  final AirQuality? airQuality;

  @override
  Widget build(BuildContext context) {
    final metrics = <(String, String, IconData)>[
      ('FEELS LIKE', '${current.apparentTemperature.round()}°', Icons.thermostat),
      ('DEW POINT', '${current.value('dew_point_2m').round()}°', Icons.thermostat_auto),
      ('UV INDEX', current.value('uv_index').toStringAsFixed(1), Icons.wb_sunny_outlined),
      ('HUMIDITY', '${current.humidity}%', Icons.water_drop_outlined),
      ('WIND', '${current.windSpeed.round()} km/h', Icons.air),
      ('WIND GUSTS', '${current.value('wind_gusts_10m').round()} km/h', Icons.air),
      ('CLOUD COVER', '${current.value('cloud_cover').round()}%', Icons.cloud_outlined),
      ('PRESSURE', '${current.value('pressure_msl').round()} hPa', Icons.speed),
    ];

    const usefulAirMetrics = {
      'us_aqi', 'pm2_5', 'pm10', 'ozone', 'nitrogen_dioxide',
      'sulphur_dioxide', 'carbon_monoxide',
    };
    if (airQuality != null) {
      for (final entry in airQuality!.values.entries) {
        if (!usefulAirMetrics.contains(entry.key)) continue;
        final value = entry.value;
        if (value == null) continue;
        final label = _airQualityLabels[entry.key] ?? entry.key.replaceAll('_', ' ').toUpperCase();
        final unit = entry.key.contains('aqi')
            ? ''
            : entry.key.contains('pollen')
                ? ' grains/m³'
                : entry.key == 'carbon_dioxide'
                    ? ' ppm'
                    : entry.key.contains('uv_index')
                        ? ''
                        : entry.key == 'aerosol_optical_depth'
                            ? ''
                            : ' µg/m³';
        metrics.add((label, '${value.toStringAsFixed(1)}$unit', Icons.science_outlined));
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 600 ? 4 : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            for (final item in metrics)
              _WeatherCard(
                title: item.$1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(item.$3, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 20),
                    const Spacer(),
                    Text(
                      item.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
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
    final card = Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: (title.contains('ALERT')
              ? colors.tertiaryContainer
              : title.contains('RAIN')
                  ? colors.secondaryContainer
                  : colors.surfaceContainerHigh)
          .withValues(alpha: 0.78),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.38)),
      ),
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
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
            const SizedBox(height: 17),
              child,
            ],
          ),
        ),
      ),
    );

    if (!enablePopup) return card;
    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: () => _showForecastPopup(
        context,
        0,
        _WeatherCard(title: title, enablePopup: false, child: child),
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
