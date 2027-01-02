part of '../home_screen.dart';

class _HeaderGlassSurface extends StatelessWidget {
  const _HeaderGlassSurface({
    required this.child,
    required this.weatherTint,
  });

  final Widget child;
  final Color weatherTint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _headerGlassDecoration(
        context,
        weatherTint: weatherTint,
        circular: true,
      ),
      child: child,
    );
  }
}

class _HeaderGlassPill extends StatelessWidget {
  const _HeaderGlassPill({
    required this.child,
    required this.weatherTint,
  });

  final Widget child;
  final Color weatherTint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _headerGlassDecoration(
        context,
        weatherTint: weatherTint,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        child: child,
      ),
    );
  }
}

class _LocationNameLabel extends StatelessWidget {
  const _LocationNameLabel({
    required this.name,
    required this.style,
  });

  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: [
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.18),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      child: Text(
        name,
        key: ValueKey(name),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}

class _LocationHeader extends ConsumerStatefulWidget {
  const _LocationHeader({required this.location, required this.current});

  final WeatherLocation location;
  final CurrentWeather current;

  @override
  ConsumerState<_LocationHeader> createState() => _LocationHeaderState();
}

class _MenuEntrance extends StatelessWidget {
  const _MenuEntrance({
    required this.child,
    required this.animation,
    required this.start,
  });

  final Widget child;
  final Animation<double> animation;
  final double start;

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: animation, child: child);
}

class _SettingsGlassPanel extends StatelessWidget {
  const _SettingsGlassPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7, tileMode: TileMode.clamp),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.38),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: colors.onSurface.withValues(alpha: 0.12),
              width: 0.8,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final unit = ref.watch(temperatureUnitProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Settings', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w400))),
              ],
            ),
            const SizedBox(height: 22),
            _SettingsGlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('APPEARANCE', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w400, letterSpacing: 1.1)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_rounded)),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (value) => ref.read(themeModeProvider.notifier).setMode(value.first),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SettingsGlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TEMPERATURE UNIT', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w400, letterSpacing: 1.1)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<TemperatureUnit>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: TemperatureUnit.celsius, label: Text('Celsius  °C')),
                        ButtonSegment(value: TemperatureUnit.fahrenheit, label: Text('Fahrenheit  °F')),
                      ],
                      selected: {unit},
                      onSelectionChanged: (value) => ref.read(temperatureUnitProvider.notifier).setUnit(value.first),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CitySearchSheet extends ConsumerStatefulWidget {
  const _CitySearchSheet();

  @override
  ConsumerState<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _RollingTemperatureText extends StatelessWidget {
  const _RollingTemperatureText({required this.value, required this.style});

  final String value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: Text(value, key: ValueKey(value), maxLines: 1, style: style),
    );
  }
}

class _FloatingWeatherBar extends StatelessWidget {
  const _FloatingWeatherBar({
    required this.current,
    required this.progress,
    required this.refreshPull,
    required this.onTap,
  });

  final CurrentWeather current;
  final ValueListenable<double> progress;
  final ValueListenable<double> refreshPull;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final temperature = formatTemperature(
      context,
      current.temperature,
      withUnit: false,
    ).replaceAll('°', '').trim();
    final digits = RegExp(r'\d').allMatches(temperature).length;
    final negative =
        temperature.startsWith('-') || temperature.startsWith('−');
    final compactSize = (digits <= 1 ? 34.0 : digits == 2 ? 31.0 : 27.0) -
        (negative ? 2.0 : 0.0);
    final screenWidth = math.min(MediaQuery.sizeOf(context).width, 1050.0);
    final statusTop = MediaQuery.paddingOf(context).top;

