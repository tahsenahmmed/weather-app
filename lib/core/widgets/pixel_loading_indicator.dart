import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Compact pixel-art loading ring. Uses a small number of square marks and
/// repaints only while visible, avoiding composited rotation/blur effects.
class PixelLoadingIndicator extends StatefulWidget {
  const PixelLoadingIndicator({
    super.key,
    this.size = 30,
    this.color,
    this.semanticsLabel = 'Loading',
    this.pixelSize = 3.6,
  });

  final double size;
  final Color? color;
  final String semanticsLabel;
  final double pixelSize;

  @override
  State<PixelLoadingIndicator> createState() => _PixelLoadingIndicatorState();
}

class _PixelLoadingIndicatorState extends State<PixelLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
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
      child: SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _PixelLoadingPainter(
              animation: _controller,
              color: color,
              pixelSize: widget.pixelSize,
            ),
          ),
        ),
      ),
    );
  }
}

class _PixelLoadingPainter extends CustomPainter {
  _PixelLoadingPainter({
    required this.animation,
    required this.color,
    required this.pixelSize,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;
  final double pixelSize;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.34;
    final phase = animation.value * 2 * math.pi;
    final paint = Paint()..color = color;
    const count = 12;
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * 2 * math.pi - math.pi / 2;
      final x = center.dx + math.cos(angle) * radius;
      final y = center.dy + math.sin(angle) * radius;
      final distance = ((i / count - animation.value + 1) % 1);
      final opacity = 0.22 + 0.78 * math.pow(1 - distance, 1.7).toDouble();
      paint.color = color.withValues(alpha: opacity);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x, y),
          width: pixelSize,
          height: pixelSize,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PixelLoadingPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.color != color ||
      oldDelegate.pixelSize != pixelSize;
}
