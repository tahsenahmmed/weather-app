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
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        selectedBackgroundColor: tones.primaryContainer,
        selectedForegroundColor: tones.onPrimaryContainer,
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
        scale: _pressed && !reduceMotion ? 0.965 : 1,
        duration: reduceMotion
            ? Duration.zero
            : Duration(milliseconds: _pressed ? 100 : 280),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Seed colour for the current sky. Change these to restyle the whole app.
Color weatherSeed(int? code, bool isDay) {
  if (code == null) return const Color(0xFF3D6FE0);
  if (code >= 95) return const Color(0xFF7C4DFF); // storm: violet
  if (code >= 71 && code <= 77 || code == 85 || code == 86) {
    return const Color(0xFF4FA8C9); // snow: ice blue
  }
  if (code >= 51) return const Color(0xFF1565C0); // rain: deep blue
  if (code >= 45) return const Color(0xFF5F7D8C); // fog: slate
  if (!isDay) return const Color(0xFF5B5BD6); // night: indigo
  if (code <= 1) return const Color(0xFFF29900); // clear: amber
  return const Color(0xFF00897B); // cloudy: teal
}

ColorScheme weatherScheme(int? code, bool isDay, Brightness brightness) =>
    ColorScheme.fromSeed(
      seedColor: weatherSeed(code, isDay),
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
    );
