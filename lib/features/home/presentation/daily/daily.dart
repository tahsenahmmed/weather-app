part of '../home_screen.dart';

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.items, required this.currentIsDay});

  final List<DayForecast> items;
  final bool currentIsDay;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final weekMin = items.map((item) => item.minTemperature).reduce(math.min);
    final weekMax = items.map((item) => item.maxTemperature).reduce(math.max);
    final weekRange = math.max(1.0, weekMax - weekMin);
    final colors = Theme.of(context).colorScheme;

    return _WeatherCard(
      enablePopup: false,
      title: '7-DAY FORECAST',
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                color: colors.outlineVariant.withValues(alpha: 0.42),
                height: 16,
              ),
            _OpenSource(
              builder: (tapContext) => Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: _ForecastTapFeedback(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _showForecastPopup(
                    tapContext,
                    _DailyDetailsSheet(
                      item: items[i],
                      isToday: i == 0,
                      isDay: i == 0 ? currentIsDay : true,
                    ),
                    heroTag: 'forecast-day-${items[i].date.millisecondsSinceEpoch}',
                  ),
                  child: Hero(
                    tag: 'forecast-day-${items[i].date.millisecondsSinceEpoch}',
                    createRectTween: (begin, end) => MaterialRectArcTween(
                      begin: begin,
                      end: end,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 43,
                              child: Text(
                                i == 0 ? 'Today' : DateFormat('EEE').format(items[i].date),
                                maxLines: 1,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            PulsarWeatherIcon(
                              weatherCode: items[i].weatherCode,
                              isDay: i == 0 ? currentIsDay : true,
                              size: 23,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            SizedBox(
                              width: 35,
                              child: Text(
                                '${items[i].value('precipitation_probability_max').round()}%',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colors.secondary,
                                  fontSize: 11,
                                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            SizedBox(
                              width: 30,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  formatTemperature(context, items[i].minTemperature, withUnit: false),
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    fontSize: 12,
                                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: SizedBox(
                                height: 7,
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final start = ((items[i].minTemperature - weekMin) / weekRange) * constraints.maxWidth;
                                    final finish = ((items[i].maxTemperature - weekMin) / weekRange) * constraints.maxWidth;
                                    final left = start.clamp(0.0, constraints.maxWidth).toDouble();
                                    final right = finish.clamp(left, constraints.maxWidth).toDouble();
                                    final barWidth = math.max(4.0, right - left)
                                        .clamp(0.0, constraints.maxWidth - left)
                                        .toDouble();
                                    return Stack(
                                      children: [
                                        Positioned.fill(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: colors.outlineVariant.withValues(alpha: 0.48),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left: left,
                                          width: barWidth,
                                          top: 0,
                                          bottom: 0,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [colors.secondary, colors.primary],
                                              ),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            SizedBox(
                              width: 30,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  formatTemperature(context, items[i].maxTemperature, withUnit: false),
                                  style: TextStyle(
                                    color: colors.onSurface,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: colors.onSurfaceVariant,
                              size: 17,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyDetailsSheet extends StatelessWidget {
  const _DailyDetailsSheet({required this.item, required this.isToday, required this.isDay});

  final DayForecast item;
  final bool isToday;
  final bool isDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    DateTime? parse(String? value) => value == null ? null : DateTime.tryParse(value);
    final sunrise = parse(item.sunrise);
    final sunset = parse(item.sunset);
    final metrics = <(String, String, IconData)>[
      ('Rain chance', '${item.value('precipitation_probability_max').round()}%', Icons.umbrella_rounded),
      ('Rain amount', '${item.value('precipitation_sum').toStringAsFixed(1)} mm', Icons.water_drop_rounded),
      ('Max wind', '${item.value('wind_speed_10m_max').round()} km/h', Icons.air_rounded),
      ('UV index', item.value('uv_index_max').toStringAsFixed(1), Icons.wb_sunny_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EntranceMotion(
          delay: Duration.zero,
          child: _ForecastDetailHeading(
            eyebrow: isToday ? 'DAILY OUTLOOK · TODAY' : 'DAILY OUTLOOK',
            title: isToday ? 'Today' : DateFormat('EEEE, MMMM d').format(item.date),
            subtitle: weatherDescription(item.weatherCode),
          ),
        ),
        const SizedBox(height: 20),
        _EntranceMotion(
          delay: const Duration(milliseconds: 55),
          child: _ForecastHeroPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PulsarWeatherIcon(
                    weatherCode: item.weatherCode,
                    isDay: isDay,
                    size: 62,
                    color: colors.onSurface,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            formatTemperature(context, item.maxTemperature, withUnit: false),
                            style: TextStyle(fontFamily: 'Manrope',
                              color: colors.onSurface,
                              fontSize: 52,
                              height: 1,
                              fontWeight: FontWeight.w400,
                              letterSpacing: -2,
                              fontFeatures: const [ui.FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        Text(
                          'DAYTIME HIGH',
                          style: TextStyle(fontFamily: 'Manrope',
                            color: colors.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Divider(color: colors.outlineVariant.withValues(alpha: 0.55), height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ForecastTemperatureRange(
                      label: 'LOW',
                      value: formatTemperature(context, item.minTemperature),
                      alignment: CrossAxisAlignment.start,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ForecastTemperatureRange(
                      label: 'HIGH',
                      value: formatTemperature(context, item.maxTemperature),
                      alignment: CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
        if (sunrise != null || sunset != null) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              if (sunrise != null)
                Expanded(
                  child: _SunTimeTile(
                    label: 'Sunrise',
                    time: sunrise,
                    icon: Icons.wb_twilight_rounded,
                  ),
                ),
              if (sunrise != null && sunset != null) const SizedBox(width: 10),
              if (sunset != null)
                Expanded(
                  child: _SunTimeTile(
                    label: 'Sunset',
                    time: sunset,
                    icon: Icons.nights_stay_outlined,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 22),
        const _ForecastSectionLabel(label: 'DAY AT A GLANCE'),
        const SizedBox(height: 11),
        _ForecastMetricGrid(metrics: metrics),
      ],
    );
  }
}

class _ForecastDetailHeading extends StatelessWidget {
  const _ForecastDetailHeading({required this.eyebrow, required this.title, required this.subtitle});
  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow, style: TextStyle(fontFamily: 'Manrope',color: colors.primary, fontSize: 11, fontWeight: FontWeight.w400, letterSpacing: 1.4)),
        const SizedBox(height: 5),
        Text(title, style: TextStyle(fontFamily: 'Manrope',color: colors.onSurface, fontSize: 29, height: 1.08, fontWeight: FontWeight.w400, letterSpacing: -0.9)),
        const SizedBox(height: 5),
        Text(subtitle, style: TextStyle(fontFamily: 'Manrope',color: colors.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.w400)),
      ],
    );
  }
}

class _ForecastHeroPanel extends StatelessWidget {
  const _ForecastHeroPanel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.42)),
      ),
      child: child,
    );
  }
}

class _ForecastSectionLabel extends StatelessWidget {
  const _ForecastSectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(fontFamily: 'Manrope',
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.w400,
        letterSpacing: 1.35,
      ),
    );
  }
}

class _ForecastTemperatureRange extends StatelessWidget {
  const _ForecastTemperatureRange({required this.label, required this.value, required this.alignment});
  final String label;
  final String value;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(label, style: TextStyle(fontFamily: 'Manrope',color: colors.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w400, letterSpacing: 1)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment == CrossAxisAlignment.end ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(value, style: TextStyle(fontFamily: 'Manrope',color: colors.onSurface, fontSize: 21, fontWeight: FontWeight.w400, fontFeatures: const [ui.FontFeature.tabularFigures()])),
        ),
      ],
    );
  }
}

class _ForecastMetricGrid extends StatelessWidget {
  const _ForecastMetricGrid({required this.metrics});
  final List<(String, String, IconData)> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 440 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent:
                66 + MediaQuery.textScalerOf(context).scale(40),
          ),
          itemCount: metrics.length,
          itemBuilder: (_, index) => _ForecastMetricTile(
            label: metrics[index].$1,
            value: metrics[index].$2,
            icon: metrics[index].$3,
          ),
        );
      },
    );
  }
}

class _ForecastMetricTile extends StatelessWidget {
  const _ForecastMetricTile({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 11),
      decoration: BoxDecoration(color: colors.surfaceContainerHigh, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.28)),),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.start, children: [
        Container(width: 29, height: 29, decoration: BoxDecoration(color: Color.alphaBlend(colors.primary.withValues(alpha: 0.16), colors.surfaceContainerHighest), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 16, color: colors.primary),),
        const SizedBox(height: 7),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontFamily: 'Manrope',color: colors.onSurface, fontSize: 17, fontWeight: FontWeight.w400, letterSpacing: -0.4, fontFeatures: const [ui.FontFeature.tabularFigures()]),),
        const SizedBox(height: 2),
        Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontFamily: 'Manrope',color: colors.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w400, letterSpacing: 0.55),),
      ],),
    );
  }
}
