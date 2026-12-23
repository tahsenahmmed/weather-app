import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

import '../../weather/data/geocoding_service.dart';
import '../../weather/data/weather_location.dart';

import '../../weather/application/weather_providers.dart';
import '../../weather/data/weather_models.dart';

const _textPrimary = Color(0xFFF4F8FF);
const _textMuted = Color(0xFFC5D6E8);

List<Color> _weatherPalette(int code, bool isDay) {
  if ([71, 73, 75, 77, 85, 86].contains(code)) return isDay ? [const Color(0xFF7896AD), const Color(0xFF45647F), const Color(0xFF263D55)] : [const Color(0xFF344B64), const Color(0xFF1F334A), const Color(0xFF101D30)];
  if (code >= 95) return isDay ? [const Color(0xFF53627D), const Color(0xFF26364F), const Color(0xFF101C30)] : [const Color(0xFF252D43), const Color(0xFF141D32), const Color(0xFF090F1D)];
  if (code >= 51) return isDay ? [const Color(0xFF557F9B), const Color(0xFF31536F), const Color(0xFF172D45)] : [const Color(0xFF253F59), const Color(0xFF172B42), const Color(0xFF0A1728)];
  if (code == 45 || code == 48 || code == 3) return isDay ? [const Color(0xFF71899A), const Color(0xFF465D70), const Color(0xFF26394B)] : [const Color(0xFF354858), const Color(0xFF202F40), const Color(0xFF101C2B)];
  if (code == 1 || code == 2) return isDay ? [const Color(0xFF477EAD), const Color(0xFF28577F), const Color(0xFF142F4D)] : [const Color(0xFF263F68), const Color(0xFF172B4D), const Color(0xFF0B1831)];
  return isDay ? [const Color(0xFF347EB5), const Color(0xFF1E5687), const Color(0xFF103454)] : [const Color(0xFF202F60), const Color(0xFF151F43), const Color(0xFF090F25)];
}

class _WeatherBackdrop extends StatefulWidget {
  const _WeatherBackdrop({
    required this.weatherCode,
    required this.isDay,
    required this.palette,
    required this.child,
  });

  final int weatherCode;
  final bool isDay;
  final List<Color> palette;
  final Widget child;

  @override
  State<_WeatherBackdrop> createState() => _WeatherBackdropState();
}

