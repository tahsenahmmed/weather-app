import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'features/home/presentation/home_screen.dart';

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8066D8),
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.expressive,
    );
    final scheme = dark
        ? base.copyWith(
            primary: const Color(0xFFD0BCFF),
            onPrimary: const Color(0xFF24104F),
            primaryContainer: const Color(0xFF51408C),
            onPrimaryContainer: const Color(0xFFF1E9FF),
            secondary: const Color(0xFF8BDCCB),
            onSecondary: const Color(0xFF00382F),
            secondaryContainer: const Color(0xFF24564D),
            onSecondaryContainer: const Color(0xFFC3F5E9),
            tertiary: const Color(0xFFFFB4C8),
            onTertiary: const Color(0xFF4A112B),
            tertiaryContainer: const Color(0xFF74334B),
            onTertiaryContainer: const Color(0xFFFFD9E2),
            surface: const Color(0xFF12111F),
            surfaceContainerLow: const Color(0xFF1C1A2B),
            surfaceContainer: const Color(0xFF211F32),
            surfaceContainerHigh: const Color(0xFF2B2840),
            surfaceContainerHighest: const Color(0xFF353149),
            onSurface: const Color(0xFFF4F0FF),
            onSurfaceVariant: const Color(0xFFCEC6DF),
            outline: const Color(0xFF948BAA),
            outlineVariant: const Color(0xFF49445B),
          )
        : base.copyWith(
            primary: const Color(0xFF5943A6),
            onPrimary: Colors.white,
            primaryContainer: const Color(0xFFE8DEFF),
            onPrimaryContainer: const Color(0xFF21104E),
            secondary: const Color(0xFF176B5C),
            onSecondary: Colors.white,
            secondaryContainer: const Color(0xFFBDEFE3),
            onSecondaryContainer: const Color(0xFF002F27),
            tertiary: const Color(0xFF9A3F61),
            onTertiary: Colors.white,
            tertiaryContainer: const Color(0xFFFFD9E4),
            onTertiaryContainer: const Color(0xFF3F1025),
            surface: const Color(0xFFF8F6FC),
            surfaceContainerLow: const Color(0xFFF2EFF8),
            surfaceContainer: const Color(0xFFECE8F3),
            surfaceContainerHigh: const Color(0xFFE5E0EF),
            surfaceContainerHighest: const Color(0xFFDDD7E9),
            onSurface: const Color(0xFF1B1825),
            onSurfaceVariant: const Color(0xFF514B60),
            outline: const Color(0xFF797286),
            outlineVariant: const Color(0xFFC9C2D4),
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
          .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface),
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
