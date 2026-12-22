import 'package:dio/dio.dart';

import 'weather_location.dart';

class GeocodingService {
  GeocodingService([Dio? dio])
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://geocoding-api.open-meteo.com/v1',
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 10),
              ),
            );

  final Dio _dio;

  Future<List<WeatherLocation>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    final response = await _dio.get<Map<String, dynamic>>(
      '/search',
      queryParameters: {
        'name': trimmed,
        'count': 8,
        'language': 'en',
        'format': 'json',
      },
    );

    final results = response.data?['results'] as List<dynamic>? ?? const [];
    return results.map((item) {
      final city = Map<String, dynamic>.from(item as Map);
      return WeatherLocation(
        name: city['name'] as String,
        country: city['country'] as String? ?? '',
        admin1: city['admin1'] as String?,
        latitude: (city['latitude'] as num).toDouble(),
        longitude: (city['longitude'] as num).toDouble(),
      );
    }).toList();
  }
}
