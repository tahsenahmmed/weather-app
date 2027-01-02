import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../weather/application/weather_providers.dart';
import '../../weather/data/weather_models.dart';

/// Relative informational estimate. Missing inputs are excluded and the
/// remaining factors are reweighted, never silently treated as zero.
class OutdoorComfortEstimate {
  const OutdoorComfortEstimate(this.score, this.availableFactors);
  final double score;
  final int availableFactors;

  static OutdoorComfortEstimate? fromHour(HourForecast hour) {
    const weights = <String, double>{
      'apparent_temperature': 35,
      'precipitation_probability': 35,
      'uv_index': 20,
      'wind_speed_10m': 10,
    };
    var total = 0.0;
    var weightTotal = 0.0;
    var available = 0;
    for (final entry in weights.entries) {
      final raw = hour.values[entry.key];
      if (raw == null || !raw.isFinite) continue;
      final component = switch (entry.key) {
        'apparent_temperature' =>
          100 - ((raw - 22).abs() * 5).clamp(0.0, 100.0),
        'precipitation_probability' => 100 - raw.clamp(0.0, 100.0),
        'uv_index' => 100 - ((raw - 2).clamp(0.0, 10.0) * 10),
        'wind_speed_10m' =>
          100 - ((raw - 15).clamp(0.0, 35.0) * (100 / 35)),
        _ => 0.0,
      };
      total += component * entry.value;
      weightTotal += entry.value;
      available++;
    }
    if (available < 2 || weightTotal == 0) return null;
    return OutdoorComfortEstimate(
      (total / weightTotal).clamp(0.0, 100.0),
      available,
    );
  }
}

class OutdoorWindowCard extends StatelessWidget {
  const OutdoorWindowCard({super.key, required this.hours});
  final List<HourForecast> hours;

  @override
  Widget build(BuildContext context) {
    final next = hours.take(24).toList();
    final estimates = next.map(OutdoorComfortEstimate.fromHour).toList();
    if (next.isEmpty || estimates.every((item) => item == null)) {
      return const SizedBox.shrink();
    }
    int? best;
    for (var i = 0; i < next.length; i++) {
      final hour = next[i].time.hour;
      if (hour < 6 || hour > 21 || estimates[i] == null) continue;
      if (best == null || estimates[i]!.score > estimates[best]!.score) {
        best = i;
      }
    }
    final colors = Theme.of(context).colorScheme;
    final estimate = best == null ? null : estimates[best]!;
    final heading = estimate == null
        ? 'Not enough data for a daytime estimate'
        : estimate.score < 40
            ? 'No particularly comfortable hour ahead'
            : 'Best around ' + DateFormat('h a').format(next[best].time);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(eyebrow: 'PLAN YOUR DAY', title: 'Best time outside'),
        const SizedBox(height: 8),
        Text(heading, style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: colors.onSurface, fontWeight: FontWeight.w500, letterSpacing: -0.5)),
        const SizedBox(height: 3),
        Text(
          estimate == null
              ? 'More hourly weather details are needed.'
              : estimate.score.round().toString() + ' / 100 estimated comfort',
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
        ),
        const SizedBox(height: 16),
        Semantics(
          label: heading + '. Estimated comfort over the next ' + next.length.toString() + ' hours.',
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 850),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => SizedBox(
              height: 62,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < estimates.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: estimates[i] == null
                                ? 0.08
                                : (0.12 + 0.88 * estimates[i]!.score / 100) * progress,
                            widthFactor: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: estimates[i] == null
                                    ? colors.outlineVariant
                                    : Color.lerp(colors.tertiary, colors.primary,
                                        estimates[i]!.score / 100)!.withValues(
                                          alpha: i == best ? 1 : 0.55),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(DateFormat('ha').format(next.first.time),
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10)),
            Text('NEXT 24 HOURS', style: TextStyle(
                color: colors.onSurfaceVariant, fontSize: 9, letterSpacing: 1)),
            Text(DateFormat('ha').format(next.last.time),
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10)),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Informational estimate using feels-like temperature, rain, UV and wind; not a health or safety index.',
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10, height: 1.4),
        ),
      ],
    );
  }
}

