import 'dart:async';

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
    navigationBarTheme: NavigationBarThemeData(
      height: 76,
      backgroundColor: tones.surfaceContainerLow.withValues(alpha: 0.94),
      elevation: 0,
      indicatorColor: tones.secondaryContainer,
      indicatorShape: rounded(18),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return base.textTheme.labelMedium?.copyWith(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          letterSpacing: selected ? 0 : 0.1,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: selected ? 25 : 23,
          color: selected ? tones.onSecondaryContainer : tones.onSurfaceVariant,
        );
      }),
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
  Widget build(BuildContext context) => Listener(
        onPointerDown: (event) {
          if (MediaQuery.of(context).disableAnimations) return;
          _start = event.position;
          _timer?.cancel();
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
          scale: _pressed ? 0.975 : 1,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      );
}
