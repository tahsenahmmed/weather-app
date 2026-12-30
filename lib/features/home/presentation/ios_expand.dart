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

/// Wraps a tappable card. The opened page grows out of it and shrinks back.
class ExpandSource extends StatefulWidget {
  const ExpandSource({super.key, required this.child, this.radius = 24});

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
      // Let the tap state finish painting before the card is captured.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;

      final navigator = Navigator.of(context, rootNavigator: true);
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null || !boundary.attached) return;

      final navigatorObject = navigator.context.findRenderObject();
      if (navigatorObject == null) return;
      Rect measure() => MatrixUtils.transformRect(
            boundary.getTransformTo(navigatorObject),
            Offset.zero & boundary.size,
          );
      final begin = measure();

      try {
        snapshot = boundary.toImageSync(
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
        );
      } catch (_) {
        // The transition still works without the card image.
      }

      final route = _ExpandRoute(
        page: page,
        begin: begin,
        measure: () => mounted && boundary.attached ? measure() : begin,
        radius: widget.radius,
        snapshot: snapshot,
        still: MediaQuery.of(context).disableAnimations,
      );
      navigator.push<void>(route);
      void restoreSource(AnimationStatus status) {
        if (status == AnimationStatus.dismissed && mounted) {
          setState(() => _hidden = false);
        }
      }

      route.animation!.addStatusListener(restoreSource);
      if (mounted) setState(() => _hidden = true);
      try {
        // Wait until the closing transition has completely finished.
        await route.completed;
      } finally {
        route.animation?.removeStatusListener(restoreSource);
      }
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

const Duration _duration = Duration(milliseconds: 420);

class _ExpandRoute extends PageRouteBuilder<void> {
  _ExpandRoute({
    required Widget page,
    required Rect begin,
    required ValueGetter<Rect> measure,
    required double radius,
    required ui.Image? snapshot,
    required bool still,
  }) : super(
          settings: const RouteSettings(name: '/forecast-details'),
          opaque: true,
          allowSnapshotting: false,
          transitionDuration: still ? Duration.zero : _duration,
          reverseTransitionDuration: still ? Duration.zero : _duration,
          pageBuilder: (context, __, ___) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: RepaintBoundary(
              child: HeroMode(enabled: false, child: page),
            ),
          ),
          transitionsBuilder: (_, animation, __, child) => _ExpandTransition(
            animation: animation,
            begin: begin,
            measure: measure,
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
    required this.measure,
    required this.radius,
    required this.snapshot,
    required this.child,
  });

  final Animation<double> animation;
  final Rect begin;
  final ValueGetter<Rect> measure;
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

  bool _closing = false;
  late Rect _cardRect = widget.begin;

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
    _onStatus(widget.animation.status);
  }

  void _onStatus(AnimationStatus status) {
    // Also handles a close gesture that interrupts the opening animation.
    _closing = status == AnimationStatus.reverse;
    if (_closing) {
      // Re-measure after the source card's press-scale has settled.
      _cardRect = widget.measure();
    }
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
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
            final rect = Rect.lerp(_cardRect, Offset.zero & screen, t)!;
            final radius =
                ui.lerpDouble(widget.radius, 0, _span(t, 0.85, 1))!;
            // Measure fade progress from the active endpoint so both
            // directions retrace the same opacity curve.
            final travel = _closing ? 1 - t : t;
            final outgoing = 1 - _span(travel, 0.0, 0.35);
            final incoming = _span(travel, 0.10, 0.50);
            final pageOpacity = _closing ? outgoing : incoming;
            final cardOpacity = _closing ? incoming : outgoing;
            final scale = rect.width / screen.width;

            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.18 * t),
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
