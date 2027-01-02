part of '../home_screen.dart';

class _WeatherPalette {
  const _WeatherPalette({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.deep,
    required this.glow,
  });

  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color deep;
  final Color glow;
}

_WeatherPalette _baseWeatherPalette(int code, bool isDay) {
  // A single quiet accent adapts to the sky; the rest of the UI stays neutral.
  final Color accent;
  if (code == 0 || code == 1) {
    accent = isDay ? const Color(0xFFB08342) : const Color(0xFF7A7FA8);
  } else if (code >= 95) {
    accent = const Color(0xFF777099);
  } else if (code >= 51) {
    accent = const Color(0xFF527A9E);
  } else {
    accent = const Color(0xFF64808C);
  }
  return _WeatherPalette(
    primary: accent,
    secondary: accent,
    tertiary: accent,
    deep: Color.lerp(accent, Colors.black, 0.35)!,
    glow: Color.lerp(accent, Colors.white, 0.35)!,
  );
}

_WeatherPalette _weatherPalette(int code, bool isDay, {bool dark = false}) {
  final base = _baseWeatherPalette(code, isDay);
  if (!dark) return base;
  return _WeatherPalette(
    primary: base.glow,
    secondary: base.glow,
    tertiary: base.glow,
    deep: base.deep,
    glow: base.glow,
  );
}

ThemeData _weatherReactiveTheme(
  ThemeData base,
  CurrentWeather? current, {
  int? weatherCode,
  bool isDay = true,
}) {
  if (current == null && weatherCode == null) return base;
  final dark = base.brightness == Brightness.dark;
  final palette = _weatherPalette(
    current?.weatherCode ?? weatherCode!,
    current?.isDay ?? isDay,
    dark: dark,
  );
  const lightBackground = Color(0xFFF5F6F7);
  const darkBackground = Color(0xFF101214);
  final background = dark ? darkBackground : lightBackground;
  final card = dark ? const Color(0xFF191C1F) : Colors.white;
  final soft = dark ? const Color(0xFF212529) : const Color(0xFFEEF0F2);
  final ink = dark ? const Color(0xFFECEEF0) : const Color(0xFF191C1F);
  final muted = dark ? const Color(0xFF9AA0A6) : const Color(0xFF686E75);
  final line = dark ? const Color(0xFF2B3035) : const Color(0xFFE3E6E9);
  final accent = dark ? palette.primary : palette.deep;
  final onAccent = dark ? background : Colors.white;
  final scheme = base.colorScheme.copyWith(
    primary: accent,
    onPrimary: onAccent,
    primaryContainer: card,
    onPrimaryContainer: ink,
    secondary: accent,
    onSecondary: onAccent,
    secondaryContainer: soft,
    onSecondaryContainer: ink,
    tertiary: accent,
    onTertiary: onAccent,
    tertiaryContainer: card,
    onTertiaryContainer: ink,
    surface: background,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerLowest: card,
    surfaceContainerLow: soft,
    surfaceContainer: card,
    surfaceContainerHigh: card,
    surfaceContainerHighest: soft,
    outlineVariant: line,
  );
  return base.copyWith(
    colorScheme: scheme,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    scaffoldBackgroundColor: background,
    iconButtonTheme: IconButtonThemeData(
      variant: StyleVariant.material3Expressive,
      style: IconButton.styleFrom(foregroundColor: ink),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
  );
}
