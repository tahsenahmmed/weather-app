import 'dart:ui' as ui;

import '../../../core/feedback/app_haptics.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../weather/data/weather_models.dart';
import '../../weather/application/weather_providers.dart';
import 'ios_expand.dart';

/// Pill at the bottom of the home page. The details page grows out of it.
class DetailsButton extends StatelessWidget {
  const DetailsButton({
    super.key,
    required this.current,
    required this.nextHour,
    required this.day,
    required this.formatTemp,
  });

  final CurrentWeather current;
  final HourForecast? nextHour;
  final DayForecast? day;
  final String Function(double) formatTemp;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExpandSource(
      radius: 26,
      child: Builder(
        builder: (inner) => ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Material(
              color: colors.surface.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark ? 0.34 : 0.42,
              ),
              shape: StadiumBorder(
                side: BorderSide(color: colors.onSurface.withValues(alpha: 0.12)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  AppHaptics.selection();
                  _open(inner);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('All details', style: TextStyle(color: colors.onSurface, fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 18, color: colors.onSurface),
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

  void _open(BuildContext context) {
    final base = Theme.of(context);
    // The new route sits outside the weather theme, so carry it across.
    final theme = base;
    context.findAncestorStateOfType<ExpandSourceState>()?.open(
          Theme(
            data: theme,
            child: _DetailsPage(
              current: current,
              nextHour: nextHour,
              day: day,
              formatTemp: formatTemp,
            ),
          ),
        );
  }
}

class _DetailsPage extends StatefulWidget {
  const _DetailsPage({
    required this.current,
    required this.nextHour,
    required this.day,
    required this.formatTemp,
  });

  final CurrentWeather current;
  final HourForecast? nextHour;
  final DayForecast? day;
  final String Function(double) formatTemp;

  @override
  State<_DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends State<_DetailsPage> {
  bool _closing = false;

  void _close() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final current = widget.current;

    double? read(String key) => current.values[key]?.toDouble();
    String? temp(double? v) => v == null ? null : widget.formatTemp(v);
    String? unit(double? v, String suffix, [int digits = 0]) =>
        v == null ? null : '${v.toStringAsFixed(digits)}$suffix';
    String? clock(String? raw) {
      final time = raw == null ? null : DateTime.tryParse(raw);
      return time == null ? null : DateFormat('h:mm a').format(time);
    }

    String? compass(double? degrees) {
      if (degrees == null) return null;
      const points = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
      return '${points[((degrees % 360) / 45).round() % 8]} · ${degrees.round()}°';
    }

    final visibility = read('visibility');
    final gusts = read('wind_gusts_10m');
    final pressure = read('pressure_msl');

    final sections = <(String, List<(IconData, String, String?)>)>[
      ('Temperature', [
        (Icons.thermostat_rounded, 'Now', temp(current.temperature.toDouble())),
        (Icons.accessibility_new_rounded, 'Feels like', temp(current.apparentTemperature.toDouble())),
        (Icons.water_drop_outlined, 'Dew point', temp(read('dew_point_2m'))),
      ]),
      ('Wind', [
        (Icons.air_rounded, 'Speed', formatWindSpeed(context, current.windSpeed)),
        (Icons.wind_power_rounded, 'Gusts', gusts == null ? null : formatWindSpeed(context, gusts)),
        (Icons.explore_outlined, 'From', compass(read('wind_direction_10m'))),
      ]),
      ('Rain and moisture', [
        (Icons.water_outlined, 'Humidity', '${current.humidity}%'),
        (Icons.umbrella_outlined, 'Rain chance, next hour',
            widget.nextHour == null ? null : '${widget.nextHour!.precipitationProbability}%'),
        (Icons.grain_rounded, 'Precipitation', formatPrecipitation(context, current.precipitation)),
      ]),
      ('Sky and air', [
        (Icons.speed_rounded, 'Pressure', pressure == null ? null : formatPressure(context, pressure)),
        (Icons.cloud_outlined, 'Cloud cover', unit(read('cloud_cover'), '%')),
        (Icons.visibility_outlined, 'Visibility',
            visibility == null ? null : formatVisibility(context, visibility)),
        (Icons.wb_sunny_outlined, 'UV index', unit(read('uv_index'), '', 1)),
        (Icons.wb_twilight_rounded, 'Sunrise', clock(widget.day?.sunrise)),
        (Icons.nights_stay_outlined, 'Sunset', clock(widget.day?.sunset)),
      ]),
    ];

    return Material(
      color: colors.surface,
      child: SafeArea(
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            if (n.dragDetails != null && n.metrics.pixels < -80) {
              AppHaptics.lightImpact();
              _close();
            }
            return false;
          },
          child: ListView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Weather details',
                        style: TextStyle(color: colors.onSurface, fontSize: 26, letterSpacing: -0.6)),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _close,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              for (final section in sections) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                  child: Text(section.$1,
                      style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13)),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10, tileMode: TileMode.clamp),
                    child: Material(
                  color: colors.surface.withValues(alpha: 0.78),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.32),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Column(
                      children: [
                        for (final row in section.$2)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            child: Row(
                              children: [
                                Icon(row.$1, size: 19, color: colors.primary),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(row.$2,
                                      style: TextStyle(color: colors.onSurfaceVariant, fontSize: 14)),
                                ),
                                Text(row.$3 ?? '—',
                                    style: TextStyle(color: colors.onSurface, fontSize: 16)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