class _WeatherBackdropState extends State<_WeatherBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: widget.palette,
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => CustomPaint(
                painter: _WeatherMotionPainter(
                  weatherCode: widget.weatherCode,
                  isDay: widget.isDay,
                  progress: _controller.value,
                ),
              ),
            ),
          ),
        ),
        // Blur the moving weather scene progressively beneath the transparent
        // status bar, fading smoothly before the location header begins.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 154,
          child: IgnorePointer(
            child: ClipRect(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFFFFF),
                    Color(0xD9FFFFFF),
                    Color(0x66FFFFFF),
                    Color(0x00FFFFFF),
                  ],
                  stops: [0.0, 0.38, 0.72, 1.0],
                ).createShader(bounds),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                  child: Container(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _WeatherMotionPainter extends CustomPainter {
  const _WeatherMotionPainter({
    required this.weatherCode,
    required this.isDay,
    required this.progress,
  });

  final int weatherCode;
  final bool isDay;
  final double progress;

  bool get _isSnow => [71, 73, 75, 77, 85, 86].contains(weatherCode);
  bool get _isStorm => weatherCode >= 95;
  bool get _isRain => (weatherCode >= 51 && weatherCode <= 67) ||
      (weatherCode >= 80 && weatherCode <= 82);
  bool get _isCloudy => [1, 2, 3, 45, 48].contains(weatherCode);

  @override
  void paint(Canvas canvas, Size size) {
    if (isDay && !_isRain && !_isSnow && !_isStorm && !_isCloudy) {
      _paintSun(canvas, size);
    } else if (!isDay && !_isRain && !_isSnow && !_isStorm) {
      _paintStars(canvas, size);
    }

    if (_isCloudy || _isRain || _isSnow || _isStorm) {
      _paintClouds(canvas, size);
    }
    if (_isRain || _isStorm) _paintRain(canvas, size);
    if (_isSnow) _paintSnow(canvas, size);
    if (_isStorm) _paintLightning(canvas, size);
  }

  void _paintSun(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.82, size.height * 0.16);
    final pulse = 0.94 + 0.06 * math.sin(progress * math.pi * 2);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE6A3).withValues(alpha: 0.24 * pulse),
          const Color(0xFFFFD27A).withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 150));
    canvas.drawCircle(center, 150, glow);
    final sun = Paint()..color = const Color(0xFFFFE8B0).withValues(alpha: 0.72);
    canvas.drawCircle(center, 27 * pulse, sun);
  }

  void _paintStars(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFE3F0FF);
    for (var i = 0; i < 34; i++) {
      final x = ((i * 73.7) % size.width);
      final y = ((i * 47.3) % (size.height * 0.62));
      final twinkle = 0.35 + 0.55 *
          (0.5 + 0.5 * math.sin(progress * math.pi * 2 + i));
      paint.color = const Color(0xFFE3F0FF).withValues(alpha: twinkle);
      canvas.drawCircle(Offset(x, y), i % 5 == 0 ? 1.7 : 1.0, paint);
    }
  }

  void _paintClouds(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDCEBFA).withValues(alpha: _isRain || _isStorm ? 0.10 : 0.13);
    for (var i = 0; i < 3; i++) {
      final travel = (progress * size.width * 0.18 + i * size.width * 0.43) %
          (size.width + 240);
      final center = Offset(travel - 100, size.height * (0.19 + i * 0.12));
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 180, height: 42),
        paint,
      );
      canvas.drawCircle(center.translate(-35, -12), 28, paint);
      canvas.drawCircle(center.translate(5, -20), 38, paint);
      canvas.drawCircle(center.translate(43, -8), 26, paint);
    }
  }

  void _paintRain(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB9DFFF).withValues(alpha: 0.36)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 78; i++) {
      final x = (i * 61.3) % size.width;
      final baseY = (i * 83.9) % size.height;
      final y = (baseY + progress * size.height * 1.7) % size.height;
      canvas.drawLine(Offset(x, y), Offset(x - 5, y + 17), paint);
    }
  }

  void _paintSnow(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    for (var i = 0; i < 42; i++) {
      final x = ((i * 67.1 + math.sin(progress * math.pi * 2 + i) * 18) %
              size.width)
          .abs();
      final baseY = (i * 91.7) % size.height;
      final y = (baseY + progress * size.height * 0.65) % size.height;
      canvas.drawCircle(Offset(x, y), i % 4 == 0 ? 2.6 : 1.6, paint);
    }
  }

  void _paintLightning(Canvas canvas, Size size) {
    final flash = math.pow(
      math.max(0.0, math.sin(progress * math.pi * 8)),
      18,
    ).toDouble();
    if (flash < 0.35) return;
    final paint = Paint()
      ..color = const Color(0xFFD9E9FF).withValues(alpha: flash * 0.65)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.72, size.height * 0.17)
      ..lineTo(size.width * 0.67, size.height * 0.25)
      ..lineTo(size.width * 0.71, size.height * 0.25)
      ..lineTo(size.width * 0.64, size.height * 0.34);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WeatherMotionPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.weatherCode != weatherCode ||
      oldDelegate.isDay != isDay;
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    final wide = MediaQuery.sizeOf(context).width >= 760;

    final current = weather.valueOrNull?.current;
    final palette = _weatherPalette(current?.weatherCode ?? 0, current?.isDay ?? true);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: _WeatherBackdrop(
        weatherCode: current?.weatherCode ?? 0,
        isDay: current?.isDay ?? true,
        palette: palette,
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: weather.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: _textPrimary),
                ),
                error: (error, stack) => _ErrorView(
                  message: 'Weather data could not be loaded.',
                  onRetry: () => ref.invalidate(weatherProvider),
                ),
                data: (snapshot) => RefreshIndicator(
                  onRefresh: () => ref.refresh(weatherProvider.future),
                  color: const Color(0xFF173D65),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      MediaQuery.paddingOf(context).top + 16,
                      20,
                      32,
                    ),
                    children: [
                      _LocationHeader(location: ref.watch(selectedLocationProvider)),
                      const SizedBox(height: 22),
                      _CurrentConditions(current: snapshot.current),
                      const SizedBox(height: 22),
                      _WeatherAlertCard(
                        items: snapshot.hourly,
                        current: snapshot.current,
                      ),
                      if (snapshot.daily.isNotEmpty) ...[
                        _DayNightCycleCard(
                          current: snapshot.current,
                          day: snapshot.daily.first,
                        ),
                        const SizedBox(height: 16),
                      ],
                      _RainTimelineCard(items: snapshot.hourly),
                      const SizedBox(height: 16),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _HourlyCard(items: snapshot.hourly)),
                            const SizedBox(width: 16),
                            Expanded(child: _DailyCard(items: snapshot.daily)),
                          ],
                        )
                      else ...[
                        _HourlyCard(items: snapshot.hourly),
                        const SizedBox(height: 16),
                        _DailyCard(items: snapshot.daily),
                      ],
                      const SizedBox(height: 16),
                      _DetailsEntryCard(
                        current: snapshot.current,
                        airQuality: snapshot.airQuality,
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

class _LocationHeader extends ConsumerWidget {
  const _LocationHeader({required this.location});

  final WeatherLocation location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                location.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                location.subtitle.isEmpty ? 'Selected location' : location.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          tooltip: 'Search city',
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: const Color(0xFF173D65),
            builder: (_) => const _CitySearchSheet(),
          ),
          icon: const Icon(Icons.search_rounded, color: _textPrimary),
        ),
        PopupMenuButton<WeatherLocation>(
          tooltip: 'Saved locations',
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.bookmark_outline_rounded, color: _textPrimary),
          color: const Color(0xFF173D65),
          onSelected: (city) {
            ref.read(selectedLocationProvider.notifier).state = city;
            ref.invalidate(weatherProvider);
          },
          itemBuilder: (context) => savedLocations.isEmpty
              ? [
                  const PopupMenuItem<WeatherLocation>(
                    enabled: false,
                    child: Text(
                      'No saved places yet',
                      style: TextStyle(color: _textMuted),
                    ),
                  ),
                ]
              : savedLocations.map((city) {
                  return PopupMenuItem<WeatherLocation>(
                    value: city,
                    child: Text(city.name, style: const TextStyle(color: _textPrimary)),
                  );
                }).toList(),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          tooltip: 'Use my current location',
          onPressed: () => _useCurrentLocation(context, ref),
          icon: const Icon(Icons.my_location_rounded, color: _textPrimary),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          tooltip: isSaved ? 'Remove saved location' : 'Save location',
          onPressed: () => ref.read(savedLocationsProvider.notifier).toggle(location),
          icon: Icon(
            isSaved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
            color: _textPrimary,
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

  Future<void> _search(String query) async {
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
      final results = await _service.searchCities(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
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
            const Text('Find a city', style: TextStyle(color: _textPrimary, fontSize: 21, fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              style: const TextStyle(color: _textPrimary),
              decoration: InputDecoration(
                hintText: 'Search city or town',
                hintStyle: const TextStyle(color: _textMuted),
                prefixIcon: const Icon(Icons.search, color: _textMuted),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.09),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              onChanged: _search,
            ),
            const SizedBox(height: 12),
            if (_loading) const Center(child: CircularProgressIndicator(color: _textPrimary)),
            if (_error != null) Text(_error!, style: const TextStyle(color: Color(0xFFFFC4C4))),
            if (!_loading && _error == null && _controller.text.trim().length >= 2 && _results.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('No matching cities found.', style: TextStyle(color: _textMuted)),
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
                      leading: const Icon(Icons.location_city, color: _textMuted),
                      title: Text(city.name, style: const TextStyle(color: _textPrimary)),
                      subtitle: Text(city.subtitle, style: const TextStyle(color: _textMuted)),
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
    DateTime? parse(String? value) =>
        value == null ? null : DateTime.tryParse(value);
    final sunrise = parse(day?.sunrise);
    final sunset = parse(day?.sunset);
    final isDay = current.isDay;
    double progress = 0.5;
    if (sunrise != null && sunset != null && sunset.isAfter(sunrise)) {
      progress = (current.time.difference(sunrise).inSeconds /
              sunset.difference(sunrise).inSeconds)
          .clamp(0.0, 1.0)
          .toDouble();
    }

    return _WeatherCard(
      title: 'DAY & NIGHT',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                color: const Color(0xFFFFD98A),
                size: 21,
              ),
              const SizedBox(width: 9),
              Text(
                isDay ? 'Daylight' : 'Nighttime',
                style: const TextStyle(
                  color: _textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (sunset != null && sunrise != null)
                Text(
                  '${DateFormat('h:mm a').format(sunrise)} – '
                  '${DateFormat('h:mm a').format(sunset)}',
                  style: const TextStyle(color: _textMuted, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: 15),
          LayoutBuilder(
            builder: (context, constraints) {
              final x = 10 + (constraints.maxWidth - 20) * progress;
              return SizedBox(
                height: 30,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF344C86),
                            Color(0xFFFFC56E),
                            Color(0xFF344C86),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: x - 12,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFFD98A),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFFD98A)
                                  .withValues(alpha: 0.45),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sunrise',
                style: TextStyle(color: _textMuted, fontSize: 10),
              ),
              Text(
                'Sunset',
                style: TextStyle(color: _textMuted, fontSize: 10),
              ),
            ],
          ),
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
              Text(title, style: const TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              Text(
                eventTime == null ? 'Current temperature is ${current.temperature.round()}°C'
                    : 'Forecast around ${DateFormat('h a').format(eventTime)}',
                style: const TextStyle(color: _textMuted, fontSize: 12),
              ),
              const SizedBox(height: 3),
              const Text(
                'Forecast-based notice, not an official warning.',
                style: TextStyle(color: _textMuted, fontSize: 10),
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
            style: const TextStyle(color: _textPrimary, fontWeight: FontWeight.w600),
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
                Container(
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
                  style: const TextStyle(color: _textMuted, fontSize: 8),
                ),
              ],),
            ),),
        ],),
      ],),
    );
  }
}

