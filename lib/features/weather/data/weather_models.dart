class CurrentWeather {
  const CurrentWeather({
    required this.time,
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.isDay,
    required this.precipitation,
    required this.weatherCode,
    required this.windSpeed,
  });

  final DateTime time;
  final double temperature;
  final double apparentTemperature;
  final int humidity;
  final bool isDay;
  final double precipitation;
  final int weatherCode;
  final double windSpeed;

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      time: DateTime.parse(json['time'] as String),
      temperature: (json['temperature_2m'] as num).toDouble(),
      apparentTemperature: (json['apparent_temperature'] as num).toDouble(),
      humidity: (json['relative_humidity_2m'] as num).round(),
      isDay: (json['is_day'] as num) == 1,
      precipitation: (json['precipitation'] as num).toDouble(),
      weatherCode: (json['weather_code'] as num).round(),
      windSpeed: (json['wind_speed_10m'] as num).toDouble(),
    );
  }
}

class HourForecast {
  const HourForecast({
    required this.time,
    required this.temperature,
    required this.precipitationProbability,
  });

  final DateTime time;
  final double temperature;
  final int precipitationProbability;

  factory HourForecast.fromJson(
    DateTime time,
    double temperature,
    int precipitationProbability,
  ) {
    return HourForecast(
      time: time,
      temperature: temperature,
      precipitationProbability: precipitationProbability,
    );
  }
}

class DayForecast {
  const DayForecast({
    required this.date,
    required this.weatherCode,
    required this.maxTemperature,
    required this.minTemperature,
  });

  final DateTime date;
  final int weatherCode;
  final double maxTemperature;
  final double minTemperature;
}

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.current,
    required this.hourly,
    required this.daily,
  });

  final CurrentWeather current;
  final List<HourForecast> hourly;
  final List<DayForecast> daily;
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
