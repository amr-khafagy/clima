import 'package:dio/dio.dart';

import '../../domain/models/weather.dart';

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

  Future<List<City>> searchCities(String query) async {
    final response = await _dio.get<Object?>(
      'https://geocoding-api.open-meteo.com/v1/search',
      queryParameters: {
        'name': query,
        'count': 8,
        'language': 'en',
        'format': 'json',
      },
    );
    final body = _readObject(response.data, 'search response');
    if (body.isEmpty) _invalidResponse('search response');
    final rawResults = body['results'];
    if (rawResults == null) return const [];
    if (rawResults is! List) _invalidResponse('search results');
    if (rawResults.length > 8) _invalidResponse('search results');

    return List<City>.generate(rawResults.length, (index) {
      final cityData = _readObject(rawResults[index], 'search result');
      final name = _readString(cityData['name'], 'city name');
      final latitude = _readNumber(cityData['latitude'], 'latitude');
      final longitude = _readNumber(cityData['longitude'], 'longitude');
      if (latitude < -90 || latitude > 90 ||
          longitude < -180 || longitude > 180) {
        _invalidResponse('city coordinates');
      }
      return City(
        name: name,
        country: _readOptionalString(cityData['country'], 'country') ?? '',
        latitude: latitude,
        longitude: longitude,
        admin1: _readOptionalString(cityData['admin1'], 'admin1'),
      );
    }, growable: false);
  }

  Future<WeatherSnapshot> getWeather(City city) async {
    final response = await _dio.get<Object?>(
      'https://api.open-meteo.com/v1/forecast',
      queryParameters: {
        'latitude': city.latitude,
        'longitude': city.longitude,
        'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m',
        'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
        'timezone': 'auto',
        'forecast_days': 7,
      },
    );
    final body = _readObject(response.data, 'weather response');
    final current = _readObject(body['current'], 'current weather');
    final daily = _readObject(body['daily'], 'daily forecast');

    final dates = _readList(daily['time'], 'forecast dates');
    final codes = _readList(daily['weather_code'], 'forecast codes');
    final highs = _readList(daily['temperature_2m_max'], 'forecast highs');
    final lows = _readList(daily['temperature_2m_min'], 'forecast lows');
    final rain = _readList(
      daily['precipitation_probability_max'],
      'precipitation probabilities',
    );
    if (dates.isEmpty ||
        dates.length > 7 ||
        codes.length != dates.length ||
        highs.length != dates.length ||
        lows.length != dates.length ||
        rain.length != dates.length) {
      _invalidResponse('forecast arrays');
    }

    return WeatherSnapshot(
      city: city,
      temperature: _readNumber(current['temperature_2m'], 'temperature'),
      feelsLike: _readNumber(current['apparent_temperature'], 'feels-like temperature'),
      humidity: _readBoundedInt(
        current['relative_humidity_2m'],
        'humidity',
        min: 0,
        max: 100,
      ),
      windSpeed: _readNonNegativeNumber(current['wind_speed_10m'], 'wind speed'),
      code: _readBoundedInt(
        current['weather_code'],
        'weather code',
        min: 0,
        max: 99,
      ),
      updatedAt: _readDateTime(current['time'], 'observation time'),
      forecast: List<ForecastDay>.generate(
        dates.length,
        (i) {
          final max = _readNumber(highs[i], 'daily high');
          final min = _readNumber(lows[i], 'daily low');
          if (max < min) _invalidResponse('daily temperatures');
          return ForecastDay(
            date: _readDateTime(dates[i], 'forecast date'),
            code: _readBoundedInt(
              codes[i],
              'forecast weather code',
              min: 0,
              max: 99,
            ),
            max: max,
            min: min,
            precipitation: _readBoundedInt(
              rain[i],
              'precipitation probability',
              min: 0,
              max: 100,
            ),
          );
        },
        growable: false,
      ),
    );
  }

  Map<String, dynamic> _readObject(Object? value, String field) {
    if (value is! Map) _invalidResponse(field);
    if (value.keys.any((key) => key is! String)) _invalidResponse(field);
    return Map<String, dynamic>.from(value);
  }

  List<Object?> _readList(Object? value, String field) {
    if (value is! List) _invalidResponse(field);
    return List<Object?>.from(value);
  }

  String _readString(Object? value, String field) {
    if (value is! String || value.trim().isEmpty) _invalidResponse(field);
    return value;
  }

  String? _readOptionalString(Object? value, String field) {
    if (value == null) return null;
    if (value is! String) _invalidResponse(field);
    return value;
  }

  double _readNumber(Object? value, String field) {
    if (value is! num || !value.isFinite) _invalidResponse(field);
    return value.toDouble();
  }

  double _readNonNegativeNumber(Object? value, String field) {
    final number = _readNumber(value, field);
    if (number < 0) _invalidResponse(field);
    return number;
  }

  int _readInt(Object? value, String field) {
    final number = _readNumber(value, field);
    if (number != number.roundToDouble()) _invalidResponse(field);
    return number.toInt();
  }

  int _readBoundedInt(
    Object? value,
    String field, {
    required int min,
    required int max,
  }) {
    final number = _readInt(value, field);
    if (number < min || number > max) _invalidResponse(field);
    return number;
  }

  DateTime _readDateTime(Object? value, String field) {
    final text = _readString(value, field);
    try {
      return DateTime.parse(text);
    } on FormatException {
      _invalidResponse(field);
    }
  }

  Never _invalidResponse(String field) =>
      throw FormatException('Invalid or missing API field: $field.');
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
