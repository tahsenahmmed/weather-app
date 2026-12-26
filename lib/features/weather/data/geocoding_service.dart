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

  Future<WeatherLocation> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    final response = await Dio(
      BaseOptions(
        baseUrl: 'https://nominatim.openstreetmap.org',
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: const {'User-Agent': 'PasosWeather/1.0'},
      ),
    ).get<Map<String, dynamic>>(
      '/reverse',
      queryParameters: {
        'format': 'jsonv2',
        'lat': latitude,
        'lon': longitude,
        'zoom': 10,
        'addressdetails': 1,
      },
    );

    final address = Map<String, dynamic>.from(
      response.data?['address'] as Map? ?? const {},
    );
    final candidates = [
      address['city'],
      address['town'],
      address['village'],
      address['municipality'],
      address['suburb'],
      address['county'],
    ];
    final name = candidates.whereType<String>().firstWhere(
      (value) => value.isNotEmpty,
      orElse: () => 'Current area',
    );
    return WeatherLocation(
      name: name ?? 'Current area',
      country: address['country'] as String? ?? '',
      admin1: address['state'] as String?,
      latitude: latitude,
      longitude: longitude,
    );
  }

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
