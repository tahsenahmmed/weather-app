class WeatherLocation {
  const WeatherLocation({
    required this.name,
    required this.country,
    required this.latitude,
    required this.longitude,
    this.admin1,
  });

  final String name;
  final String country;
  final String? admin1;
  final double latitude;
  final double longitude;

  String get subtitle => [admin1, country]
      .where((part) => part != null && part.isNotEmpty)
      .join(', ');
}
