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
  // Distinct, weather-led hues restore the atmosphere without tinting every card.
  late final Color primary;
  late final Color secondary;
  late final Color tertiary;
  if (code <= 1) {
    primary = isDay ? const Color(0xFFF2AD45) : const Color(0xFF91A9EE);
    secondary = isDay ? const Color(0xFF58A9E8) : const Color(0xFF6688C8);
    tertiary = isDay ? const Color(0xFFEF895D) : const Color(0xFFC1A2EF);
  } else if (code == 2 || code == 3) {
    primary = isDay ? const Color(0xFF83AFC9) : const Color(0xFF829BC1);
    secondary = isDay ? const Color(0xFF6E9FC0) : const Color(0xFF647FAE);
    tertiary = isDay ? const Color(0xFFD3A77B) : const Color(0xFFB19BCF);
  } else if (code == 45 || code == 48) {
    primary = isDay ? const Color(0xFF91AFBD) : const Color(0xFF8094AD);
    secondary = isDay ? const Color(0xFF739DAE) : const Color(0xFF627B98);
    tertiary = isDay ? const Color(0xFFC7B99D) : const Color(0xFFA5ADC2);
  } else if (code >= 95) {
    primary = isDay ? const Color(0xFF907BCB) : const Color(0xFFA092DF);
    secondary = isDay ? const Color(0xFF647FC0) : const Color(0xFF7189C5);
    tertiary = isDay ? const Color(0xFFC58DAA) : const Color(0xFFBD9BD5);
  } else if (code >= 51) {
    primary = isDay ? const Color(0xFF579BCB) : const Color(0xFF79A8D5);
    secondary = isDay ? const Color(0xFF70B3D0) : const Color(0xFF6389BC);
    tertiary = isDay ? const Color(0xFF829CD0) : const Color(0xFF9B9BCF);
  } else {
    primary = isDay ? const Color(0xFF83A9B6) : const Color(0xFF8097B4);
    secondary = isDay ? const Color(0xFF6E9BA9) : const Color(0xFF667F9F);
    tertiary = isDay ? const Color(0xFFC2A982) : const Color(0xFFAAA0C2);
  }
  return _WeatherPalette(
    primary: primary,
    secondary: secondary,
    tertiary: tertiary,
    deep: Color.lerp(primary, const Color(0xFF17212B), 0.28)!,
    glow: Color.lerp(primary, Colors.white, 0.22)!,
  );
}

_WeatherPalette _weatherPalette(int code, bool isDay, {bool dark = false}) {
  final base = _baseWeatherPalette(code, isDay);
  if (!dark) return base;
  return _WeatherPalette(
    primary: base.glow,
    secondary: Color.lerp(base.secondary, Colors.white, 0.18)!,
    tertiary: Color.lerp(base.tertiary, Colors.white, 0.20)!,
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
  final accent = palette.primary;
  final onAccent = dark ? background : const Color(0xFF17212B);
  final primaryContainer = Color.alphaBlend(
    accent.withValues(alpha: dark ? 0.22 : 0.12),
    card,
  );
  final secondaryContainer = Color.alphaBlend(
    accent.withValues(alpha: dark ? 0.16 : 0.09),
    soft,
  );
  final tertiaryContainer = Color.alphaBlend(
    palette.tertiary.withValues(alpha: dark ? 0.13 : 0.07),
    card,
  );
  final scheme = base.colorScheme.copyWith(
    primary: accent,
    onPrimary: onAccent,
    primaryContainer: primaryContainer,
    onPrimaryContainer: ink,
    secondary: palette.secondary,
    onSecondary: onAccent,
    secondaryContainer: secondaryContainer,
    onSecondaryContainer: ink,
    tertiary: palette.tertiary,
    onTertiary: onAccent,
    tertiaryContainer: tertiaryContainer,
    onTertiaryContainer: ink,
    surface: background,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceTint: accent,
    surfaceContainerLowest: background,
    surfaceContainerLow: soft,
    surfaceContainer: card,
    surfaceContainerHigh: dark
        ? const Color(0xFF20252A)
        : const Color(0xFFFFFFFF),
    surfaceContainerHighest: dark
        ? const Color(0xFF292F35)
        : const Color(0xFFE7EBEF),
    outline: dark ? const Color(0xFF68717A) : const Color(0xFF858D95),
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