class _CurrentConditions extends StatelessWidget {
  const _CurrentConditions({required this.current});

  final CurrentWeather current;

  @override
  Widget build(BuildContext context) {
    final icon = current.weatherCode == 0
        ? Icons.wb_sunny_rounded
        : current.weatherCode >= 51
            ? Icons.water_drop_rounded
            : Icons.cloud_rounded;

    final glowColor = current.weatherCode >= 95
        ? const Color(0xFF9CB8FF)
        : ([71, 73, 75, 77, 85, 86].contains(current.weatherCode)
            ? const Color(0xFFC9E9FF)
            : (current.weatherCode >= 51
                ? const Color(0xFF83D5FF)
                : (current.weatherCode == 0
                    ? const Color(0xFFFFD58A)
                    : const Color(0xFFB8D8FF))));

    return Column(
      children: [
        Icon(icon, size: 76, color: const Color(0xFFFFE7A8)),
        const SizedBox(height: 0),
        Text(
          '${current.temperature.round()}°',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _textPrimary,
            fontSize: 116,
            height: 1.0,
            fontWeight: FontWeight.w200,
            letterSpacing: -7,
            shadows: [
              Shadow(
                color: glowColor.withValues(alpha: 0.58),
                blurRadius: 42,
              ),
              Shadow(
                color: glowColor.withValues(alpha: 0.28),
                blurRadius: 72,
              ),
              Shadow(
                color: Colors.black.withValues(alpha: 0.24),
                offset: const Offset(0, 9),
                blurRadius: 18,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          weatherDescription(current.weatherCode),
          style: const TextStyle(color: _textPrimary, fontSize: 21),
        ),
        const SizedBox(height: 5),
        Text(
          'Feels like ${current.apparentTemperature.round()}°',
          style: const TextStyle(color: _textMuted, fontSize: 14),
        ),
      ],
    );
  }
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
            style: theme.textTheme.bodyMedium?.copyWith(color: _textMuted),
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
                final feelsLike = item.value('apparent_temperature').round();
                final wind = item.value('wind_speed_10m').round();
                final humidity = item.value('relative_humidity_2m').round();
                return SizedBox(
                  width: 112,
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
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        backgroundColor: theme.colorScheme.surfaceContainerHigh,
                        showDragHandle: true,
                        isScrollControlled: true,
                        builder: (_) => _HourlyDetailsSheet(item: item, label: label),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(label, style: theme.textTheme.labelLarge?.copyWith(color: _textPrimary)),
                            Icon(_iconFor(item.weatherCode), color: theme.colorScheme.tertiary, size: 26),
                            Text(
                              '${item.temperature.round()}°',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: _textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.thermostat_outlined, size: 13, color: _textMuted),
                                    const SizedBox(width: 3),
                                    Text('$feelsLike°', style: theme.textTheme.labelSmall?.copyWith(color: _textMuted)),
                                    const SizedBox(width: 7),
                                    const Icon(Icons.air_rounded, size: 13, color: _textMuted),
                                    const SizedBox(width: 2),
                                    Text('$wind', style: theme.textTheme.labelSmall?.copyWith(color: _textMuted)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.water_drop_outlined, size: 12, color: Color(0xFF9EDBFF)),
                                    const SizedBox(width: 3),
                                    Text('${item.precipitationProbability}%', style: theme.textTheme.labelSmall?.copyWith(color: const Color(0xFF9EDBFF))),
                                    const SizedBox(width: 7),
                                    const Icon(Icons.opacity_rounded, size: 12, color: _textMuted),
                                    const SizedBox(width: 2),
                                    Text('$humidity%', style: theme.textTheme.labelSmall?.copyWith(color: _textMuted)),
                                  ],
                                ),
                              ],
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
                style: theme.textTheme.labelMedium?.copyWith(color: _textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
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
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: _textMuted),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              weatherDescription(item.weatherCode),
              style: const TextStyle(color: _textMuted, fontSize: 14),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(Icons.thermostat_rounded, color: Color(0xFFFFD98A), size: 30),
                const SizedBox(width: 10),
                Text(
                  '${item.temperature.round()}°',
                  style: const TextStyle(
                    color: _textPrimary,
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
                        Icon(metric.$3, color: _textMuted, size: 18),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(metric.$2, style: const TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                              Text(metric.$1, style: const TextStyle(color: _textMuted, fontSize: 10)),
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
              onTap: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                showDragHandle: true,
                isScrollControlled: true,
                builder: (_) => _DailyDetailsSheet(
                  item: items[i],
                  isToday: i == 0,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        i == 0 ? 'Today' : DateFormat('EEE').format(items[i].date),
                        style: const TextStyle(color: _textPrimary),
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
                      style: const TextStyle(color: _textMuted),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 38,
                      child: Text(
                        '${items[i].maxTemperature.round()}°',
                        textAlign: TextAlign.end,
                        style: const TextStyle(color: _textPrimary),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded, color: _textMuted, size: 18),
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
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: _textMuted),
                ),
              ],
            ),
            Text(
              weatherDescription(item.weatherCode),
              style: const TextStyle(color: _textMuted, fontSize: 14),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.thermostat_rounded, color: Color(0xFFFFD98A), size: 28),
                const SizedBox(width: 9),
                Text(
                  '${item.minTemperature.round()}°',
                  style: const TextStyle(color: _textMuted, fontSize: 27, fontWeight: FontWeight.w300),
                ),
                const SizedBox(width: 12),
                Text(
                  '${item.maxTemperature.round()}°',
                  style: const TextStyle(color: _textPrimary, fontSize: 38, fontWeight: FontWeight.w300),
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
                        Icon(metric.$3, color: _textMuted, size: 18),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(metric.$2, style: const TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                              Text(metric.$1, style: const TextStyle(color: _textMuted, fontSize: 10)),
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
            Text(label, style: const TextStyle(color: _textMuted, fontSize: 11)),
            Text(DateFormat('h:mm a').format(time), style: const TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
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
            const Icon(Icons.tune_rounded, color: _textMuted, size: 25),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Explore all conditions', style: TextStyle(color: _textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    aqi == null ? 'Humidity, wind, UV and more' : 'Air quality index ${aqi.round()} · Humidity, wind and more',
                    style: const TextStyle(color: _textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: _textMuted, size: 16),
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
      backgroundColor: const Color(0xFF102C4B),
      appBar: AppBar(
        title: const Text('Weather details'),
        backgroundColor: Colors.transparent,
        foregroundColor: _textPrimary,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF285F91), Color(0xFF0B213D)],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [_DetailsGrid(current: current, airQuality: airQuality)],
        ),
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
                    Icon(item.$3, color: _textMuted, size: 20),
                    const Spacer(),
                    Text(
                      item.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _textPrimary,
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

class _WeatherCard extends StatelessWidget {
  const _WeatherCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        // A single shared glass treatment keeps every information card
        // equally frosted while the animated weather scene moves behind it.
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.17),
                Colors.white.withValues(alpha: 0.075),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.035),
                blurRadius: 1,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _textMuted,
                  fontSize: 10,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 52, color: _textMuted),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
