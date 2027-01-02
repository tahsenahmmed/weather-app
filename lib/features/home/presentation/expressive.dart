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
    chipTheme: ChipThemeData(
      backgroundColor: tones.surfaceContainerHigh,
      selectedColor: tones.secondaryContainer,
      disabledColor: tones.surfaceContainerLow,
      checkmarkColor: tones.onSecondaryContainer,
      side: BorderSide(color: tones.outlineVariant.withValues(alpha: 0.55)),
      shape: rounded(16),
      labelStyle: base.textTheme.labelLarge?.copyWith(
        color: tones.onSurfaceVariant,
      ),
      secondaryLabelStyle: base.textTheme.labelLarge?.copyWith(
        color: tones.onSecondaryContainer,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tones.surfaceContainerHigh,
      surfaceTintColor: tones.primary.withValues(alpha: 0.04),
      elevation: 2,
      shape: rounded(28),
      titleTextStyle: base.textTheme.headlineSmall?.copyWith(
        color: tones.onSurface,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(
        color: tones.onSurfaceVariant,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: tones.surfaceContainerHigh,
      surfaceTintColor: tones.primary.withValues(alpha: 0.04),
      elevation: 3,
      shape: rounded(20),
      textStyle: base.textTheme.bodyLarge?.copyWith(color: tones.onSurface),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: tones.primary,
      inactiveTrackColor: tones.surfaceContainerHighest,
      thumbColor: tones.primary,
      overlayColor: tones.primary.withValues(alpha: 0.12),
      trackHeight: 4,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? tones.onPrimary
              : tones.onSurfaceVariant),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? tones.primary
              : tones.surfaceContainerHighest),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? tones.primary
              : tones.outlineVariant),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: rounded(6),
      fillColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? tones.primary
              : Colors.transparent),
      checkColor: WidgetStatePropertyAll(tones.onPrimary),
      side: BorderSide(color: tones.outline, width: 1.5),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? tones.primary
              : tones.onSurfaceVariant),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: tones.primaryContainer,
      foregroundColor: tones.onPrimaryContainer,
      elevation: 2,
      focusElevation: 3,
      hoverElevation: 3,
      highlightElevation: 1,
      shape: rounded(20),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: tones.inverseSurface,
        borderRadius: rounded(10).borderRadius,
      ),
      textStyle: base.textTheme.bodySmall?.copyWith(
        color: tones.onInverseSurface,
      ),
      waitDuration: const Duration(milliseconds: 450),
    ),
    listTileTheme: ListTileThemeData(
      shape: rounded(20),
      iconColor: tones.onSurfaceVariant,
      textColor: tones.onSurface,
      selectedColor: tones.onSecondaryContainer,
      selectedTileColor: tones.secondaryContainer,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18),
      minVerticalPadding: 10,
    ),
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
