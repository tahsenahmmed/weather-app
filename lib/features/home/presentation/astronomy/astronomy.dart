part of '../home_screen.dart';

class _DayNightCycleCard extends StatefulWidget {
  const _DayNightCycleCard({required this.current, required this.day});

  final CurrentWeather current;
  final DayForecast? day;

  @override
  State<_DayNightCycleCard> createState() => _DayNightCycleCardState();
}

class _DayNightCycleCardState extends State<_DayNightCycleCard> {
  late final PageController _pageController;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final time = widget.current.time;
    final referenceNewMoon = DateTime.utc(2000, 1, 6, 18, 14);
    const synodicMonthDays = 29.530588853;
    final age = ((time.toUtc().difference(referenceNewMoon).inMilliseconds /
                    Duration.millisecondsPerDay) %
                synodicMonthDays +
            synodicMonthDays) %
        synodicMonthDays;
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
    final sunrise = widget.day?.sunrise == null ? null : DateTime.tryParse(widget.day!.sunrise!);
    final sunset = widget.day?.sunset == null ? null : DateTime.tryParse(widget.day!.sunset!);
    final valid = sunrise != null && sunset != null && sunset.isAfter(sunrise);
    final progress = valid
        ? (time.difference(sunrise).inSeconds / sunset.difference(sunrise).inSeconds)
            .clamp(0.0, 1.0).toDouble()
        : 0.5;
    final uv = widget.current.values['uv_index'];
    final uvLabel = uv == null
        ? 'Unavailable'
        : uv < 3
            ? 'Low'
            : uv < 6
                ? 'Moderate'
                : uv < 8
                    ? 'High'
                    : uv < 11
                        ? 'Very high'
                        : 'Extreme';

    return _WeatherCard(
      enablePopup: false,
      title: _page == 1 ? 'MOON PHASE' : 'SUN POSITION',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            // Reserve enough vertical room for the sun arc and its labels;
            // the old 116px viewport clipped the marker near the top/bottom.
            height: 140,
            child: PageView(
              controller: _pageController,
          physics: const PageScrollPhysics(),
          onPageChanged: (page) {
            if (page != _page) AppHaptics.selection();
            setState(() => _page = page);
          },
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 96,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SunArcPainter(
                      progress: progress,
                      trackColor: colors.outlineVariant.withValues(alpha: 0.72),
                      sunColor: const Color(0xFFCBA062),
                      glowColor: const Color(0xFFCBA062).withValues(alpha: 0.12),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(sunrise == null ? 'Sunrise —' : DateFormat('h:mm a').format(sunrise),
                        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(uv?.toStringAsFixed(1) ?? '—',
                            style: TextStyle(color: colors.onSurface, fontSize: 13, fontWeight: FontWeight.w400),
                        ),
                        Text('UV $uvLabel',
                            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                    Text(sunset == null ? 'Sunset —' : DateFormat('h:mm a').format(sunset),
                        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 82,
                  height: 82,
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
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                         phase,
                         style: TextStyle(color: colors.onSurface, fontSize: 17, fontWeight: FontWeight.w400),
                       ),
                      const SizedBox(height: 5),
                      Text('${(illumination * 100).round()}% illuminated',
                          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                       ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left_rounded, color: colors.onSurfaceVariant, size: 22),
              ],
            ),
          ],
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var page = 0; page < 2; page++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      AppHaptics.selection();
                      _pageController.animateToPage(
                      page,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: _page == page ? 14 : 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _page == page
                            ? colors.primary
                            : colors.onSurfaceVariant.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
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
    // Keep the complete sun marker (including its halo and rays) inside the
    // painter bounds. The previous control point placed the arc apex above
    // the canvas, so the sun was clipped around midday.
    final left = Offset(22, size.height - 24);
    final right = Offset(size.width - 22, size.height - 24);
    final control = Offset(size.width / 2, -10);
    final path = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(control.dx, control.dy, right.dx, right.dy);
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, trackPaint);
    final t = progress.clamp(0.0, 1.0);
    final traveled = Path();
    // Sample the same quadratic curve so the elapsed arc stays perfectly
    // aligned with the sun marker instead of approximating it with a line.
    for (var i = 0; i <= 48; i++) {
      final p = i / 48 * t;
      final x = math.pow(1 - p, 2) * left.dx +
          2 * (1 - p) * p * control.dx + math.pow(p, 2) * right.dx;
      final y = math.pow(1 - p, 2) * left.dy +
          2 * (1 - p) * p * control.dy + math.pow(p, 2) * right.dy;
      if (i == 0) {
        traveled.moveTo(x.toDouble(), y.toDouble());
      } else {
        traveled.lineTo(x.toDouble(), y.toDouble());
      }
    }
    canvas.drawPath(
      traveled,
      Paint()
        ..color = sunColor.withValues(alpha: 0.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final x = math.pow(1 - t, 2) * left.dx +
        2 * (1 - t) * t * control.dx + math.pow(t, 2) * right.dx;
    final y = math.pow(1 - t, 2) * left.dy +
        2 * (1 - t) * t * control.dy + math.pow(t, 2) * right.dy;
    final center = Offset(x.toDouble(), y.toDouble());
    // Soft halo, crisp corona, and eight short rays give the sun a
    // consistent silhouette at every point along the arc.
    canvas.drawCircle(center, 19, Paint()..color = glowColor);
    canvas.drawCircle(
      center,
      12,
      Paint()
        ..color = sunColor.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final rayPaint = Paint()
      ..color = sunColor.withValues(alpha: 0.88)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final inner = Offset(
        center.dx + math.cos(angle) * 10,
        center.dy + math.sin(angle) * 10,
      );
      final outer = Offset(
        center.dx + math.cos(angle) * 13,
        center.dy + math.sin(angle) * 13,
      );
      canvas.drawLine(inner, outer, rayPaint);
    }
    canvas.drawCircle(center, 7.5, Paint()..color = sunColor);
    canvas.drawCircle(
      Offset(center.dx - 2.2, center.dy - 2.2),
      2,
      Paint()..color = Colors.white.withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant _SunArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.sunColor != sunColor ||
      oldDelegate.glowColor != glowColor;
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
    final disc = Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(
      center,
      radius + 5,
      Paint()
        ..color = lightColor.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    // A dark lunar disc underneath the illuminated portion keeps the phase
    // readable against both light and dark weather-card surfaces.
    canvas.drawPath(disc, Paint()..color = shadowColor);
    if (illumination > 0.005) {
      canvas.save();
      if (!waxing) {
        // Mirror the drawing so the left side is lit.
        canvas.translate(center.dx * 2, 0);
        canvas.scale(-1, 1);
      }
      final circle = Rect.fromCircle(center: center, radius: radius);
      final terminator = Rect.fromCenter(
        center: center,
        width: math.max(0.01, 2 * radius * (1 - 2 * illumination).abs()),
        height: 2 * radius,
      );
      final lit = Path()
        ..arcTo(circle, -math.pi / 2, math.pi, false)
        ..arcTo(
          terminator,
          math.pi / 2,
          illumination < 0.5 ? -math.pi : math.pi,
          false,
        )
        ..close();
      canvas.drawPath(lit, Paint()..color = lightColor);
      canvas.restore();
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = lightColor.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15,
    );
  }

  @override
  bool shouldRepaint(covariant _MoonPhasePainter oldDelegate) =>
      oldDelegate.illumination != illumination ||
      oldDelegate.waxing != waxing ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.lightColor != lightColor;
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
        Icon(icon, color: Theme.of(context).colorScheme.tertiary, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11),
              ),
              Text(DateFormat('h:mm a').format(time), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
