import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';

/// Critically damped spring: fast response, soft landing, no bounce.
class _SpringCurve extends Curve {
  const _SpringCurve();

  static const double _w = 9.5;

  double _raw(double t) => 1 - (1 + _w * t) * math.exp(-_w * t);

  @override
  double transformInternal(double t) => _raw(t) / _raw(1);
}

/// Captures a tappable source and expands the destination page from its bounds.
class ExpandSource extends StatefulWidget {
  const ExpandSource({super.key, required this.child, this.radius = 28});

  final Widget child;
  final double radius;

  @override
  State<ExpandSource> createState() => ExpandSourceState();
}

class ExpandSourceState extends State<ExpandSource> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _hidden = false;
  bool _busy = false;

  Future<void> open(Widget page) async {
    if (_busy || !mounted) return;
    _busy = true;
    ui.Image? snapshot;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;

      final navigator = Navigator.of(context, rootNavigator: true);
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null || !boundary.attached) return;

      final navigatorObject = navigator.context.findRenderObject();
      if (navigatorObject == null) return;
      final begin = MatrixUtils.transformRect(
        boundary.getTransformTo(navigatorObject),
        Offset.zero & boundary.size,
      );

      try {
        snapshot = boundary.toImageSync(
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
        );
      } catch (_) {
        // The geometric expansion remains usable without a captured card.
      }

      final route = _ExpandRoute(
        page: page,
        begin: begin,
        radius: widget.radius,
        snapshot: snapshot,
        still: MediaQuery.of(context).disableAnimations,
      );
      final completed = navigator.push<void>(route);
      if (mounted) setState(() => _hidden = true);
      await completed;
    } finally {
      snapshot?.dispose();
      _busy = false;
      if (mounted) setState(() => _hidden = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: _hidden ? 0 : 1,
      child: RepaintBoundary(
        key: _boundaryKey,
        child: HeroMode(enabled: false, child: widget.child),
      ),
    );
  }
}

class _ExpandRoute extends PageRouteBuilder<void> {
  _ExpandRoute({
    required Widget page,
    required Rect begin,
    required double radius,
    required ui.Image? snapshot,
    required bool still,
  }) : super(
          settings: const RouteSettings(name: '/forecast-details'),
          // Reveal the home screen behind the expanding source until the
          // destination surface itself fills the viewport.
          opaque: false,
          allowSnapshotting: false,
          transitionDuration:
              still ? Duration.zero : const Duration(milliseconds: 480),
          reverseTransitionDuration:
              still ? Duration.zero : const Duration(milliseconds: 400),
          pageBuilder: (_, __, ___) =>
              RepaintBoundary(child: HeroMode(enabled: false, child: page)),
          transitionsBuilder: (_, animation, __, child) => _ExpandTransition(
            animation: animation,
            begin: begin,
            radius: radius,
            snapshot: snapshot,
            child: child,
          ),
        );
}

class _ExpandTransition extends StatefulWidget {
  const _ExpandTransition({
    required this.animation,
    required this.begin,
    required this.radius,
    required this.snapshot,
    required this.child,
  });

  final Animation<double> animation;
  final Rect begin;
  final double radius;
  final ui.Image? snapshot;
  final Widget child;

  @override
  State<_ExpandTransition> createState() => _ExpandTransitionState();
}

class _ExpandTransitionState extends State<_ExpandTransition> {
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: widget.animation,
    curve: const _SpringCurve(),
    reverseCurve: const _SpringCurve().flipped,
  );

  @override
  void dispose() {
    _curved.dispose();
    super.dispose();
  }

  double _span(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0).toDouble();

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surfaceContainerHigh;
    return LayoutBuilder(
      builder: (context, constraints) {
        final screen = constraints.biggest;
        return AnimatedBuilder(
          animation: _curved,
          child: widget.child,
          builder: (context, page) {
            final t = _curved.value.clamp(0.0, 1.0).toDouble();
            final rect = Rect.lerp(widget.begin, Offset.zero & screen, t)!;
            final radius = t < 0.9
                ? ui.lerpDouble(widget.radius, 38, t / 0.9)!
                : ui.lerpDouble(38, 0, _span(t, 0.9, 1))!;
            final pageOpacity = _span(t, 0.06, 0.42);
            final cardOpacity = 1 - _span(t, 0.0, 0.30);
            final scale = rect.width / screen.width;

            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.30 * t),
                  ),
                ),
                Positioned.fromRect(
                  rect: rect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: ColoredBox(
                      color: surface.withValues(alpha: _span(t, 0, 0.15)),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Opacity(
                            opacity: pageOpacity,
                            child: OverflowBox(
                              alignment: Alignment.topCenter,
                              minWidth: screen.width,
                              maxWidth: screen.width,
                              minHeight: screen.height,
                              maxHeight: screen.height,
                              child: Transform.scale(
                                scale: scale,
                                alignment: Alignment.topCenter,
                                child: page,
                              ),
                            ),
                          ),
                          if (widget.snapshot != null && cardOpacity > 0)
                            IgnorePointer(
                              child: Opacity(
                                opacity: cardOpacity,
                                child: RawImage(
                                  image: widget.snapshot,
                                  fit: BoxFit.fitWidth,
                                  alignment: Alignment.topCenter,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
