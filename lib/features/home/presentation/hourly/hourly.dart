part of '../home_screen.dart';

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
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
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
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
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
              fontSize: 11,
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
          builder: (tapContext) => Material(
          color: Colors.transparent,
          child: _ForecastTapFeedback(
            borderRadius: BorderRadius.circular(15),
            onTap: () => _showForecastPopup(
              tapContext,
              _HourlyDetailsSheet(item: item, label: label),
              heroTag: 'forecast-hour-${item.time.millisecondsSinceEpoch}',
            ),
            child: Hero(
              tag: 'forecast-hour-${item.time.millisecondsSinceEpoch}',
              createRectTween: (begin, end) => MaterialRectArcTween(
                begin: begin,
                end: end,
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
                    fontSize: 11,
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
                    fontWeight: FontWeight.w400,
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
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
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
      ..color = color.withValues(alpha: 0.0)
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
                        style: TextStyle(fontFamily: 'Manrope',
                          color: colors.onSurface,
                          fontSize: 54,
                          height: 1,
                          fontWeight: FontWeight.w400,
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
                      style: TextStyle(fontFamily: 'Manrope',
                        color: colors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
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
