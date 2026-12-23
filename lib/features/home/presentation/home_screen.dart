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
const _surface = Color(0x22FFFFFF);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    final wide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF285F91),
              Color(0xFF173D65),
              Color(0xFF0B213D),
            ],
          ),
        ),
        child: SafeArea(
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
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 40),
                    children: [
                      _LocationHeader(location: ref.watch(selectedLocationProvider)),
                      const SizedBox(height: 28),
                      _CurrentConditions(current: snapshot.current),
                      const SizedBox(height: 30),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _HourlyCard(items: snapshot.hourly, airQuality: snapshot.airQuality)),
                            const SizedBox(width: 16),
                            Expanded(child: _DailyCard(items: snapshot.daily)),
                          ],
                        )
                      else ...[
                        _HourlyCard(items: snapshot.hourly, airQuality: snapshot.airQuality),
                        const SizedBox(height: 16),
                        _DailyCard(items: snapshot.daily),
                      ],
                      const SizedBox(height: 16),
                      _DetailsEntryCard(current: snapshot.current, airQuality: snapshot.airQuality),
                      const SizedBox(height: 20),
                      const Center(
                        child: Text(
                          'Weather: Open-Meteo  •  Air quality: CAMS / Copernicus',
                          style: TextStyle(color: _textMuted, fontSize: 11),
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

class _LocationHeader extends ConsumerWidget {
  const _LocationHeader({required this.location});

  final WeatherLocation location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Search city',
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: const Color(0xFF173D65),
            builder: (_) => const _CitySearchSheet(),
          ),
          icon: const Icon(Icons.search, color: _textPrimary),
        ),
        Expanded(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.location_on_outlined, size: 17, color: _textMuted),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      location.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _textPrimary, fontSize: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                location.subtitle.isEmpty ? 'Selected location' : location.subtitle,
                style: const TextStyle(color: _textMuted),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Use my current location',
          onPressed: () => _useCurrentLocation(context, ref),
          icon: const Icon(Icons.my_location, color: _textPrimary),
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

    return Column(
      children: [
        Icon(icon, size: 82, color: const Color(0xFFFFE7A8)),
        const SizedBox(height: 4),
        Text(
          '${current.temperature.round()}°',
          style: const TextStyle(
            color: _textPrimary,
            fontSize: 92,
            height: 1.05,
            fontWeight: FontWeight.w200,
            letterSpacing: -5,
          ),
        ),
        const SizedBox(height: 4),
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
  const _HourlyCard({required this.items, required this.airQuality});

  final List<HourForecast> items;
  final AirQuality? airQuality;

  @override
  Widget build(BuildContext context) {
    return _WeatherCard(
      title: 'HOURLY FORECAST',
      child: SizedBox(
        height: 104,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 22),
          itemBuilder: (context, index) {
            final item = items[index];
            final label = index == 0
                ? 'Now'
                : DateFormat('ha').format(item.time);
            return Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: const TextStyle(color: _textMuted)),
                Icon(
                  item.weatherCode == 0
                      ? Icons.wb_sunny_rounded
                      : item.weatherCode >= 51
                          ? Icons.water_drop_rounded
                          : Icons.cloud_outlined,
                  color: const Color(0xFFFFE7A8),
                  size: 23,
                ),
                Text(
                  '${item.temperature.round()}°',
                  style: const TextStyle(
                    color: _textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${item.precipitationProbability}% rain',
                  style: const TextStyle(color: Color(0xFF9EDBFF), fontSize: 10),
                ),
                Text(
                  '${item.value('wind_speed_10m').round()} km/h wind',
                  style: const TextStyle(color: _textMuted, fontSize: 9),
                ),
                if (airHour?.values['us_aqi'] != null)
                  Text(
                    'AQI ${airHour!.value('us_aqi').round()}',
                    style: const TextStyle(color: Color(0xFFB7E6C5), fontSize: 9),
                  ),
              ],
            );
          },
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    Text(
                      'UV ${items[i].value('uv_index_max').toStringAsFixed(1)}',
                      style: const TextStyle(color: _textMuted, fontSize: 10),
                    ),
                    Text(
                      'Rain ${items[i].value('precipitation_probability_max').round()}%',
                      style: const TextStyle(color: _textMuted, fontSize: 10),
                    ),
                    Text(
                      'Wind ${items[i].value('wind_speed_10m_max').round()} km/h',
                      style: const TextStyle(color: _textMuted, fontSize: 10),
                    ),
                    if (items[i].sunrise != null)
                      Text(
                        'Sunrise ${DateFormat('h:mm a').format(DateTime.parse(items[i].sunrise!))}',
                        style: const TextStyle(color: _textMuted, fontSize: 10),
                      ),
                    if (items[i].sunset != null)
                      Text(
                        'Sunset ${DateFormat('h:mm a').format(DateTime.parse(items[i].sunset!))}',
                        style: const TextStyle(color: _textMuted, fontSize: 10),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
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
                    aqi == null ? 'Humidity, wind, UV and more' : 'Air quality index \${aqi.round()} · Humidity, wind and more',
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
      ('WIND DIRECTION', '${current.value('wind_direction_10m').round()}°', Icons.explore_outlined),
      ('PRECIPITATION', '${current.precipitation} mm', Icons.umbrella_outlined),
      ('RAIN', '${current.value('rain')} mm', Icons.grain),
      ('SHOWERS', '${current.value('showers')} mm', Icons.water),
      ('SNOWFALL', '${current.value('snowfall')} cm', Icons.ac_unit),
      ('CLOUD COVER', '${current.value('cloud_cover').round()}%', Icons.cloud_outlined),
      ('SEA LEVEL PRESSURE', '${current.value('pressure_msl').round()} hPa', Icons.speed),
      ('SURFACE PRESSURE', '${current.value('surface_pressure').round()} hPa', Icons.compress),
    ];

    if (airQuality != null) {
      for (final entry in airQuality!.values.entries) {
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
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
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
          const SizedBox(height: 17),
          child,
        ],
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
