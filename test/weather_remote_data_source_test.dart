import 'package:clima/src/data/datasources/weather_remote_data_source.dart';
import 'package:clima/src/domain/models/weather.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WeatherRemoteDataSource', () {
    late Dio dio;
    late WeatherRemoteDataSource dataSource;

    tearDown(() => dio.close(force: true));

    test('parses a successful weather API response', () async {
      dio = _dioReturning(_validWeatherResponse);
      dataSource = WeatherRemoteDataSource(dio: dio);

      final result = await dataSource.getWeather(_cairo);

      expect(result.temperature, 24.5);
      expect(result.feelsLike, 25.1);
      expect(result.humidity, 42);
      expect(result.windSpeed, 13.2);
      expect(result.code, 1);
      expect(result.updatedAt, DateTime(2026, 11, 30, 12));
      expect(result.forecast, hasLength(2));
      expect(result.forecast.first.max, 27);
      expect(result.forecast.first.min, 18);
      expect(result.forecast.last.precipitation, 35);
      expect(result.hourlyForecast, hasLength(3));
      expect(result.hourlyForecast.first.time, DateTime(2026, 11, 30, 12));
      expect(result.hourlyForecast.first.temperature, 24.5);
      expect(result.hourlyForecast.last.precipitationProbability, 30);
    });

    test('parses a successful city search response', () async {
      dio = _dioReturning({
        'results': [
          {
            'name': 'London',
            'country': 'United Kingdom',
            'admin1': 'England',
            'latitude': 51.5072,
            'longitude': -0.1276,
          },
        ],
      });
      dataSource = WeatherRemoteDataSource(dio: dio);

      final cities = await dataSource.searchCities('London');

      expect(cities, hasLength(1));
      expect(cities.single.name, 'London');
      expect(cities.single.country, 'United Kingdom');
      expect(cities.single.admin1, 'England');
      expect(cities.single.latitude, 51.5072);
      expect(cities.single.longitude, -0.1276);
    });

    test('propagates an API error response as DioException', () async {
      dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.badResponse,
              response: Response<Object?>(
                requestOptions: options,
                statusCode: 503,
                data: {'error': 'temporarily unavailable'},
              ),
            ),
          ),
        ),
      );
      dataSource = WeatherRemoteDataSource(dio: dio);

      await expectLater(
        dataSource.getWeather(_cairo),
        throwsA(
          isA<DioException>().having(
            (error) => error.response?.statusCode,
            'status code',
            503,
          ),
        ),
      );
    });

    test('rejects an empty weather response', () async {
      dio = _dioReturning(<String, Object?>{});
      dataSource = WeatherRemoteDataSource(dio: dio);

      await expectLater(dataSource.getWeather(_cairo), throwsFormatException);
    });

    test('rejects missing or malformed weather fields', () async {
      dio = _dioReturning({
        'current': {'time': 'not a date'},
        'daily': {
          'time': ['2026-11-30'],
          'weather_code': [1],
          'temperature_2m_max': [20],
          'temperature_2m_min': [10],
          'precipitation_probability_max': [0],
        },
      });
      dataSource = WeatherRemoteDataSource(dio: dio);

      await expectLater(dataSource.getWeather(_cairo), throwsFormatException);
    });

    test('rejects an empty or malformed city search response', () async {
      dio = _dioReturning({'results': 'not-a-list'});
      dataSource = WeatherRemoteDataSource(dio: dio);

      await expectLater(
        dataSource.searchCities('London'),
        throwsFormatException,
      );

      dio.close(force: true);
      dio = _dioReturning(<String, Object?>{});
      dataSource = WeatherRemoteDataSource(dio: dio);
      await expectLater(
        dataSource.searchCities('London'),
        throwsFormatException,
      );
    });

    test('rejects missing or mismatched hourly forecast arrays', () async {
      dio = _dioReturning({
        ..._validWeatherResponse,
        'hourly': {
          'time': ['2026-11-30T12:00', '2026-11-30T13:00'],
          'temperature_2m': [24.5],
          'weather_code': [1, 2],
          'precipitation_probability': [0, 10],
        },
      });
      dataSource = WeatherRemoteDataSource(dio: dio);

      await expectLater(dataSource.getWeather(_cairo), throwsFormatException);
    });
  });
}

Dio _dioReturning(Object? responseBody) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) => handler.resolve(
        Response<Object?>(requestOptions: options, data: responseBody),
      ),
    ),
  );
  return dio;
}

const _cairo = City(
  name: 'Cairo',
  country: 'Egypt',
  latitude: 30.0444,
  longitude: 31.2357,
);

final _validWeatherResponse = <String, Object?>{
  'current': {
    'time': '2026-11-30T12:00',
    'temperature_2m': 24.5,
    'relative_humidity_2m': 42,
    'apparent_temperature': 25.1,
    'weather_code': 1,
    'wind_speed_10m': 13.2,
  },
  'daily': {
    'time': ['2026-11-30', '2026-12-01'],
    'weather_code': [1, 61],
    'temperature_2m_max': [27.0, 23.5],
    'temperature_2m_min': [18.0, 16.5],
    'precipitation_probability_max': [0, 35],
  },
  'hourly': {
    'time': ['2026-11-30T12:00', '2026-11-30T13:00', '2026-11-30T14:00'],
    'temperature_2m': [24.5, 25.0, 24.0],
    'weather_code': [1, 2, 61],
    'precipitation_probability': [0, 10, 30],
  },
};
