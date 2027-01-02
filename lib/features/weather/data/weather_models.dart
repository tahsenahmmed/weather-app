class CurrentWeather {
  const CurrentWeather({
    required this.time,
    required this.values,
    required this.weatherCode,
    required this.isDay,
  });

  final DateTime time;
  final Map<String, double?> values;
  final int weatherCode;
  final bool isDay;

  double get temperature => value('temperature_2m');
  double get apparentTemperature => value('apparent_temperature');
  int get humidity => value('relative_humidity_2m').round();
  double get precipitation => value('precipitation');
  double get windSpeed => value('wind_speed_10m');

  double value(String key) => values[key] ?? 0;

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    if (json['temperature_2m'] is! num || json['apparent_temperature'] is! num) {
      throw const FormatException('Current or feels-like temperature is missing or invalid.');
    }
    if (json['weather_code'] is! num || json['is_day'] is! num) {
      throw const FormatException('Current weather condition is incomplete.');
    }
    final values = <String, double?>{};
    for (final entry in json.entries) {
      if (entry.value is num) {
        values[entry.key] = (entry.value as num).toDouble();
      }
    }
    return CurrentWeather(
      time: DateTime.parse(json['time'] as String),
      values: values,
      weatherCode: (json['weather_code'] as num).round(),
      isDay: (json['is_day'] as num) == 1,
    );
  }
}

class HourForecast {
  const HourForecast({
    required this.time,
    required this.values,
    required this.weatherCode,
    required this.isDay,
  });

  final DateTime time;
  final Map<String, double?> values;
  final int weatherCode;
  final bool isDay;

  double value(String key) => values[key] ?? 0;
  double get temperature => value('temperature_2m');
  int get precipitationProbability => value('precipitation_probability').round();
}

class DayForecast {
  const DayForecast({
    required this.date,
    required this.values,
    required this.weatherCode,
    this.sunrise,
    this.sunset,
  });

  final DateTime date;
  final Map<String, double?> values;
  final int weatherCode;
  final String? sunrise;
  final String? sunset;

  double value(String key) => values[key] ?? 0;
  double get maxTemperature => value('temperature_2m_max');
  double get minTemperature => value('temperature_2m_min');
}

class AirQualityHour {
  const AirQualityHour({
    required this.time,
    required this.values,
  });

  final DateTime time;
  final Map<String, double?> values;

  double value(String key) => values[key] ?? 0;
}

class AirQuality {
  const AirQuality({
    required this.time,
    required this.values,
    this.hourly = const [],
  });

  final DateTime time;
  final Map<String, double?> values;
  final List<AirQualityHour> hourly;

  double value(String key) => values[key] ?? 0;

  factory AirQuality.fromJson(
    Map<String, dynamic> json, {
    List<AirQualityHour> hourly = const [],
  }) {
    final values = <String, double?>{};
    for (final entry in json.entries) {
      if (entry.value is num) {
        values[entry.key] = (entry.value as num).toDouble();
      }
    }
    return AirQuality(
      time: DateTime.parse(json['time'] as String),
      values: values,
      hourly: hourly,
    );
  }
}

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.current,
    required this.hourly,
    required this.daily,
    required this.airQuality,
    required this.timezone,
    this.cachedAt,
  });

  final CurrentWeather current;
  final List<HourForecast> hourly;
  final List<DayForecast> daily;
  final AirQuality? airQuality;
  final String timezone;

  /// Present when this snapshot was restored from the local cache.
  final DateTime? cachedAt;
}

String weatherDescription(int code) {
  if (code == 0) return 'Clear sky';
  if (code == 1) return 'Mainly clear';
  if (code == 2) return 'Partly cloudy';
  if (code == 3) return 'Overcast';
  if (code == 45 || code == 48) return 'Foggy';
  if ([51, 53, 55, 56, 57].contains(code)) return 'Drizzle';
  if ([61, 63, 65, 66, 67, 80, 81, 82].contains(code)) return 'Rain';
  if ([71, 73, 75, 77, 85, 86].contains(code)) return 'Snow';
  if ([95, 96, 99].contains(code)) return 'Thunderstorm';
  return 'Current conditions';
}

List<HourForecast> buildHourlyForecast(
  Map<String, dynamic> hourlyData,
  CurrentWeather current, {
  int limit = 24,
}) {
  final times = (hourlyData['time'] as List).cast<String>();
  final currentHour = DateTime(
    current.time.year,
    current.time.month,
    current.time.day,
    current.time.hour,
  );
  final forecasts = <HourForecast>[];

  // The API's hourly value for the current clock-hour is a model estimate.
  // Use the observed current conditions for the "Now" point so every dashboard
  // surface displays the same temperature and condition.
  final currentValues = <String, double?>{...current.values};
  final currentHourIndex = times.indexWhere((raw) {
    final time = DateTime.parse(raw);
    return time.year == currentHour.year &&
        time.month == currentHour.month &&
        time.day == currentHour.day &&
        time.hour == currentHour.hour;
  });
  if (currentHourIndex >= 0) {
    final probability = hourlyData['precipitation_probability'] as List?;
    if (probability != null &&
        currentHourIndex < probability.length &&
        probability[currentHourIndex] is num) {
      currentValues['precipitation_probability'] =
          (probability[currentHourIndex] as num).toDouble();
    }
  }
  forecasts.add(
    HourForecast(
      time: current.time,
      values: currentValues,
      weatherCode: current.weatherCode,
      isDay: current.isDay,
    ),
  );

  for (var i = 0; i < times.length; i++) {
    final time = DateTime.parse(times[i]);
    if (!time.isAfter(currentHour)) continue;
    final values = <String, double?>{};
    for (final entry in hourlyData.entries) {
      if (entry.key == 'time' || entry.value is! List) continue;
      final list = entry.value as List;
      if (i < list.length && list[i] is num) {
        values[entry.key] = (list[i] as num).toDouble();
      }
    }
    forecasts.add(
      HourForecast(
        time: time,
        values: values,
        weatherCode: (values['weather_code'] ?? 0).round(),
        isDay: (values['is_day'] ?? 0) == 1,
      ),
    );
    if (forecasts.length >= limit) break;
  }
  return forecasts.take(limit).toList();
}
