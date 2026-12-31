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

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final typography = Typography.material2021(platform: defaultTargetPlatform);
    final baseScheme = dark
        ? const ColorScheme.dark(
            primary: Color(0xFF9B9EAC),
            onPrimary: Color(0xFF101214),
            primaryContainer: Color(0xFF191C1F),
            onPrimaryContainer: Color(0xFFFFFFFF),
            secondary: Color(0xFF9B9EAC),
            onSecondary: Color(0xFF101010),
            secondaryContainer: Color(0xFF212529),
            onSecondaryContainer: Color(0xFFEAEAEA),
            tertiary: Color(0xFF9B9EAC),
            onTertiary: Color(0xFF101010),
            tertiaryContainer: Color(0xFF191C1F),
            onTertiaryContainer: Color(0xFFE8E8E8),
            surface: Color(0xFF101214),
            onSurface: Color(0xFFECEEF0),
            surfaceContainerLowest: Color(0xFF191C1F),
            surfaceContainerLow: Color(0xFF212529),
            surfaceContainer: Color(0xFF191C1F),
            surfaceContainerHigh: Color(0xFF191C1F),
            surfaceContainerHighest: Color(0xFF212529),
            onSurfaceVariant: Color(0xFF9AA0A6),
            outline: Color(0xFF777777),
            outlineVariant: Color(0xFF2B3035),
            error: Color(0xFFE0E0E0),
            onError: Color(0xFF000000),
            errorContainer: Color(0xFF292929),
            onErrorContainer: Color(0xFFFFFFFF),
          )
        : const ColorScheme.light(
            primary: Color(0xFF64808C),
            onPrimary: Color(0xFFFFFFFF),
            primaryContainer: Color(0xFFFFFFFF),
            onPrimaryContainer: Color(0xFF191C1F),
            secondary: Color(0xFF64808C),
            onSecondary: Color(0xFFFFFFFF),
            secondaryContainer: Color(0xFFEEF0F2),
            onSecondaryContainer: Color(0xFF222222),
            tertiary: Color(0xFF64808C),
            onTertiary: Color(0xFFFFFFFF),
            tertiaryContainer: Color(0xFFFFFFFF),
            onTertiaryContainer: Color(0xFF222222),
            surface: Color(0xFFF5F6F7),
            onSurface: Color(0xFF191C1F),
            surfaceContainerLowest: Color(0xFFFFFFFF),
            surfaceContainerLow: Color(0xFFEEF0F2),
            surfaceContainer: Color(0xFFFFFFFF),
            surfaceContainerHigh: Color(0xFFFFFFFF),
            surfaceContainerHighest: Color(0xFFEEF0F2),
            onSurfaceVariant: Color(0xFF686E75),
            outline: Color(0xFF888888),
            outlineVariant: Color(0xFFE3E6E9),
            error: Color(0xFF333333),
            onError: Color(0xFFFFFFFF),
            errorContainer: Color(0xFFEAEAEA),
            onErrorContainer: Color(0xFF111111),
          );

    // Shared glass treatment: translucent surfaces across the app, without
    // adding per-card blur layers or extra compositing cost.
    final scheme = baseScheme.copyWith(
      primaryContainer: baseScheme.primaryContainer.withValues(alpha: 0.78),
      secondaryContainer: baseScheme.secondaryContainer.withValues(alpha: 0.74),
      tertiaryContainer: baseScheme.tertiaryContainer.withValues(alpha: 0.78),
      surfaceContainerLowest: baseScheme.surfaceContainerLowest.withValues(alpha: 0.78),
      surfaceContainerLow: baseScheme.surfaceContainerLow.withValues(alpha: 0.72),
      surfaceContainer: baseScheme.surfaceContainer.withValues(alpha: 0.78),
      surfaceContainerHigh: baseScheme.surfaceContainerHigh.withValues(alpha: 0.78),
      surfaceContainerHighest: baseScheme.surfaceContainerHighest.withValues(alpha: 0.72),
    );

    return applyExpressive(ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: defaultTargetPlatform == TargetPlatform.android
          ? 'sans-serif-rounded'
          : null,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? const Color(0xFF101214) : const Color(0xFFF5F6F7),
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
          systemNavigationBarColor: dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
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
        color: scheme.surface.withValues(alpha: 0.78),
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: scheme.primary.withValues(alpha: dark ? 0.36 : 0.26),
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
              fontWeight: FontWeight.w400,
              letterSpacing: -0.6,
            ),
            titleLarge: (dark
                    ? typography.white.titleLarge
                    : typography.black.titleLarge)
                ?.copyWith(
              fontWeight: FontWeight.w400,
              letterSpacing: -0.35,
            ),
            titleMedium: (dark
                    ? typography.white.titleMedium
                    : typography.black.titleMedium)
                ?.copyWith(fontWeight: FontWeight.w400),
            labelLarge: (dark
                    ? typography.white.labelLarge
                    : typography.black.labelLarge)
                ?.copyWith(fontWeight: FontWeight.w400),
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
    return MaterialApp(
      title: 'Atmos Weather',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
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