    return AnimatedBuilder(
      animation: Listenable.merge([progress, refreshPull]),
      builder: (context, _) {
        final colors = Theme.of(context).colorScheme;
        final dark = Theme.of(context).brightness == Brightness.dark;
        final t = progress.value.clamp(0.0, 1.0).toDouble();
        final settle = Curves.easeInOutSine.transform(t);
        // The pill appears only in the second half of the collapse.
        final glass = Curves.easeInOutCubic.transform(
          ((t - 0.35) / 0.65).clamp(0.0, 1.0).toDouble(),
        );

        final ink = Color.lerp(
          Color.lerp(colors.onSurface, colors.primary, 0.35),
          colors.onPrimaryContainer,
          glass,
        )!;

        final width = ui.lerpDouble(
          screenWidth - 40,
          math.min(screenWidth - 88, 250),
          settle,
        )!;
        final top = ui.lerpDouble(statusTop + 89, statusTop + 8, settle)! +
            refreshPull.value;
        final height = ui.lerpDouble(210, 52, settle)!;
        final radius = BorderRadius.circular(ui.lerpDouble(8, 26, settle)!);

        return Positioned(
          top: top,
          left: (screenWidth - width) / 2,
          width: width,
          height: height,
          child: IgnorePointer(
            ignoring: t < 0.98,
            child: Semantics(
              button: t >= 0.98,
              hint: 'Scroll to top',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                // Paint the shadow outside the clip so it remains visible.
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(
                          alpha: (dark ? 0.0 : 0.0) * glass,
                        ),
                        blurRadius: 20 * glass,
                        offset: Offset(0, 6 * glass),
                        blurStyle: BlurStyle.outer,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: BackdropFilter(
                      enabled: glass > 0,
                      filter: ui.ImageFilter.blur(
                        sigmaX: 12 * glass,
                        sigmaY: 12 * glass,
                        tileMode: TileMode.clamp,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              colors.primaryContainer
                                  .withValues(alpha: 0.30 * glass),
                              Color.lerp(
                                colors.primaryContainer,
                                colors.tertiaryContainer,
                                0.6,
                              )!
                                  .withValues(alpha: 0.12 * glass),
                            ],
                          ),
                          border: Border.all(
                            color: colors.primary
                                .withValues(alpha: 0.22 * glass),
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: ui.lerpDouble(2, 9, settle)!,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: ui.lerpDouble(0, 8, settle)!,
                                right: ui.lerpDouble(0, 148, settle)!,
                                top: 0,
                                bottom: ui.lerpDouble(36, 0, settle)!,
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: _RollingTemperatureText(
                                      value: temperature,
                                      style: TextStyle(
                                        fontFamily: 'Manrope', fontWeight: FontWeight.w300,
                                        color: ink,
                                        fontSize: ui.lerpDouble(
                                          174,
                                          compactSize,
                                          settle,
                                        )!,
                                        height: 0.98,
                                        letterSpacing: ui.lerpDouble(
                                          -5.5,
                                          -0.6,
                                          settle,
                                        )!,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ).copyWith(
                                        fontVariations: [
                                          FontVariation(
                                            'wght',
                                            ui.lerpDouble(300, 600, settle)!,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                top: ui.lerpDouble(178, 10, settle)!,
                                height: 32,
                                child: Align(
                                  alignment: Alignment.lerp(
                                    Alignment.center,
                                    Alignment.centerRight,
                                    settle,
                                  )!,
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      left: ui.lerpDouble(38, 80, settle)!,
                                      right: ui.lerpDouble(38, 0, settle)!,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            weatherDescription(
                                              current.weatherCode,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: ink,
                                              fontSize: ui.lerpDouble(
                                                17,
                                                12,
                                                settle,
                                              )!,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          width: 32,
                                          height: 32,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: colors.surface.withValues(
                                              alpha: 0.65 * glass,
                                            ),
                                          ),
                                          child: PulsarWeatherIcon(
                                            weatherCode: current.weatherCode,
                                            isDay: current.isDay,
                                            size: ui.lerpDouble(
                                              26,
                                              22,
                                              settle,
                                            )!,
                                            color: ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CurrentWeatherHero extends StatelessWidget {
  const _CurrentWeatherHero({required this.current, required this.location, required this.collapseProgress});

  final CurrentWeather current;
  final WeatherLocation location;
  final ValueListenable<double> collapseProgress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 2, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _LocationHeader(location: location, current: current),
          const SizedBox(height: 240),
          const SizedBox(height: 1),
          const SizedBox(height: 12),
          ValueListenableBuilder<double>(
            valueListenable: collapseProgress,
            builder: (context, progress, _) {
              final fade = Curves.easeOutCubic.transform(
                (progress / 0.34).clamp(0.0, 1.0),
              );
              return Opacity(
                opacity: 1 - fade,
                child: Transform.translate(
                  offset: Offset(0, -4 * fade),
                  child: Text(
                    'Feels like ${formatTemperature(context, current.apparentTemperature)}',
                    style: TextStyle(
                      color: colors.onSurface.withValues(alpha: 0.90),
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.25,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WeatherScene extends StatefulWidget {
  const _WeatherScene({
    required this.weatherCode,
    required this.isDay,
    required this.windSpeed,
    required this.windDirection,
    required this.scrollProgress,
  });

  final int weatherCode;
  final bool isDay;
  final double windSpeed;
  final double windDirection;
  final ValueListenable<double> scrollProgress;

  @override
  State<_WeatherScene> createState() => _WeatherSceneState();
}

class _WeatherSceneState extends State<_WeatherScene>
    with SingleTickerProviderStateMixin {
  late final RainParticleBridge _rainBridge = RainParticleBridge();
  ui.FragmentShader? _rainShader;

  @override
  void initState() {
    super.initState();
    widget.scrollProgress.addListener(_syncAnimation);
    final preloadedProgram = preloadedWeatherShaderProgram;
    if (preloadedProgram != null) {
      _rainShader = preloadedProgram.fragmentShader();
    } else {
      preloadWeatherShader().then((program) {
        if (!mounted || program == null) return;
        setState(() => _rainShader = program.fragmentShader());
      });
    }
  }

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  void _syncAnimation() {
    if (!mounted) return;
    final still = MediaQuery.of(context).disableAnimations;
    final covered = !(ModalRoute.of(context)?.isCurrent ?? true);
    final scrolledAway = widget.scrollProgress.value >= 0.98;
    if (still || covered || scrolledAway) {
      _controller.stop();
      if (still) _controller.value = 0.35;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    widget.scrollProgress.removeListener(_syncAnimation);
    _controller.dispose();
    _rainShader?.dispose();
    _rainBridge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _WeatherScenePainter(
            progress: (_controller.value * 5) % 1.0,
            slow: _controller.value,
            rainBridge: _rainBridge,
            rainShader: _rainShader,
            weatherCode: widget.weatherCode,
            isDay: widget.isDay,
            windSpeed: widget.windSpeed,
            windDirection: widget.windDirection,
          ),
        ),
      ),
    );
  }
}

class _WeatherScenePainter extends CustomPainter {
  const _WeatherScenePainter({
    required this.progress,
    required this.slow,
    this.rainBridge,
    this.rainShader,
    required this.weatherCode,
    required this.isDay,
    required this.windSpeed,
    required this.windDirection,
  });

  final double progress;
  final double slow;
  final RainParticleBridge? rainBridge;
  final ui.FragmentShader? rainShader;
  final int weatherCode;
  final bool isDay;
  final double windSpeed;
  final double windDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final code = weatherCode;
    if (code < 0 || code > 99) return;
    final isSnow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    final isDrizzle = code >= 51 && code <= 57;
    final isRain = (code >= 61 && code <= 67) || (code >= 80 && code <= 82);
    final isStorm = code >= 95 && code <= 99;
    final isFog = code == 45 || code == 48;
    final isClear = code == 0 || code == 1;
    final isPartlyCloudy = code == 2;
    final opacity = isDay ? 0.40 : 0.32;
    final paint = Paint()..style = PaintingStyle.fill;
    final center = Offset(size.width * 0.80, size.height * 0.22);

    // Add subtle full-scene movement behind the main weather illustration.
    _paintAmbient(canvas, size);
    final shaderRain = _paintShaderRain(canvas, size);

    // One coherent weather illustration: never tile or scatter duplicate
    // suns, moons, or clouds across the background.
    if (isClear) {
      if (isDay) {
        paint.color = const Color(0xFFFFD98A).withValues(alpha: opacity);
        canvas.drawCircle(
          center,
          39 + 3 * math.sin(progress * math.pi * 2),
          paint,
        );
        // Sparse, slow-moving sand motes add life to clear desert skies
        // without introducing a costly particle system.
        paint.color = const Color(0xFFFFE4B5).withValues(alpha: 0.20);
        for (var i = 0; i < 7; i++) {
          final x = i * size.width * 0.15 +
              math.sin(progress * math.pi * 2 + i) * size.width * 0.03;
          final y = size.height * (0.70 + (i % 3) * 0.045);
          canvas.drawCircle(Offset(x, y), i.isEven ? 1.35 : 0.9, paint);
        }
      } else {
        paint.color = const Color(0xFFDCEBFF).withValues(alpha: opacity * 1.7);
        canvas.drawCircle(center, 23, paint);
        paint.color = const Color(0xFF34445F).withValues(alpha: opacity * 1.8);
        canvas.drawCircle(center + const Offset(11, -8), 21, paint);

        // Seeded positions remain fixed; only their subtle brightness twinkles.
        final random = math.Random(7);
        for (var i = 0; i < 30; i++) {
          final star = Offset(
            random.nextDouble() * size.width,
            random.nextDouble() * size.height * 0.5,
          );
          final glow =
              0.5 + 0.5 * math.sin(progress * math.pi * 4 + i);
          paint
            ..style = PaintingStyle.fill
            ..color = Colors.white.withValues(alpha: 0.2 + 0.5 * glow);
          canvas.drawCircle(star, i % 5 == 0 ? 1.6 : 0.9, paint);
        }
      }
      return;
    }

    if (isFog) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: opacity);
      final drift = math.sin(progress * math.pi * 2) * 7;
      for (var i = 0; i < 3; i++) {
        final y = size.height * (0.25 + i * 0.13);
        canvas.drawLine(
          Offset(size.width * 0.59 + drift, y),
          Offset(size.width * 0.96 + drift, y),
          paint,
        );
      }
      return;
    }

    final windFactor = (windSpeed / 60).clamp(0.0, 1.0).toDouble();
    // Meteorological direction is where wind comes from, so negate its
    // horizontal component to move the cloud and precipitation downwind.
    final windSideways =
        (-math.sin(windDirection * math.pi / 180) * windFactor).toDouble();
    final drift = (math.sin(progress * math.pi * 2) *
        (12 + (windSpeed / 3).clamp(0.0, 18.0))).toDouble();
    final cloudCenter = Offset(
      size.width * 0.79 + drift + windSideways * 8,
      size.height * 0.27,
    );
    final cloud = Path()
      ..moveTo(cloudCenter.dx - 48, cloudCenter.dy + 16)
      ..cubicTo(
        cloudCenter.dx - 65,
        cloudCenter.dy + 16,
        cloudCenter.dx - 66,
        cloudCenter.dy - 8,
        cloudCenter.dx - 49,
        cloudCenter.dy - 13,
      )
      ..cubicTo(
        cloudCenter.dx - 47,
        cloudCenter.dy - 34,
        cloudCenter.dx - 19,
        cloudCenter.dy - 43,
        cloudCenter.dx - 5,
        cloudCenter.dy - 25,
      )
      ..cubicTo(
        cloudCenter.dx + 14,
        cloudCenter.dy - 48,
        cloudCenter.dx + 48,
        cloudCenter.dy - 35,
        cloudCenter.dx + 48,
        cloudCenter.dy - 9,
      )
      ..cubicTo(
        cloudCenter.dx + 73,
        cloudCenter.dy - 5,
        cloudCenter.dx + 69,
        cloudCenter.dy + 19,
        cloudCenter.dx + 47,
        cloudCenter.dy + 19,
      )
      ..lineTo(cloudCenter.dx - 48, cloudCenter.dy + 19)
      ..close();

    if (isPartlyCloudy) {
      final skyBodyCenter = cloudCenter + const Offset(-30, -31);
      if (isDay) {
        paint.color = const Color(0xFFFFD98A).withValues(alpha: opacity * 1.8);
        canvas.drawCircle(skyBodyCenter, 24, paint);
      } else {
        final crescent = Path()
          ..moveTo(skyBodyCenter.dx + 15, skyBodyCenter.dy - 20)
          ..quadraticBezierTo(
            skyBodyCenter.dx - 13,
            skyBodyCenter.dy - 20,
            skyBodyCenter.dx - 15,
            skyBodyCenter.dy + 3,
          )
          ..quadraticBezierTo(
            skyBodyCenter.dx - 11,
            skyBodyCenter.dy + 25,
            skyBodyCenter.dx + 15,
            skyBodyCenter.dy + 20,
          )
          ..quadraticBezierTo(
            skyBodyCenter.dx + 1,
            skyBodyCenter.dy + 5,
            skyBodyCenter.dx + 15,
            skyBodyCenter.dy - 20,
          )
          ..close();
        paint.color = const Color(0xFFDCEBFF).withValues(alpha: opacity * 1.7);
        canvas.drawPath(crescent, paint);
      }
    }

    double pulse(double at) =>
        (1 - (progress - at).abs() / 0.012).clamp(0.0, 1.0).toDouble();
    final flash = (isStorm
        ? math.max(pulse(0.50), pulse(0.54) * 0.6)
        : 0.0).toDouble();

    if (code == 3 || isRain || isDrizzle || isStorm) {
      canvas.save();
      canvas.translate(-size.width * 0.25, size.height * 0.075);
      canvas.scale(1.12, 0.86);
      paint.color = (isDay ? const Color(0xFFDDE7F0) : const Color(0xFF8FA4BD))
          .withValues(alpha: opacity * (code == 3 ? 0.58 : 0.34));
      canvas.drawPath(cloud, paint);
      canvas.restore();
      canvas.save();
      canvas.translate(-size.width * 0.06, size.height * 0.16);
      canvas.scale(0.78, 0.70);
      paint.color = (isDay ? const Color(0xFFC9D8E8) : const Color(0xFF7186A2))
          .withValues(alpha: opacity * (code == 3 ? 0.48 : 0.25));
      canvas.drawPath(cloud, paint);
      canvas.restore();
    }
    paint.color = (isDay ? const Color(0xFFF5F8FC) : const Color(0xFFB9CBE2))
        .withValues(alpha: isDay ? 0.76 : 0.62);
    canvas.drawPath(cloud, paint);
    if (flash > 0) {
      canvas.drawCircle(
        cloudCenter + const Offset(2, 8),
        43,
        Paint()
          ..color = const Color(0xFFFFE6A6).withValues(alpha: flash * 0.15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    if (isSnow || isRain || isDrizzle || isStorm) {
      final count = shaderRain ? 0 : isSnow ? 28 : isDrizzle ? 24 : 30;
      final nearSpeed = isSnow ? 3 : isDrizzle ? 18 : 30;
      final farSpeed = isSnow ? 2 : isDrizzle ? 12 : 20;
      // Android computes the rain streak positions in Rust in one FFI batch.
      // Snow and unsupported platforms retain the original Dart implementation.
      final rustParticles = isSnow || shaderRain
          ? null
          : rainBridge?.compute(
              progress: progress,
              centerX: cloudCenter.dx,
              centerY: cloudCenter.dy,
              windSideways: windSideways,
              opacity: opacity,
              nearSpeed: nearSpeed.toDouble(),
              farSpeed: farSpeed.toDouble(),
              stormMultiplier: isStorm ? 1.15 : 1.0,
              particleCount: count,
            );
      if (rustParticles != null) {
        final particlesPerLayer = rustParticles.length ~/ 10;
        for (var i = 0; i < rustParticles.length ~/ 5; i++) {
          final offset = i * 5;
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = i < particlesPerLayer ? 1.15 : 1.8
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: rustParticles[offset + 3]);
          canvas.drawLine(
            Offset(rustParticles[offset], rustParticles[offset + 1]),
            Offset(
              rustParticles[offset] + rustParticles[offset + 4],
              rustParticles[offset + 1] + rustParticles[offset + 2],
            ),
            paint,
          );
        }
      } else {
        // Original renderer remains the Web / fallback implementation.
        for (var layer = 1; layer >= 0; layer--) {
          final near = layer == 0;
          for (var i = 0; i < count; i++) {
            final x = cloudCenter.dx - 42 + (i % 6) * 17;
            final fall = near ? nearSpeed : farSpeed;
            final phase = (progress * fall + i * 0.37) % 1.0;
            final y = cloudCenter.dy + 27 + phase * 80;
            final length = near ? 13.0 : 7.0;
            final fade = math.sin(phase * math.pi);
            if (isSnow) {
              paint
                ..style = PaintingStyle.fill
                ..color = Colors.white.withValues(
                  alpha: (near ? 0.38 : 0.22) * fade,
                );
              canvas.drawCircle(
                Offset(x + windSideways * 4, y),
                near ? 1.8 : 1.2,
                paint,
              );
            } else {
              paint
                ..style = PaintingStyle.stroke
                ..strokeWidth = near ? 1.8 : 1.15
                ..strokeCap = StrokeCap.round
                ..color = Colors.white.withValues(
                  alpha: (near ? opacity * 2.05 : opacity * 1.25) *
                      (isStorm ? 1.15 : 1.0) * fade,
                );
              final slant = windSideways * 10;
              canvas.drawLine(
                Offset(x, y),
                Offset(x + slant, y + length),
                paint,
              );
            }
          }
        }
      }

      if (flash > 0) {
        final bolt = Path()
          ..moveTo(cloudCenter.dx + 9, cloudCenter.dy + 16)
          ..lineTo(cloudCenter.dx - 1, cloudCenter.dy + 37)
          ..lineTo(cloudCenter.dx + 8, cloudCenter.dy + 37)
          ..lineTo(cloudCenter.dx - 2, cloudCenter.dy + 55);
        paint
          ..color = const Color(0xFFFFE6A6).withValues(alpha: flash * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;
        canvas.drawPath(bolt, paint);
      }
    }
  }

  bool _paintShaderRain(Canvas canvas, Size size) {
    final code = weatherCode;
    final drizzle = code >= 51 && code <= 57;
    final wet = drizzle ||
        (code >= 61 && code <= 67) ||
        (code >= 80 && code <= 82) ||
        (code >= 95 && code <= 99);
    final shader = rainShader;
    if (shader == null || !wet) return false;

    final heavy = code == 65 || code == 67 || code == 82 || code >= 95;
    final wind = -math.sin(windDirection * math.pi / 180) *
        (windSpeed / 60).clamp(0.0, 1.0);
    final color = isDay
        ? const Color(0xFF3F6C99)
        : const Color(0xFFCFE2FF);
    final values = <double>[
      size.width,
      size.height,
      progress,
      wind * 0.35,
      drizzle ? 0.35 : heavy ? 0.9 : 0.6,
      color.r,
      color.g,
      color.b,
      drizzle ? 0.45 : 0.65,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    return true;
  }

  void _paintAmbient(Canvas canvas, Size size) {
    final code = weatherCode;
    final snow = (code >= 71 && code <= 77) || code == 85 || code == 86;
    final drizzle = code >= 51 && code <= 57;
    final rain = drizzle ||
        (code >= 61 && code <= 67) ||
        (code >= 80 && code <= 82) ||
        (code >= 95 && code <= 99);
    final fog = code == 45 || code == 48;
    final cloudy = code >= 2 && !fog;

    final paint = Paint()..style = PaintingStyle.fill;
    if (cloudy) {
      paint.color = Colors.white.withValues(alpha: isDay ? 0.075 : 0.045);
      for (var i = 0; i < 3; i++) {
        final phase = (slow * (i == 1 ? 2 : 1) + i * 0.37) % 1.0;
        final cloudCenter = Offset(
          -105 + phase * (size.width + 210),
          size.height * (0.12 + i * 0.105),
        );
        final cloud = Path()
          ..addOval(Rect.fromCenter(
            center: cloudCenter,
            width: 138,
            height: 31,
          ),)
          ..addOval(Rect.fromCircle(
            center: cloudCenter + const Offset(-24, -9),
            radius: 23,
          ),)
          ..addOval(Rect.fromCircle(
            center: cloudCenter + const Offset(17, -12),
            radius: 27,
          ),);
        canvas.drawPath(cloud, paint);
      }
    }

    // Lightweight atmospheric layers share the existing scene ticker.
    // Clear days get a slow solar halo; fog gets broad drifting mist bands.
    if (!rain && !snow && !fog && (code == 0 || code == 1) && isDay) {
      final pulse = 0.5 + 0.5 * math.sin(slow * math.pi * 2);
      final center = Offset(size.width * 0.78, size.height * 0.18);
      final haloPaint = Paint()
        ..color = const Color(0xFFFFD58A).withValues(alpha: 0.045 + pulse * 0.025)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);
      canvas.drawCircle(center, 76 + pulse * 9, haloPaint);
      final corePaint = Paint()
        ..color = const Color(0xFFFFE4AD).withValues(alpha: 0.035 + pulse * 0.018)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);
      canvas.drawCircle(center, 34 + pulse * 5, corePaint);
    }

    if (fog) {
      for (var band = 0; band < 3; band++) {
        final phase = (slow * (0.22 + band * 0.035) + band * 0.31) % 1.0;
        final x = phase * (size.width + 220) - 110;
        final y = size.height * (0.30 + band * 0.13);
        final mist = Paint()
          ..color = (isDay ? Colors.white : const Color(0xFFB9CBE2))
              .withValues(alpha: 0.035 + band * 0.008)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, y),
            width: size.width * 0.58,
            height: 24 + band * 8,
          ),
          mist,
        );
      }
    }

    if ((!rain && !snow) || fog || (rain && rainShader != null)) return;
    final random = math.Random(11);
    final wind = -math.sin(windDirection * math.pi / 180) *
        (windSpeed / 60).clamp(0.0, 1.0);
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = (isDay ? const Color(0xFF52779B) : Colors.white)
          .withValues(alpha: 0.28);
    for (var i = 0; i < 48; i++) {
      final x0 = random.nextDouble() * size.width;
      final phase = (slow * (snow ? 1 : drizzle ? 4 : 5) +
              random.nextDouble()) %
          1.0;
      final y = phase * (size.height + 48) - 24;
      final sway = snow ? math.sin(progress * math.pi * 4 + i) * 11 : 0.0;
      final x = x0 + sway + wind * phase * 76;
      if (snow) {
        paint
          ..style = PaintingStyle.fill
          ..color = Colors.white.withValues(alpha: 0.38);
        canvas.drawCircle(
          Offset(x, y),
          1.1 + (i % 3) * 0.45,
          paint,
        );
      } else {
        final length = drizzle ? 7.0 : 13.0;
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = drizzle ? 1.0 : 1.35
          ..color = (isDay ? const Color(0xFF52779B) : Colors.white)
              .withValues(alpha: drizzle ? 0.22 : 0.30);
        canvas.drawLine(
          Offset(x, y),
          Offset(x + wind * length * 0.7, y + length),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherScenePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.weatherCode != weatherCode ||
      oldDelegate.isDay != isDay ||
      oldDelegate.windSpeed != windSpeed ||
      oldDelegate.windDirection != windDirection ||
      oldDelegate.rainShader != rainShader;
}

class PulsarWeatherIcon extends StatelessWidget {
  const PulsarWeatherIcon({
    super.key,
    required this.weatherCode,
    this.isDay = true,
    this.size = 28,
    this.color,
  });

  final int weatherCode;
  final bool isDay;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Icon(
        _fallbackWeatherIcon(weatherCode, isDay: isDay),
        size: size,
        color: color ?? Theme.of(context).colorScheme.onSurface,
      );
}

IconData _fallbackWeatherIcon(int code, {required bool isDay}) {
  if (code <= 1) return isDay ? Icons.wb_sunny_outlined : Icons.nightlight_round;
  if (code == 2) return Icons.cloud_queue_rounded;
  if (code == 3) return Icons.cloud_outlined;
  if (code == 45 || code == 48) return Icons.blur_on_rounded;
  if (code >= 95) return Icons.thunderstorm_outlined;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return Icons.ac_unit_rounded;
  if (code >= 51 && code <= 67 || (code >= 80 && code <= 82)) return Icons.water_drop_outlined;
  return Icons.cloud_outlined;
}
