import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../weather/data/weather_models.dart';

/// Next 24 hours of US AQI as colour-coded bars.
class AqiTrend extends StatelessWidget {
  const AqiTrend({super.key, required this.airQuality});

  final AirQuality airQuality;

  static Color _color(double value) {
    if (value <= 50) return const Color(0xFF5B9A78);
    if (value <= 100) return const Color(0xFFC2A659);
    if (value <= 150) return const Color(0xFFC4854F);
    if (value <= 200) return const Color(0xFFBA625E);
    if (value <= 300) return const Color(0xFF85709E);
    return const Color(0xFF7A625A);
  }

  @override
  Widget build(BuildContext context) {
    final from = airQuality.time.subtract(const Duration(hours: 1));
    final hours = airQuality.hourly
        .where((h) => h.time.isAfter(from) && h.values['us_aqi'] != null)
        .take(24)
        .toList();
    if (hours.length < 2) return const SizedBox.shrink();

    final values = [for (final h in hours) h.values['us_aqi']!];
    final peak = values.reduce((a, b) => a > b ? a : b);
    final peakTime = hours[values.indexOf(peak)].time;
    final scale = peak < 100 ? 100.0 : peak;
    final muted = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: 11,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Text(
          'Next ${hours.length} hours · peak ${peak.round()} at '
          '${DateFormat('h a').format(peakTime)}',
          style: muted,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: MediaQuery.of(context).disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (context, grow, _) => Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final value in values)
                  Expanded(
                    child: Container(
                      height: (4 + 40 * value / scale) * grow,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: _color(value),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
