import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 Expressive spring motion for spatial transitions.
class SpringCurve extends Curve {
  const SpringCurve();

  static final SpringSimulation _simulation = SpringSimulation(
    SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: 380,
      ratio: 0.8,
    ),
    0,
    1,
    0,
  );

  @override
  double transformInternal(double t) => _simulation.x(t * 0.5);
}

/// Opts supported Material components into M3 Expressive while preserving
/// the weather-derived color scheme and the app's chosen typeface.
ThemeData applyExpressive(ThemeData base) {
  final typography = Typography.material2025(platform: base.platform);
  final expressiveTextTheme =
      (base.brightness == Brightness.dark ? typography.white : typography.black)
          .apply(
    bodyColor: base.colorScheme.onSurface,
    displayColor: base.colorScheme.onSurface,
    fontFamily: base.textTheme.bodyMedium?.fontFamily ?? 'Google Sans',
  );

  return base.copyWith(
    typography: typography,
    textTheme: expressiveTextTheme,
    iconButtonTheme: IconButtonThemeData(
      style: base.iconButtonTheme.style,
      variant: StyleVariant.material3Expressive,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style,
      variant: StyleVariant.material3Expressive,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style,
      variant: StyleVariant.material3Expressive,
    ),
  );
}

/// Adds a restrained spring press response without intercepting child gestures.
class ExpressivePressable extends StatefulWidget {
  const ExpressivePressable({super.key, required this.child});

  final Widget child;

  @override
  State<ExpressivePressable> createState() => _ExpressivePressableState();
}

class _ExpressivePressableState extends State<ExpressivePressable> {
  Offset? _down;

  void _release() {
    if (_down == null) return;
    setState(() => _down = null);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Listener(
      onPointerDown: (event) {
        if (_down == null) setState(() => _down = event.position);
      },
      onPointerMove: (event) {
        final start = _down;
        if (start != null && (event.position - start).distance > 12) {
          _release();
        }
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedScale(
        scale: _down != null && !reduceMotion ? 0.965 : 1,
        duration: const Duration(milliseconds: 380),
        curve: const SpringCurve(),
        child: widget.child,
      ),
    );
  }
}

/// Pull-to-refresh handoff: the shape morphs with the pull, then loops while
/// the existing Riverpod refresh future is active.
class ExpressiveRefresh extends StatelessWidget {
  const ExpressiveRefresh({super.key, required this.onRefresh});

  final Future<Object?> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    const triggerDistance = 110.0;
    return CupertinoSliverRefreshControl(
      refreshTriggerPullDistance: triggerDistance,
      refreshIndicatorExtent: 80,
      onRefresh: () async {
        HapticFeedback.mediumImpact();
        try {
          await onRefresh();
        } catch (_) {
          // The weather provider exposes the refresh failure in the UI.
        }
      },
      builder: (context, mode, pulledExtent, refreshTriggerPullDistance,
          refreshIndicatorExtent) {
        final refreshing = mode == RefreshIndicatorMode.armed ||
            mode == RefreshIndicatorMode.refresh;
        final progress = (pulledExtent / refreshTriggerPullDistance)
            .clamp(0.0, 1.0)
            .toDouble();
        return OverflowBox(
          alignment: Alignment.bottomCenter,
          minHeight: 56,
          maxHeight: 56,
          child: Center(
            child: Opacity(
              opacity: refreshing ? 1 : progress,
              child: LoadingIndicator.contained(
                value: refreshing ? null : progress,
                semanticsLabel: 'Refreshing weather',
              ),
            ),
          ),
        );
      },
    );
  }
}
