import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/presentation/home_screen.dart';
import 'features/home/presentation/expressive.dart';
import 'features/weather/application/weather_providers.dart';

class _ElasticScrollBehavior extends MaterialScrollBehavior {
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      BouncingScrollPhysics(parent: super.getScrollPhysics(context));
}

class WeatherApp extends ConsumerWidget {
  const WeatherApp({super.key});

  ThemeData _buildTheme(Brightness brightness, int? code, bool isDay) {
    final dark = brightness == Brightness.dark;
    final typography = Typography.material2021(platform: defaultTargetPlatform);
    final scheme = weatherScheme(code, isDay, brightness);

    return applyExpressive(ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: defaultTargetPlatform == TargetPlatform.android
          ? 'sans-serif-rounded'
          : null,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      splashFactory: NoSplash.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: scheme.surface,
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurface,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: const CircleBorder(),
          minimumSize: const Size(48, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          backgroundColor: Colors.transparent,
          side: BorderSide(color: scheme.outlineVariant),
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 48),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          backgroundColor: scheme.surfaceContainerHigh,
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 48),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(52, 52),
          foregroundColor: scheme.onPrimary,
          backgroundColor: scheme.primary.withValues(alpha: 0.82),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w400),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        modalBackgroundColor: scheme.surfaceContainerHigh,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerHigh,
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: scheme.primary.withValues(alpha: dark ? 0.24 : 0.15),
          borderRadius: BorderRadius.circular(18),
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        splashBorderRadius: BorderRadius.circular(18),
        overlayColor: WidgetStatePropertyAll(
          scheme.primary.withValues(alpha: 0.08),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.55),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        contentTextStyle: TextStyle(color: scheme.onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      textTheme: (dark ? typography.white : typography.black)
          .apply(
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          )
          .copyWith(
            displayLarge: (dark
                    ? typography.white.displayLarge
                    : typography.black.displayLarge)
                ?.copyWith(
              fontWeight: FontWeight.w300,
              letterSpacing: -1.5,
              height: 1.04,
            ),
            displayMedium: (dark
                    ? typography.white.displayMedium
                    : typography.black.displayMedium)
                ?.copyWith(
              fontWeight: FontWeight.w400,
              letterSpacing: -1.0,
              height: 1.08,
            ),
            headlineLarge: (dark
                    ? typography.white.headlineLarge
                    : typography.black.headlineLarge)
                ?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
            ),
            titleLarge: (dark
                    ? typography.white.titleLarge
                    : typography.black.titleLarge)
                ?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: -0.35,
            ),
            titleMedium: (dark
                    ? typography.white.titleMedium
                    : typography.black.titleMedium)
                ?.copyWith(fontWeight: FontWeight.w600),
            labelLarge: (dark
                    ? typography.white.labelLarge
                    : typography.black.labelLarge)
                ?.copyWith(fontWeight: FontWeight.w600),
            bodyLarge: (dark
                    ? typography.white.bodyLarge
                    : typography.black.bodyLarge)
                ?.copyWith(height: 1.42, fontWeight: FontWeight.w400),
            bodyMedium: (dark
                    ? typography.white.bodyMedium
                    : typography.black.bodyMedium)
                ?.copyWith(height: 1.38, fontWeight: FontWeight.w400),
            bodySmall: (dark
                    ? typography.white.bodySmall
                    : typography.black.bodySmall)
                ?.copyWith(fontWeight: FontWeight.w400),
            titleSmall: (dark
                    ? typography.white.titleSmall
                    : typography.black.titleSmall)
                ?.copyWith(fontWeight: FontWeight.w400),
            labelMedium: (dark
                    ? typography.white.labelMedium
                    : typography.black.labelMedium)
                ?.copyWith(fontWeight: FontWeight.w400),
            labelSmall: (dark
                    ? typography.white.labelSmall
                    : typography.black.labelSmall)
                ?.copyWith(fontWeight: FontWeight.w400),
          )
    ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final unitSystem = ref.watch(weatherUnitSystemProvider);
    // Rebuild the theme only when the sky changes, not on every refresh.
    final (code, isDay) = ref.watch(weatherProvider.select((value) {
      final current = value.valueOrNull?.current;
      return (current?.weatherCode, current?.isDay ?? true);
    }));
    return MaterialApp(
      title: 'Atmos Weather',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: _buildTheme(Brightness.light, code, isDay),
      darkTheme: _buildTheme(Brightness.dark, code, isDay),
      builder: (context, child) => ScrollConfiguration(
        behavior: _ElasticScrollBehavior(),
        child: WeatherUnitSystemScope(
          system: unitSystem,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

