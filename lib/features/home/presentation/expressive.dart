import 'package:material_ui/material_ui.dart';

import '../../weather/data/weather_models.dart';

ThemeData applyExpressive(ThemeData base) {
  final tones = base.colorScheme;
  const m3e = StyleVariant.material3Expressive;
  RoundedRectangleBorder rounded(double radius) => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      );

  return base.copyWith(
    typography: Typography.material2025(platform: base.platform),
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: tones.onSurface.withValues(alpha: 0.055),
    hoverColor: Colors.transparent,
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        backgroundColor: tones.surfaceContainerLow,
        foregroundColor: tones.onSurfaceVariant,
        selectedBackgroundColor: tones.primaryContainer,
        selectedForegroundColor: tones.onPrimaryContainer,
        side: BorderSide(color: tones.outlineVariant.withValues(alpha: 0.55)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    listTileTheme: ListTileThemeData(shape: rounded(20)),
    menuTheme: MenuThemeData(
      style: MenuStyle(shape: WidgetStatePropertyAll(rounded(24))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: rounded(20),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: base.iconButtonTheme.style,
      variant: m3e,
    ),
    filledButtonTheme: const FilledButtonThemeData(variant: m3e),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style,
      variant: m3e,
    ),
    textButtonTheme: TextButtonThemeData(
      style: base.textButtonTheme.style,
      variant: m3e,
    ),
  );
}

/// Index zero is the current hour; stale hourly entries are omitted.
List<HourForecast> upcomingHours(List<HourForecast> all, DateTime now) {
  final from = now.subtract(const Duration(hours: 1));
  return all.where((hour) => hour.time.isAfter(from)).toList();
}

class ExpressivePressable extends StatefulWidget {
  const ExpressivePressable({super.key, required this.child});
  final Widget child;

  @override
  State<ExpressivePressable> createState() => _ExpressivePressableState();
}

class _ExpressivePressableState extends State<ExpressivePressable> {
  Offset? _start;
  bool _pressed = false;

  void _release() {
    _start = null;
    if (_pressed && mounted) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Listener(
      onPointerDown: (event) {
        if (reduceMotion) return;
        _start = event.position;
        setState(() => _pressed = true);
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
        duration: reduceMotion
            ? Duration.zero
            : Duration(milliseconds: _pressed ? 105 : 220),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
