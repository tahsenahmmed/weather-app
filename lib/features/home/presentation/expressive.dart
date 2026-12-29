import 'dart:async';

import 'package:flutter/physics.dart';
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

  final tones = base.colorScheme;
  return base.copyWith(
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        selectedBackgroundColor: tones.primaryContainer,
        selectedForegroundColor: tones.onPrimaryContainer,
      ),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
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
  Timer? _timer;
  Offset? _start;
  bool _pressed = false;

  void _release() {
    _timer?.cancel();
    _timer = null;
    _start = null;
    if (_pressed && mounted) setState(() => _pressed = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Listener(
      onPointerDown: (event) {
        _start = event.position;
        _timer?.cancel();
        if (reduceMotion) return;
        _timer = Timer(const Duration(milliseconds: 110), () {
          if (mounted && _start != null) {
            setState(() => _pressed = true);
          }
        });
      },
      onPointerMove: (event) {
        final start = _start;
        if (start != null && (event.position - start).distance > 8) {
          _release();
        }
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? 0.975 : 1,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
