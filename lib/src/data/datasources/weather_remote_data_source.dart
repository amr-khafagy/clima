import 'package:dio/dio.dart';

import '../../domain/models/weather.dart';
import '../models/geocoding_city_model.dart';
import '../models/weather_response_model.dart';

class WeatherRemoteDataSource {
  WeatherRemoteDataSource({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 12),
              responseType: ResponseType.json,
            ),
          ),
      _ownsDio = dio == null {
    if (_ownsDio) {
      _dio.interceptors.add(_WeatherRetryInterceptor(_dio));
    }
  }

  final Dio _dio;
  final bool _ownsDio;

  /// Releases the HTTP client only when this data source created it.
  void close() {
    if (_ownsDio) _dio.close(force: true);
  }

  Future<List<GeocodingCityModel>> searchCities(String query) async {
    final response = await _dio.get<Object?>(
      'https://geocoding-api.open-meteo.com/v1/search',
      queryParameters: {
        'name': query,
        'count': 8,
        'language': 'en',
        'format': 'json',
      },
    );
    final body = _readResponseObject(response.data, 'search response');
    final rawResults = body['results'];
    if (rawResults == null) return const [];
    if (rawResults is! List || rawResults.length > 8) {
      _invalidResponse('search results');
    }
    return rawResults.map(GeocodingCityModel.fromJson).toList(growable: false);
  }

  Future<WeatherResponseModel> getWeather(City city) async {
    final response = await _dio.get<Object?>(
      'https://api.open-meteo.com/v1/forecast',
      queryParameters: {
        'latitude': city.latitude,
        'longitude': city.longitude,
        'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m',
        'hourly': 'temperature_2m,weather_code,precipitation_probability',
        'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
        'timezone': 'auto',
        'forecast_hours': 24,
        'forecast_days': 7,
      },
    );
    return WeatherResponseModel.fromJson(response.data);
  }

  Never _invalidResponse(String field) =>
      throw FormatException('Invalid or missing API field: $field.');
}

Map<String, dynamic> _readResponseObject(Object? value, String field) {
  if (value is! Map || value.keys.any((key) => key is! String)) {
    throw FormatException('Invalid or missing API field: $field.');
  }
  final object = Map<String, dynamic>.from(value);
  if (object.isEmpty) {
    throw FormatException('Invalid or missing API field: $field.');
  }
  return object;
}

/// Retries a weather GET once after a timeout or transient server failure.
/// Search requests are intentionally excluded because they are frequent and
/// become stale as the user types. Client errors, rate limits and cancellation
/// are not retried.
class _WeatherRetryInterceptor extends Interceptor {
  _WeatherRetryInterceptor(this._dio);

  static const _retryCountKey = 'clima.retryCount';
  static const _maximumRetries = 1;
  final Dio _dio;

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;
    final retryCount = request.extra[_retryCountKey] as int? ?? 0;
    final isWeatherGet =
        request.method.toUpperCase() == 'GET' &&
        request.uri.path.endsWith('/forecast');
    if (!isWeatherGet ||
        retryCount >= _maximumRetries ||
        request.cancelToken?.isCancelled == true ||
        !_isTransient(error)) {
      handler.next(error);
      return;
    }

    request.extra[_retryCountKey] = retryCount + 1;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (request.cancelToken?.isCancelled == true) {
        handler.next(error);
        return;
      }
      handler.resolve(await _dio.fetch<dynamic>(request));
    } on DioException catch (retryError) {
      handler.next(retryError);
    } catch (_) {
      handler.next(error);
    }
  }

  bool _isTransient(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return true;
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        return status == 502 || status == 503 || status == 504;
      case DioExceptionType.unknown:
        return false;
      case DioExceptionType.connectionError:
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.transformTimeout:
        return false;
    }
  }
}
