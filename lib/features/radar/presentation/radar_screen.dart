import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/feedback/app_haptics.dart';
import '../../weather/data/weather_location.dart';
import '../../home/presentation/expressive.dart';

enum _WeatherLayer { rain, clouds, temperature, wind, humidity, uv, pressure }

class _WeatherGridPoint {
  const _WeatherGridPoint({required this.point, required this.values});
  final LatLng point;
  final Map<String, double> values;
  double value(String key) => values[key] ?? 0;
}
class _RadarFrame {
  const _RadarFrame({required this.time, required this.path});

  final int time;
  final String path;

  factory _RadarFrame.fromJson(Map<String, dynamic> json) => _RadarFrame(
        time: (json['time'] as num).toInt(),
        path: json['path'] as String,
      );
}

class _RadarData {
  const _RadarData({
    required this.host,
    required this.frames,
    required this.source,
    required this.maxNativeZoom,
  });

  final String host;
  final List<_RadarFrame> frames;
  final String source;
  final int maxNativeZoom;

  factory _RadarData.fromJson(
    Map<String, dynamic> json, {
    required String source,
    required int maxNativeZoom,
    bool includeNowcast = false,
  }) {
    final radar = json['radar'] as Map<String, dynamic>? ?? {};
    final rawFrames = <dynamic>[
      ...(radar['past'] as List<dynamic>? ?? []),
      if (includeNowcast) ...(radar['nowcast'] as List<dynamic>? ?? []),
    ];
    final frames = rawFrames
        .whereType<Map<String, dynamic>>()
        .map(_RadarFrame.fromJson)
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    return _RadarData(
      host: json['host'] as String,
      frames: frames,
      source: source,
      maxNativeZoom: maxNativeZoom,
    );
  }
}

class RadarEntryCard extends StatelessWidget {
  const RadarEntryCard({super.key, required this.location});

