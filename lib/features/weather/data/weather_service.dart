import 'package:dio/dio.dart';

import 'weather_models.dart';

const _currentVariables = 'temperature_2m,relative_humidity_2m,dew_point_2m,apparent_temperature,uv_index,is_day,precipitation,rain,showers,snowfall,weather_code,cloud_cover,pressure_msl,surface_pressure,wind_speed_10m,wind_direction_10m,wind_gusts_10m';
const _hourlyVariables = 'temperature_2m,relative_humidity_2m,dew_point_2m,apparent_temperature,precipitation_probability,precipitation,rain,showers,snowfall,snow_depth,weather_code,pressure_msl,surface_pressure,cloud_cover,cloud_cover_low,cloud_cover_mid,cloud_cover_high,visibility,evapotranspiration,et0_fao_evapotranspiration,vapour_pressure_deficit,wind_speed_10m,wind_speed_80m,wind_speed_120m,wind_speed_180m,wind_direction_10m,wind_direction_80m,wind_direction_120m,wind_direction_180m,wind_gusts_10m,temperature_80m,temperature_120m,temperature_180m,soil_temperature_0cm,soil_temperature_6cm,soil_temperature_18cm,soil_temperature_54cm,soil_moisture_0_to_1cm,soil_moisture_1_to_3cm,soil_moisture_3_to_9cm,soil_moisture_9_to_27cm,soil_moisture_27_to_81cm,uv_index,uv_index_clear_sky,is_day,sunshine_duration,wet_bulb_temperature_2m,total_column_integrated_water_vapour,cape,lifted_index,convective_inhibition,freezing_level_height,boundary_layer_height,shortwave_radiation,direct_radiation,diffuse_radiation,direct_normal_irradiance,terrestrial_radiation,shortwave_radiation_instant,direct_radiation_instant,diffuse_radiation_instant,direct_normal_irradiance_instant,terrestrial_radiation_instant';
const _dailyVariables = 'weather_code,temperature_2m_max,temperature_2m_min,temperature_2m_mean,apparent_temperature_max,apparent_temperature_min,apparent_temperature_mean,sunrise,sunset,daylight_duration,sunshine_duration,moonrise,moonset,moon_phase,uv_index_max,uv_index_clear_sky_max,precipitation_sum,rain_sum,showers_sum,snowfall_sum,precipitation_hours,precipitation_probability_max,wind_speed_10m_max,wind_gusts_10m_max,wind_direction_10m_dominant,shortwave_radiation_sum,et0_fao_evapotranspiration,cloud_cover_mean,cloud_cover_max,cloud_cover_min,dew_point_2m_mean,dew_point_2m_max,dew_point_2m_min,relative_humidity_2m_mean,relative_humidity_2m_max,relative_humidity_2m_min,pressure_msl_mean,surface_pressure_mean,visibility_mean';
const _airVariables = 'pm10,pm2_5,carbon_monoxide,carbon_dioxide,nitrogen_dioxide,sulphur_dioxide,ozone,aerosol_optical_depth,dust,uv_index,uv_index_clear_sky,ammonia,methane,alder_pollen,birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen,european_aqi,european_aqi_pm2_5,european_aqi_pm10,european_aqi_nitrogen_dioxide,european_aqi_ozone,european_aqi_sulphur_dioxide,us_aqi,us_aqi_pm2_5,us_aqi_pm10,us_aqi_nitrogen_dioxide,us_aqi_ozone,us_aqi_sulphur_dioxide,us_aqi_carbon_monoxide';

Map<String, double?> _numericValues(Map<String, dynamic> data, int index) {
  final values = <String, double?>{};
  for (final entry in data.entries) {
    if (entry.key == 'time' || entry.value is! List) continue;
    final list = entry.value as List;
    if (index < list.length && list[index] is num) {
      values[entry.key] = (list[index] as num).toDouble();
    }
  }
  return values;
}

class WeatherService {
  WeatherService([Dio? dio])
      : _dio = dio ?? Dio(
          BaseOptions(
            baseUrl: 'https://api.open-meteo.com/v1',
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
          ),
        );

  final Dio _dio;

  Future<WeatherSnapshot> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/forecast',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'current': _currentVariables,
        'hourly': _hourlyVariables,
        'daily': _dailyVariables,
        'forecast_days': 7,
        'timezone': 'auto',
        'temperature_unit': 'celsius',
        'wind_speed_unit': 'kmh',
        'precipitation_unit': 'mm',
      },
    );

    final data = response.data;
    if (data == null) {
      throw const FormatException('The weather provider returned no data.');
    }

    final current = CurrentWeather.fromJson(
      Map<String, dynamic>.from(data['current'] as Map),
    );
    final hourlyData = Map<String, dynamic>.from(
      data['hourly'] as Map,
    );
    // Use the API's location-local current timestamp, not device midnight.
    final hourly = buildHourlyForecast(hourlyData, current.time);

    final dailyData = Map<String, dynamic>.from(data['daily'] as Map);
    final dailyTimes = (dailyData['time'] as List).cast<String>();
    final daily = <DayForecast>[];
    for (var i = 0; i < dailyTimes.length; i++) {
      final values = _numericValues(dailyData, i);
      daily.add(
        DayForecast(
          date: DateTime.parse(dailyTimes[i]),
          values: values,
          weatherCode: (values['weather_code'] ?? 0).round(),
          sunrise: (dailyData['sunrise'] as List?)?[i] as String?,
          sunset: (dailyData['sunset'] as List?)?[i] as String?,
        ),
      );
    }

    AirQuality? airQuality;
    try {
      final airResponse = await _dio.get<Map<String, dynamic>>(
        'https://air-quality-api.open-meteo.com/v1/air-quality',
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'current': 'pm10,pm2_5,carbon_monoxide,carbon_dioxide,nitrogen_dioxide,sulphur_dioxide,ozone,aerosol_optical_depth,dust,uv_index,uv_index_clear_sky,ammonia,methane,alder_pollen,birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen,european_aqi,european_aqi_pm2_5,european_aqi_pm10,european_aqi_nitrogen_dioxide,european_aqi_ozone,european_aqi_sulphur_dioxide,us_aqi,us_aqi_pm2_5,us_aqi_pm10,us_aqi_nitrogen_dioxide,us_aqi_ozone,us_aqi_sulphur_dioxide,us_aqi_carbon_monoxide',
          'hourly': _airVariables,
          'timezone': 'auto',
          'forecast_days': 5,
        },
      );
      final airData = airResponse.data;
      if (airData != null && airData['current'] is Map) {
        final airHourlyData = Map<String, dynamic>.from(airData['hourly'] as Map);
        final airTimes = (airHourlyData['time'] as List).cast<String>();
        final airHourly = <AirQualityHour>[];
        for (var i = 0; i < airTimes.length; i++) {
          airHourly.add(
            AirQualityHour(
              time: DateTime.parse(airTimes[i]),
              values: _numericValues(airHourlyData, i),
            ),
          );
        }
        airQuality = AirQuality.fromJson(
          Map<String, dynamic>.from(airData['current'] as Map),
          hourly: airHourly,
        );
      }
    } on DioException {
      // Weather remains usable if the separate air-quality service is unavailable.
    }

    return WeatherSnapshot(
      current: current,
      hourly: hourly,
      daily: daily,
      airQuality: airQuality,
      timezone: data['timezone'] as String? ?? 'Local time',
    );
  }
}
