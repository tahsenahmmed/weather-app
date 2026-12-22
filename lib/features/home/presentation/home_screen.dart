import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
                      const _LocationHeader(),
                      const SizedBox(height: 28),
                      _CurrentConditions(current: snapshot.current),
                      const SizedBox(height: 30),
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
                      _DetailsGrid(current: snapshot.current),
                      const SizedBox(height: 20),
                      const Center(
                        child: Text(
                          'Weather data provided by Open-Meteo',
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

class _LocationHeader extends StatelessWidget {
  const _LocationHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_on_outlined, size: 17, color: _textMuted),
            SizedBox(width: 5),
            Text('Dhaka', style: TextStyle(color: _textPrimary, fontSize: 20)),
          ],
        ),
        SizedBox(height: 4),
        Text('Current location', style: TextStyle(color: _textMuted)),
      ],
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
  const _HourlyCard({required this.items});

  final List<HourForecast> items;

  @override
  Widget build(BuildContext context) {
    return _WeatherCard(
      title: 'HOURLY FORECAST',
      child: SizedBox(
        height: 112,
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
                const Icon(
                  Icons.cloud_outlined,
                  color: Color(0xFFFFE7A8),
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
                  '${item.precipitationProbability}%',
                  style: const TextStyle(color: Color(0xFF9EDBFF), fontSize: 11),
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
          ],
        ],
      ),
    );
  }
}

class _DetailsGrid extends StatelessWidget {
  const _DetailsGrid({required this.current});

  final CurrentWeather current;

  @override
  Widget build(BuildContext context) {
    final details = [
      ('FEELS LIKE', '${current.apparentTemperature.round()}°', Icons.thermostat),
      ('HUMIDITY', '${current.humidity}%', Icons.water_drop_outlined),
      ('WIND', '${current.windSpeed.round()} km/h', Icons.air),
      ('PRECIPITATION', '${current.precipitation} mm', Icons.umbrella_outlined),
    ];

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
            for (final item in details)
              _WeatherCard(
                title: item.$1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(item.$3, color: _textMuted, size: 20),
                    const Spacer(),
                    Text(
                      item.$2,
                      style: const TextStyle(
                        color: _textPrimary,
                        fontSize: 21,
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
