import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'features/home/presentation/home_screen.dart';

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6C929F),
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.expressive,
    );
    final scheme = dark
        ? base.copyWith(
            primary: const Color(0xFFB7D7E0),
            onPrimary: const Color(0xFF152B31),
            primaryContainer: const Color(0xFF3D5056),
            onPrimaryContainer: const Color(0xFFF2F7F8),
            secondary: const Color(0xFF9ED8C8),
            onSecondary: const Color(0xFF17352D),
            secondaryContainer: const Color(0xFF304B43),
            onSecondaryContainer: const Color(0xFFD9F4EA),
            tertiary: const Color(0xFFFFD18A),
            onTertiary: const Color(0xFF3B2B0D),
            tertiaryContainer: const Color(0xFF554324),
            onTertiaryContainer: const Color(0xFFFFE8C3),
            surface: const Color(0xFF212121),
            surfaceContainerLow: const Color(0xFF262626),
            surfaceContainer: const Color(0xFF292929),
            surfaceContainerHigh: const Color(0xFF303030),
            surfaceContainerHighest: const Color(0xFF383838),
            onSurface: const Color(0xFFFAFAFA),
            onSurfaceVariant: const Color(0xFFBDBDBD),
            outline: const Color(0xFF858585),
            outlineVariant: const Color(0xFF505050),
          )
        : base.copyWith(
            primary: const Color(0xFF426B78),
            onPrimary: Colors.white,
            primaryContainer: const Color(0xFFE2EDF0),
            onPrimaryContainer: const Color(0xFF1B3036),
            secondary: const Color(0xFF367565),
            onSecondary: Colors.white,
            secondaryContainer: const Color(0xFFDDEFE8),
            onSecondaryContainer: const Color(0xFF183B32),
            tertiary: const Color(0xFF94651F),
            onTertiary: Colors.white,
            tertiaryContainer: const Color(0xFFFFE9C7),
            onTertiaryContainer: const Color(0xFF3E2B0E),
            surface: const Color(0xFFFAFAFA),
            surfaceContainerLow: const Color(0xFFF5F5F5),
            surfaceContainer: const Color(0xFFF1F1F1),
            surfaceContainerHigh: const Color(0xFFEEEEEE),
            surfaceContainerHighest: const Color(0xFFE5E5E5),
            onSurface: const Color(0xFF212121),
            onSurfaceVariant: const Color(0xFF666666),
            outline: const Color(0xFF888888),
            outlineVariant: const Color(0xFFD0D0D0),
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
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
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness:
              dark ? Brightness.light : Brightness.dark,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurface,
          shape: const CircleBorder(),
          minimumSize: const Size(48, 48),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(52, 52),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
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
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.45),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      textTheme: (dark ? Typography.material2021().white : Typography.material2021().black)
          .apply(
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
            fontFamily: 'sans-serif',
          )
          .copyWith(
            displayLarge: (dark
                    ? Typography.material2021().white.displayLarge
                    : Typography.material2021().black.displayLarge)
                ?.copyWith(
              fontFamily: 'serif',
              fontWeight: FontWeight.w400,
              letterSpacing: -1.4,
              height: 1.04,
            ),
            displayMedium: (dark
                    ? Typography.material2021().white.displayMedium
                    : Typography.material2021().black.displayMedium)
                ?.copyWith(
              fontFamily: 'serif',
              fontWeight: FontWeight.w400,
              letterSpacing: -0.9,
              height: 1.08,
            ),
            headlineLarge: (dark
                    ? Typography.material2021().white.headlineLarge
                    : Typography.material2021().black.headlineLarge)
                ?.copyWith(
              fontFamily: 'sans-serif-medium',
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
            titleLarge: (dark
                    ? Typography.material2021().white.titleLarge
                    : Typography.material2021().black.titleLarge)
                ?.copyWith(
              fontFamily: 'sans-serif-medium',
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
            bodyLarge: (dark
                    ? Typography.material2021().white.bodyLarge
                    : Typography.material2021().black.bodyLarge)
                ?.copyWith(fontFamily: 'sans-serif', height: 1.42),
            bodyMedium: (dark
                    ? Typography.material2021().white.bodyMedium
                    : Typography.material2021().black.bodyMedium)
                ?.copyWith(fontFamily: 'sans-serif', height: 1.38),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Atmos Weather',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: const HomeScreen(),
    );
  }
}
