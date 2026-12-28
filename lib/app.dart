import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/presentation/home_screen.dart';
import 'features/weather/application/weather_providers.dart';

class WeatherApp extends ConsumerWidget {
  const WeatherApp({super.key});

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final baseScheme = dark
        ? const ColorScheme.dark(
            primary: Color(0xFFFFC66D),
            onPrimary: Color(0xFF2B1D0B),
            primaryContainer: Color(0xFF3A4D61),
            onPrimaryContainer: Color(0xFFFFFFFF),
            secondary: Color(0xFF9EC9E8),
            onSecondary: Color(0xFF101010),
            secondaryContainer: Color(0xFF202020),
            onSecondaryContainer: Color(0xFFEAEAEA),
            tertiary: Color(0xFFFFD38A),
            onTertiary: Color(0xFF101010),
            tertiaryContainer: Color(0xFF292929),
            onTertiaryContainer: Color(0xFFE8E8E8),
            surface: Color(0xFF0D1925),
            onSurface: Color(0xFFFFFFFF),
            surfaceContainerLowest: Color(0xFF0A1520),
            surfaceContainerLow: Color(0xFF101F2D),
            surfaceContainer: Color(0xFF17283A),
            surfaceContainerHigh: Color(0xFF20354A),
            surfaceContainerHighest: Color(0xFF2A4055),
            onSurfaceVariant: Color(0xFFC0D0DE),
            outline: Color(0xFF777777),
            outlineVariant: Color(0xFF526B80),
            error: Color(0xFFE0E0E0),
            onError: Color(0xFF000000),
            errorContainer: Color(0xFF292929),
            onErrorContainer: Color(0xFFFFFFFF),
          )
        : const ColorScheme.light(
            primary: Color(0xFF9A5B16),
            onPrimary: Color(0xFFFFFFFF),
            primaryContainer: Color(0xFFFFE2B4),
            onPrimaryContainer: Color(0xFF57320D),
            secondary: Color(0xFF527D9B),
            onSecondary: Color(0xFFFFFFFF),
            secondaryContainer: Color(0xFFDCEBF5),
            onSecondaryContainer: Color(0xFF222222),
            tertiary: Color(0xFFB8792C),
            onTertiary: Color(0xFFFFFFFF),
            tertiaryContainer: Color(0xFFEDEDED),
            onTertiaryContainer: Color(0xFF222222),
            surface: Color(0xFFEAF2F8),
            onSurface: Color(0xFF111111),
            surfaceContainerLowest: Color(0xFFF8FBFD),
            surfaceContainerLow: Color(0xFFF2F7FB),
            surfaceContainer: Color(0xFFEAF2F8),
            surfaceContainerHigh: Color(0xFFE1EBF3),
            surfaceContainerHighest: Color(0xFFD5E3ED),
            onSurfaceVariant: Color(0xFF536A7D),
            outline: Color(0xFF888888),
            outlineVariant: Color(0xFFB9CBD8),
            error: Color(0xFF333333),
            onError: Color(0xFFFFFFFF),
            errorContainer: Color(0xFFEAEAEA),
            onErrorContainer: Color(0xFF111111),
          );

    // Translucent tonal containers are shared by cards, buttons, sheets,
    // inputs, and floating surfaces throughout the app.
    final scheme = baseScheme.copyWith(
      surfaceContainerLowest:
          baseScheme.surfaceContainerLowest.withValues(alpha: 0.66),
      surfaceContainerLow:
          baseScheme.surfaceContainerLow.withValues(alpha: 0.72),
      surfaceContainer:
          baseScheme.surfaceContainer.withValues(alpha: 0.76),
      surfaceContainerHigh:
          baseScheme.surfaceContainerHigh.withValues(alpha: 0.82),
      surfaceContainerHighest:
          baseScheme.surfaceContainerHighest.withValues(alpha: 0.88),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? const Color(0xFF0D1925) : const Color(0xFFEAF2F8),
      fontFamily: GoogleFonts.poppins().fontFamily,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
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
          backgroundColor: scheme.surfaceContainerHigh,
          disabledBackgroundColor: scheme.surfaceContainerLow,
          shape: const CircleBorder(),
          minimumSize: const Size(48, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          backgroundColor: scheme.surfaceContainerHigh,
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
          backgroundColor: scheme.primary.withValues(alpha: 0.90),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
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
        elevation: 5,
        shadowColor: dark ? const Color(0xFF000000) : const Color(0xFF6D8CA4),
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
      textTheme: (dark ? Typography.material2021().white : Typography.material2021().black)
          .apply(
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
            fontFamily: GoogleFonts.poppins().fontFamily,
          )
          .copyWith(
            displayLarge: (dark
                    ? Typography.material2021().white.displayLarge
                    : Typography.material2021().black.displayLarge)
                ?.copyWith(
              fontWeight: FontWeight.w300,
              letterSpacing: -1.5,
              height: 1.04,
            ),
            displayMedium: (dark
                    ? Typography.material2021().white.displayMedium
                    : Typography.material2021().black.displayMedium)
                ?.copyWith(
              fontWeight: FontWeight.w400,
              letterSpacing: -1.0,
              height: 1.08,
            ),
            headlineLarge: (dark
                    ? Typography.material2021().white.headlineLarge
                    : Typography.material2021().black.headlineLarge)
                ?.copyWith(
              fontFamily: GoogleFonts.poppins().fontFamily,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
            titleLarge: (dark
                    ? Typography.material2021().white.titleLarge
                    : Typography.material2021().black.titleLarge)
                ?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.25,
            ),
            titleMedium: (dark
                    ? Typography.material2021().white.titleMedium
                    : Typography.material2021().black.titleMedium)
                ?.copyWith(fontWeight: FontWeight.w700),
            labelLarge: (dark
                    ? Typography.material2021().white.labelLarge
                    : Typography.material2021().black.labelLarge)
                ?.copyWith(fontWeight: FontWeight.w700),
            bodyLarge: (dark
                    ? Typography.material2021().white.bodyLarge
                    : Typography.material2021().black.bodyLarge)
                ?.copyWith(height: 1.42, fontWeight: FontWeight.w600),
            bodyMedium: (dark
                    ? Typography.material2021().white.bodyMedium
                    : Typography.material2021().black.bodyMedium)
                ?.copyWith(height: 1.38, fontWeight: FontWeight.w600),
            bodySmall: (dark
                    ? Typography.material2021().white.bodySmall
                    : Typography.material2021().black.bodySmall)
                ?.copyWith(fontWeight: FontWeight.w500),
            titleSmall: (dark
                    ? Typography.material2021().white.titleSmall
                    : Typography.material2021().black.titleSmall)
                ?.copyWith(fontWeight: FontWeight.w700),
            labelMedium: (dark
                    ? Typography.material2021().white.labelMedium
                    : Typography.material2021().black.labelMedium)
                ?.copyWith(fontWeight: FontWeight.w600),
            labelSmall: (dark
                    ? Typography.material2021().white.labelSmall
                    : Typography.material2021().black.labelSmall)
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final temperatureUnit = ref.watch(temperatureUnitProvider);
    return MaterialApp(
      title: 'Atmos Weather',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      builder: (context, child) => TemperatureUnitScope(
        unit: temperatureUnit,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const HomeScreen(),
    );
  }
}

