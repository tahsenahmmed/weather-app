import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A lightweight Material-style indeterminate loading indicator.
///
/// The animated wave is painted directly (no blurred layers or image assets),
/// keeping the loading treatment inexpensive on lower-end devices.
class SquigglyLoadingIndicator extends StatefulWidget {
  const SquigglyLoadingIndicator({
    super.key,
    this.width = 72,
    this.height = 28,
    this.strokeWidth = 3,
    this.color,
    this.semanticsLabel = 'Loading',
  });

  final double width;
  final double height;
  final double strokeWidth;
  final Color? color;
  final String semanticsLabel;

  @override
  State<SquigglyLoadingIndicator> createState() =>
      _SquigglyLoadingIndicatorState();
}

class _SquigglyLoadingIndicatorState extends State<SquigglyLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      label: widget.semanticsLabel,
      liveRegion: true,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _SquigglyLoadingPainter(
              animation: _controller,
              color: color,
              strokeWidth: widget.strokeWidth,
            ),
          ),
        ),
      ),
    );
  }
}

class _SquigglyLoadingPainter extends CustomPainter {
  _SquigglyLoadingPainter({
    required this.animation,
    required this.color,
    required this.strokeWidth,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final centerY = size.height / 2;
    final amplitude = math.min(
      size.height * 0.22,
      math.max(2.0, size.height * 0.20),
    ).toDouble();
    final cycles = size.width < 36 ? 1.35 : 2.35;
    final phase = animation.value * math.pi * 2;
    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final wavePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final track = Path()
      ..moveTo(strokeWidth / 2, centerY)
      ..lineTo(size.width - strokeWidth / 2, centerY);
    canvas.drawPath(track, trackPaint);

    final wave = Path();
    const segments = 56;
    for (var i = 0; i <= segments; i++) {
      final progress = i / segments;
      final x = strokeWidth / 2 +
          progress * (size.width - strokeWidth);
      final envelope = math.pow(math.sin(math.pi * progress), 0.55).toDouble();
      final y = centerY +
          math.sin(progress * cycles * math.pi * 2 - phase) *
              amplitude *
              envelope;
      if (i == 0) {
        wave.moveTo(x, y);
      } else {
        wave.lineTo(x, y);
      }
    }
    canvas.drawPath(wave, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _SquigglyLoadingPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