  final WeatherLocation location;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: colors.surfaceContainerHigh,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: ExpressivePressable(
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Theme(
                data: Theme.of(context),
                child: RadarScreen(location: location),
              ),
            ),
          ),
          child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.radar_rounded,
                  color: colors.onPrimaryContainer,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WEATHER RADAR',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Track rain around ${location.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Live radar · local weather model layers',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 17,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class RadarScreen extends StatefulWidget {
  const RadarScreen({super.key, required this.location});

  final WeatherLocation location;

  @override
  State<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends State<RadarScreen> {
  static const _libreWxrApiUrl =
      'https://api.librewxr.net/public/weather-maps.json';
  static const _rainViewerApiUrl =
      'https://api.rainviewer.com/public/weather-maps.json';
  static const _animationStep = Duration(milliseconds: 650);

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  _RadarData? _data;
  int _frameIndex = 0;
  bool _loading = true;
  bool _playing = false;
  String? _error;
  _WeatherLayer _selectedLayer = _WeatherLayer.rain;
  List<_WeatherGridPoint> _weatherGrid = const [];
  bool _gridLoading = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadRadar();
    _loadWeatherGrid();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _dio.close();
    super.dispose();
  }

  Future<void> _loadRadar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _RadarData? data;
      Object? primaryError;

      // LibreWXR provides observed frames and a short nowcast. RainViewer
      // remains a compatible fallback if LibreWXR metadata is unavailable.
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          _libreWxrApiUrl,
        );
        final payload = response.data;
        if (payload == null) {
          throw const FormatException('Empty LibreWXR response');
        }
        final candidate = _RadarData.fromJson(
          payload,
          source: 'LibreWXR',
          maxNativeZoom: 12,
          includeNowcast: true,
        );
        if (candidate.frames.isEmpty) {
          throw const FormatException('LibreWXR returned no radar frames');
        }
        data = candidate;
      } catch (error) {
        primaryError = error;
      }

      if (data == null) {
        final response = await _dio.get<Map<String, dynamic>>(
          _rainViewerApiUrl,
        );
        final payload = response.data;
        if (payload == null) {
          throw FormatException('Both radar feeds returned empty responses: $primaryError');
        }
        final candidate = _RadarData.fromJson(
          payload,
          source: 'RainViewer fallback',
          maxNativeZoom: 7,
        );
        if (candidate.frames.isEmpty) {
          throw const FormatException('RainViewer returned no radar frames');
        }
        data = candidate;
      }

      final resolvedData = data;
      if (!mounted) return;
      setState(() {
        _data = resolvedData;
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final latestObserved = resolvedData.frames.lastIndexWhere(
          (frame) => frame.time <= now,
        );
        _frameIndex = latestObserved < 0
            ? resolvedData.frames.length - 1
            : latestObserved;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Radar imagery is temporarily unavailable. Check your '
            'connection and try again.';
      });
    }
  }

  Future<void> _loadWeatherGrid() async {
    if (mounted) setState(() => _gridLoading = true);
    try {
      // Denser sampling produces readable weather cells instead of oversized blobs.
      const spacing = 0.22;
      final latitudes = <double>[];
      final longitudes = <double>[];
      for (var row = -4; row <= 4; row++) {
        for (var column = -4; column <= 4; column++) {
          latitudes.add(widget.location.latitude + row * spacing);
          longitudes.add(widget.location.longitude + column * spacing);
        }
      }
      final response = await _dio.get<dynamic>(
        'https://api.open-meteo.com/v1/forecast',
        queryParameters: {
          'latitude': latitudes.join(','),
          'longitude': longitudes.join(','),
          'current': 'temperature_2m,cloud_cover,wind_speed_10m,relative_humidity_2m,uv_index,pressure_msl',
          'timezone': 'auto',
        },
      );
      final raw = response.data;
      if (raw is! List) throw const FormatException('Invalid weather grid');
      final points = <_WeatherGridPoint>[];
      for (var i = 0; i < raw.length && i < latitudes.length; i++) {
        final item = raw[i];
        if (item is! Map || item['current'] is! Map) continue;
        final current = Map<String, dynamic>.from(item['current'] as Map);
        final values = <String, double>{};
        for (final key in ['temperature_2m', 'cloud_cover', 'wind_speed_10m', 'relative_humidity_2m', 'uv_index', 'pressure_msl']) {
          if (current[key] is num) values[key] = (current[key] as num).toDouble();
        }
        points.add(_WeatherGridPoint(point: LatLng(latitudes[i], longitudes[i]), values: values));
      }
      if (!mounted) return;
      setState(() { _weatherGrid = points; _gridLoading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _gridLoading = false);
    }
  }

  String get _layerValueKey {
    switch (_selectedLayer) {
      case _WeatherLayer.clouds: return 'cloud_cover';
      case _WeatherLayer.temperature: return 'temperature_2m';
      case _WeatherLayer.wind: return 'wind_speed_10m';
      case _WeatherLayer.humidity: return 'relative_humidity_2m';
      case _WeatherLayer.uv: return 'uv_index';
      case _WeatherLayer.pressure: return 'pressure_msl';
      case _WeatherLayer.rain: return '';
    }
  }

  Color _layerColor(double value) {
    switch (_selectedLayer) {
      case _WeatherLayer.clouds:
        if (value < 20) return const Color(0xFF8BC9F5);
        if (value < 50) return const Color(0xFF56B4A8);
        if (value < 80) return const Color(0xFF8B9BB2);
        return const Color(0xFF596579);
      case _WeatherLayer.temperature:
        if (value < 10) return const Color(0xFF438CE0);
        if (value < 20) return const Color(0xFF42B9B0);
        if (value < 30) return const Color(0xFFFFB547);
        return const Color(0xFFE85D52);
      case _WeatherLayer.wind:
        if (value < 10) return const Color(0xFF55B98A);
        if (value < 20) return const Color(0xFFB6C94C);
        if (value < 35) return const Color(0xFFFFA34A);
        return const Color(0xFFE65B58);
      case _WeatherLayer.humidity:
        if (value < 35) return const Color(0xFFE5A34B);
        if (value < 60) return const Color(0xFF64B9A8);
        if (value < 80) return const Color(0xFF559FE0);
        return const Color(0xFF7776C8);
      case _WeatherLayer.uv:
        if (value < 3) return const Color(0xFF55B98A);
        if (value < 6) return const Color(0xFFE3C34D);
        if (value < 8) return const Color(0xFFF39A42);
        return const Color(0xFFE65B58);
      case _WeatherLayer.pressure:
        if (value < 1000) return const Color(0xFFE68B55);
        if (value < 1015) return const Color(0xFF58B7A8);
        return const Color(0xFF578FCE);
      case _WeatherLayer.rain: return Colors.transparent;
    }
  }

  String _layerLabel(_WeatherLayer layer) {
    switch (layer) {
      case _WeatherLayer.rain: return 'Rain';
      case _WeatherLayer.clouds: return 'Clouds';
      case _WeatherLayer.temperature: return 'Temperature';
      case _WeatherLayer.wind: return 'Wind';
      case _WeatherLayer.humidity: return 'Humidity';
      case _WeatherLayer.uv: return 'UV index';
      case _WeatherLayer.pressure: return 'Pressure';
    }
  }

  String get _layerDescription {
    switch (_selectedLayer) {
      case _WeatherLayer.rain: return _data?.source == 'LibreWXR'
          ? 'Observed rain + short-range nowcast · LibreWXR'
          : 'Observed rain · ${_data?.source ?? 'radar feed'}';
      case _WeatherLayer.clouds: return 'Cloud cover · percentage';
      case _WeatherLayer.temperature: return 'Air temperature · °C';
      case _WeatherLayer.wind: return 'Wind speed · km/h';
      case _WeatherLayer.humidity: return 'Relative humidity · percentage';
      case _WeatherLayer.uv: return 'UV index · exposure strength';
      case _WeatherLayer.pressure: return 'Sea-level pressure · hPa';
    }
  }

  String _valueText(double value) {
    switch (_selectedLayer) {
      case _WeatherLayer.rain: return '';
      case _WeatherLayer.clouds:
      case _WeatherLayer.humidity: return '${value.round()}%';
      case _WeatherLayer.temperature: return '${value.toStringAsFixed(1)}°C';
      case _WeatherLayer.wind: return '${value.toStringAsFixed(1)} km/h';
      case _WeatherLayer.uv: return value.toStringAsFixed(1);
      case _WeatherLayer.pressure: return '${value.round()} hPa';
    }
  }

  List<(String, Color)> get _legendItems {
    switch (_selectedLayer) {
      case _WeatherLayer.rain:
        return [('Light', const Color(0xFF80D8FF)), ('Moderate', const Color(0xFF28A9E0)), ('Heavy', const Color(0xFF35C66B)), ('Very heavy', const Color(0xFFFFD43B)), ('Intense', const Color(0xFFFF7043)), ('Extreme', const Color(0xFFE53935))];
      case _WeatherLayer.clouds:
        return [('Clear', const Color(0xFF8BC9F5)), ('Partly cloudy', const Color(0xFF56B4A8)), ('Mostly cloudy', const Color(0xFF8B9BB2)), ('Overcast', const Color(0xFF596579))];
      case _WeatherLayer.temperature:
        return [('<10°C', const Color(0xFF438CE0)), ('10–19°C', const Color(0xFF42B9B0)), ('20–29°C', const Color(0xFFFFB547)), ('30°C+', const Color(0xFFE85D52))];
      case _WeatherLayer.wind:
        return [('Calm', const Color(0xFF55B98A)), ('Light', const Color(0xFFB6C94C)), ('Breezy', const Color(0xFFFFA34A)), ('Strong', const Color(0xFFE65B58))];
      case _WeatherLayer.humidity:
        return [('Dry', const Color(0xFFE5A34B)), ('Comfortable', const Color(0xFF64B9A8)), ('Humid', const Color(0xFF559FE0)), ('Very humid', const Color(0xFF7776C8))];
      case _WeatherLayer.uv:
        return [('Low 0–2', const Color(0xFF55B98A)), ('Moderate 3–5', const Color(0xFFE3C34D)), ('High 6–7', const Color(0xFFF39A42)), ('Very high 8+', const Color(0xFFE65B58))];
      case _WeatherLayer.pressure:
        return [('Low <990', const Color(0xFFE68B55)), ('Typical 990–1014', const Color(0xFF58B7A8)), ('High 1015+', const Color(0xFF578FCE))];
    }
  }

  String _interpretValue(double value) {
    switch (_selectedLayer) {
      case _WeatherLayer.rain: return 'Observed precipitation from radar';
      case _WeatherLayer.clouds: return value < 20 ? 'Mostly clear sky' : value < 50 ? 'Some cloud cover' : value < 80 ? 'Mostly cloudy' : 'Overcast conditions';
      case _WeatherLayer.temperature: return value < 10 ? 'Cool air' : value < 20 ? 'Mild conditions' : value < 30 ? 'Warm conditions' : 'Hot conditions';
      case _WeatherLayer.wind: return value < 10 ? 'Light wind' : value < 20 ? 'Gentle breeze' : value < 35 ? 'Breezy conditions' : 'Strong wind';
      case _WeatherLayer.humidity: return value < 30 ? 'Dry air' : value < 60 ? 'Moderate moisture' : value < 80 ? 'Humid air' : 'Very humid air';
      case _WeatherLayer.uv: return value < 3 ? 'Low UV exposure' : value < 6 ? 'Moderate UV exposure' : value < 8 ? 'High UV exposure' : value < 11 ? 'Very high UV exposure' : 'Extreme UV exposure';
      case _WeatherLayer.pressure: return value < 990 ? 'Relatively low pressure' : value < 1015 ? 'Typical pressure range' : 'Relatively high pressure';
    }
  }

  _WeatherGridPoint? get _nearestGridPoint {
    if (_weatherGrid.isEmpty) return null;
    final origin = LatLng(widget.location.latitude, widget.location.longitude);
    return _weatherGrid.reduce(
      (a, b) =>
          const Distance().as(LengthUnit.Meter, origin, a.point) <
                  const Distance().as(LengthUnit.Meter, origin, b.point)
              ? a
              : b,
    );
  }

  void _togglePlayback() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
      return;
    }
    final frames = _data?.frames ?? [];
    if (frames.length < 2) return;
    setState(() => _playing = true);
    _timer = Timer.periodic(_animationStep, (_) {
      if (!mounted || !_playing) return;
      final count = _data?.frames.length ?? 0;
      if (count == 0) return;
      setState(() => _frameIndex = (_frameIndex + 1) % count);
    });
  }

  void _selectFrame(int index) {
    _timer?.cancel();
    setState(() {
      _playing = false;
      _frameIndex = index;
    });
  }

  String _formatFrameTime(int timestamp) {
    final time =
        DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true);
    final minutes = time.difference(DateTime.now().toUtc()).inMinutes;
    final relative = minutes.abs() < 5
        ? 'now'
        : minutes < 0
            ? '${-minutes} min ago'
            : 'in $minutes min';
    return '${DateFormat('h:mm a').format(time.toLocal())} · $relative';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final data = _data;
    final frames = data?.frames ?? const <_RadarFrame>[];
    final selectedFrame =
        frames.isEmpty ? null : frames[_frameIndex.clamp(0, frames.length - 1).toInt()];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather layers'),
        actions: [
          IconButton(
            tooltip: 'Refresh radar',
            onPressed: _loading ? null : () { AppHaptics.mediumImpact(); _loadRadar(); _loadWeatherGrid(); },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Text(
              widget.location.name,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 3),
            Text(
              _selectedLayer == _WeatherLayer.rain
                  ? 'Precipitation · observed frames${data?.source == 'LibreWXR' ? ' + short-range nowcast' : ''}'
                  : 'Live modelled conditions around this location',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 14),
            Card(
              elevation: 0,
              color: colors.surfaceContainerHigh,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('MAP LAYERS', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant, fontWeight: FontWeight.w800, letterSpacing: 1)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _WeatherLayer.values
                        .map(
                          (layer) => ChoiceChip(
                            label: Text(_layerLabel(layer)),
                            selected: _selectedLayer == layer,
                            onSelected: (_) {
                              AppHaptics.selection();
                              setState(() => _selectedLayer = layer);
                              if (layer != _WeatherLayer.rain &&
                                  _weatherGrid.isEmpty &&
                                  !_gridLoading) {
                                _loadWeatherGrid();
                              }
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _layerDescription,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ),
                      if (_gridLoading &&
                          _selectedLayer != _WeatherLayer.rain)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: LoadingIndicator(semanticsLabel: 'Loading weather layer'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: SizedBox(
                height: 430,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FlutterMap(
                      key: const ValueKey('weather-radar-map'),
                      options: MapOptions(
                        initialCenter: LatLng(
                          widget.location.latitude,
                          widget.location.longitude,
                        ),
                        initialZoom: 5.5,
                        minZoom: 3,
                        maxZoom: data?.maxNativeZoom.toDouble() ?? 7,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.weather_app',
                          maxZoom: 19,
                        ),
                        if (_selectedLayer == _WeatherLayer.rain && data != null && selectedFrame != null)
                          TileLayer(
                            key: ValueKey(selectedFrame.path),
                            urlTemplate: '${data.host}${selectedFrame.path}/256/{z}/{x}/{y}/2/1_1.png',
                            userAgentPackageName: 'com.example.weather_app',
                            maxNativeZoom: data.maxNativeZoom,
                            maxZoom: data.maxNativeZoom.toDouble(),
                            tileBuilder: (context, tileWidget, tile) => AnimatedOpacity(
                              opacity: 0.78,
                              duration: const Duration(milliseconds: 280),
                              child: tileWidget,
                            ),
                          ),
                        if (_selectedLayer != _WeatherLayer.rain)
                          PolygonLayer(
                            polygons: _weatherGrid.map((sample) {
                              const half = 0.11;
                              final shade = _layerColor(sample.value(_layerValueKey));
                              return Polygon(
                                points: [
                                  LatLng(sample.point.latitude - half, sample.point.longitude - half),
                                  LatLng(sample.point.latitude - half, sample.point.longitude + half),
                                  LatLng(sample.point.latitude + half, sample.point.longitude + half),
                                  LatLng(sample.point.latitude + half, sample.point.longitude - half),
                                ],
                                color: shade.withValues(alpha: 0.48),
                                borderColor: shade.withValues(alpha: 0.16),
                                borderStrokeWidth: 0.35,
                              );
                            }).toList(),
                          ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: LatLng(
                                widget.location.latitude,
                                widget.location.longitude,
                              ),
                              width: 46,
                              height: 46,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colors.primary,
                                  border: Border.all(
                                    color: colors.surface,
                                    width: 4,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.my_location_rounded,
                                  color: colors.onPrimary,
                                  size: 19,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: colors.error,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                'RADAR',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: colors.onSurface,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_loading)
                      ColoredBox(
                        color: colors.surfaceContainerHigh,
                        child: const Center(
                          child: LoadingIndicator(semanticsLabel: 'Loading radar'),
                        ),
                      ),
                    if (_error != null)
                      ColoredBox(
                        color: colors.surfaceContainerHigh,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.cloud_off_rounded,
                                  size: 38,
                                  color: colors.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                Text(_error!, textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: _loadRadar,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Try again'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                          child: Text(
                            '© OpenStreetMap',
                            style: TextStyle(fontSize: 10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_selectedLayer != _WeatherLayer.rain) ...[
              Card(
                elevation: 0,
                color: colors.surfaceContainerHigh,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AT YOUR LOCATION', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      const SizedBox(height: 7),
                      if (_nearestGridPoint != null) ...[
                        Text(_valueText(_nearestGridPoint!.value(_layerValueKey)), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -1)),
                        Text(_interpretValue(_nearestGridPoint!.value(_layerValueKey)), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                      ] else
                        Text(_gridLoading ? 'Sampling nearby conditions…' : 'Layer data unavailable. Refresh to try again.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                      const SizedBox(height: 15),
                      Text('MAP LEGEND', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 14,
                        runSpacing: 10,
                        children: _legendItems
                            .map(
                              (entry) => Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: entry.$2,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    entry.$1,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: colors.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 11),
                      Text('Each colored cell represents a model sample, not a precise boundary. The map visualizes a coarse Open-Meteo grid; colors do not indicate observed radar.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant, height: 1.35)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_selectedLayer == _WeatherLayer.rain) ...[
              Card(
                elevation: 0,
                color: colors.surfaceContainerHigh,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PRECIPITATION INTENSITY', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          for (final color in [const Color(0xFF80D8FF), const Color(0xFF28A9E0), const Color(0xFF35C66B), const Color(0xFFFFD43B), const Color(0xFFFF7043), const Color(0xFFE53935)])
                            Expanded(child: Container(height: 8, margin: const EdgeInsets.only(right: 3), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)))),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Lighter', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
                          Text('Heavier', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Color indicates relative precipitation intensity in the radar image. It is not a forecast or a calibrated rainfall total.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant, height: 1.35)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_selectedLayer == _WeatherLayer.rain) ...[
              Card(
              elevation: 0,
              color: colors.surfaceContainerHigh,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedFrame == null
                                ? 'Radar timeline'
                                : '${_formatFrameTime(selectedFrame.time)}'
                                    '${selectedFrame.time * 1000 > DateTime.now().millisecondsSinceEpoch ? ' · forecast' : ''}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          frames.isEmpty
                              ? '—'
                              : '${_frameIndex + 1} / ${frames.length}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                    Slider(
                      value: frames.length < 2
                          ? 0
                          : _frameIndex.toDouble(),
                      min: 0,
                      max: frames.length > 1
                          ? (frames.length - 1).toDouble()
                          : 1,
                      divisions: frames.length > 1 ? frames.length - 1 : null,
                      onChanged: frames.length < 2
                          ? null
                          : (value) {
                              if (value.round() != _frameIndex) {
                                AppHaptics.selection();
                              }
                              _selectFrame(value.round());
                            },
                    ),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Previous frame',
                          onPressed: frames.length < 2
                              ? null
                              : () {
                                  AppHaptics.selection();
                                  _selectFrame(
                                    (_frameIndex - 1)
                                        .clamp(0, frames.length - 1)
                                        .toInt(),
                                  );
                                },
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed:
                              frames.length < 2
                              ? null
                              : () {
                                  AppHaptics.mediumImpact();
                                  _togglePlayback();
                                },
                          icon: Icon(
                            _playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(_playing ? 'Pause' : 'Play radar'),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: 'Next frame',
                          onPressed: frames.length < 2
                              ? null
                              : () {
                                  AppHaptics.selection();
                                  _selectFrame(
                                    (_frameIndex + 1)
                                        .clamp(0, frames.length - 1)
                                        .toInt(),
                                  );
                                },
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                        const Spacer(),
                        Text(
                          '10 min / frame',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              children: [
                TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse('https://librewxr.net/')),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text('LibreWXR'),
                ),
                TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text('OpenStreetMap'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedLayer == _WeatherLayer.rain
                        ? 'Radar source: ${data?.source ?? 'LibreWXR / RainViewer'}. Forecast frames are short-range extrapolations, not guaranteed rainfall. LibreWXR data is provided under CC BY 4.0; RainViewer is used only if the primary feed is unavailable.'
                        : 'Weather layers are model-based estimates sampled across the surrounding area, not direct radar or satellite observations. Source: Open-Meteo.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.4,
                        ),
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
