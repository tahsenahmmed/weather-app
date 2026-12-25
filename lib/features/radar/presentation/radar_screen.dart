import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../weather/data/weather_location.dart';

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
  const _RadarData({required this.host, required this.frames});

  final String host;
  final List<_RadarFrame> frames;

  factory _RadarData.fromJson(Map<String, dynamic> json) {
    final radar = json['radar'] as Map<String, dynamic>? ?? {};
    final rawFrames = radar['past'] as List<dynamic>? ?? [];
    final frames = rawFrames
        .whereType<Map<String, dynamic>>()
        .map(_RadarFrame.fromJson)
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    return _RadarData(
      host: json['host'] as String? ?? 'https://tilecache.rainviewer.com',
      frames: frames,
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
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RadarScreen(location: location),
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
                      'Live map · 2-hour radar loop',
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
  static const _apiUrl =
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
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadRadar();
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
      final response = await _dio.get<Map<String, dynamic>>(_apiUrl);
      final payload = response.data;
      if (payload == null) throw const FormatException('Empty radar response');
      final data = _RadarData.fromJson(payload);
      if (data.frames.isEmpty) {
        throw const FormatException('No radar frames are currently available.');
      }
      if (!mounted) return;
      setState(() {
        _data = data;
        _frameIndex = data.frames.length - 1;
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

  String _formatFrameTime(int timestamp) =>
      DateFormat('EEE, h:mm a').format(
        DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true)
            .toLocal(),
      );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final data = _data;
    final frames = data?.frames ?? const <_RadarFrame>[];
    final selectedFrame =
        frames.isEmpty ? null : frames[_frameIndex.clamp(0, frames.length - 1).toInt()];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather radar'),
        actions: [
          IconButton(
            tooltip: 'Refresh radar',
            onPressed: _loading ? null : _loadRadar,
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
              'Precipitation radar · Past 2 hours',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 14),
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
                        maxZoom: 7,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.weather_app',
                          maxZoom: 19,
                        ),
                        if (data != null && selectedFrame != null)
                          TileLayer(
                            key: ValueKey(selectedFrame.path),
                            urlTemplate:
                                '${data.host}${selectedFrame.path}/256/{z}/{x}/{y}/2/1_1.png',
                            userAgentPackageName: 'com.example.weather_app',
                            maxNativeZoom: 7,
                            maxZoom: 7,
                            tileBuilder: (context, tileWidget, tile) =>
                                AnimatedOpacity(
                              opacity: 0.78,
                              duration: const Duration(milliseconds: 280),
                              child: tileWidget,
                            ),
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
                          color: colors.surface.withValues(alpha: 0.92),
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
                        color: colors.surface.withValues(alpha: 0.55),
                        child: const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    if (_error != null)
                      ColoredBox(
                        color: colors.surface.withValues(alpha: 0.9),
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
                                : _formatFrameTime(selectedFrame.time),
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
                          : (value) => _selectFrame(value.round()),
                    ),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Previous frame',
                          onPressed: frames.length < 2
                              ? null
                              : () => _selectFrame(
                                  (_frameIndex - 1)
                                      .clamp(0, frames.length - 1)
                                      .toInt(),
                                ),
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed:
                              frames.length < 2 ? null : _togglePlayback,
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
                              : () => _selectFrame(
                                  (_frameIndex + 1)
                                      .clamp(0, frames.length - 1)
                                      .toInt(),
                                ),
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
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              children: [
                TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse('https://www.rainviewer.com/')),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text('RainViewer'),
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
                    'Radar shows observed precipitation, not a rain forecast. '
                    'Coverage and update availability vary by region. '
                    'Radar source: RainViewer.',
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