class ConditionsGrid extends StatelessWidget {
  const ConditionsGrid({super.key, required this.current});
  final CurrentWeather current;

  @override
  Widget build(BuildContext context) {
    final v = current.values;
    final humidity = v['relative_humidity_2m'];
    final uv = v['uv_index'];
    final wind = v['wind_speed_10m'];
    final direction = v['wind_direction_10m'];
    final pressure = v['pressure_msl'];
    final visibility = v['visibility'];
    final dew = v['dew_point_2m'];
    const compass = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final tiles = <Widget>[
      _ConditionGauge('Humidity', humidity == null ? '—' : humidity.round().toString() + '%',
          humidity == null ? null : humidity / 100, Icons.water_drop_outlined),
      _ConditionGauge('UV index', uv == null ? '—' : uv.toStringAsFixed(1),
          uv == null ? null : uv / 11, Icons.wb_sunny_outlined),
      _ConditionGauge(
          direction == null ? 'Wind' : 'Wind · ' + compass[((direction.round() + 22) ~/ 45) % 8],
          wind == null ? '—' : formatWindSpeed(context, wind),
          wind == null ? null : wind / 60, Icons.air_rounded,
          direction: direction),
      _ConditionGauge('Pressure', pressure == null ? '—' : formatPressure(context, pressure),
          pressure == null ? null : (pressure - 970) / 80, Icons.speed_rounded),
      _ConditionGauge('Visibility', visibility == null ? '—' : formatVisibility(context, visibility),
          visibility == null ? null : visibility / 20000, Icons.visibility_outlined),
      _ConditionGauge('Dew point', dew == null ? '—' : formatTemperature(context, dew),
          dew == null ? null : (dew + 10) / 40, Icons.thermostat_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(eyebrow: 'THE DETAILS', title: 'Atmospheric conditions'),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, constraints) {
          final columns = constraints.maxWidth >= 620 ? 3 : 2;
          final gap = 14.0;
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: 18,
            children: [for (final tile in tiles) SizedBox(width: width, child: tile)],
          );
        }),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.eyebrow, required this.title});
  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow, style: TextStyle(color: colors.primary, fontSize: 9,
            letterSpacing: 1.3, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(title, style: TextStyle(color: colors.onSurface, fontSize: 20,
            letterSpacing: -0.5, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _ConditionGauge extends StatelessWidget {
  const _ConditionGauge(this.label, this.value, this.fraction, this.icon, {this.direction});
  final String label;
  final String value;
  final double? fraction;
  final IconData icon;
  final double? direction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Row(
      children: [
        SizedBox.square(
          dimension: 43,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: fraction?.clamp(0.0, 1.0) ?? 0),
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 720),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => CustomPaint(
              painter: _GaugePainter(progress, colors.primary,
                  colors.onSurface.withValues(alpha: 0.09)),
              child: Center(
                child: direction == null
                    ? Icon(icon, size: 17, color: colors.primary)
                    : Transform.rotate(
                        angle: (direction! + 180) * math.pi / 180,
                        child: Icon(Icons.navigation_rounded, size: 17, color: colors.primary)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.onSurface, fontSize: 15,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()])),
              const SizedBox(height: 2),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10)),
            ],
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter(this.progress, this.color, this.track);
  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final arc = (Offset.zero & size).deflate(4);
    final base = Paint()..style = PaintingStyle.stroke..strokeWidth = 3
      ..strokeCap = StrokeCap.round..color = track;
    final value = Paint()..style = PaintingStyle.stroke..strokeWidth = 3
      ..strokeCap = StrokeCap.round..color = color;
    canvas.drawArc(arc, -math.pi / 2, math.pi * 2, false, base);
    canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * progress, false, value);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
