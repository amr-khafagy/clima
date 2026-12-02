import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/weather.dart';

/// Stores the most recent valid forecast independently for each coordinate.
class WeatherCacheDataSource {
  WeatherCacheDataSource(this._preferences);

  final SharedPreferences _preferences;
  static const _keyPrefix = 'clima.cached_weather.';

  String _key(City city) =>
      '$_keyPrefix${city.latitude.toStringAsFixed(4)}_${city.longitude.toStringAsFixed(4)}';

  Future<void> save(WeatherSnapshot snapshot) async {
    await _preferences.setString(
      _key(snapshot.city),
      jsonEncode({
        'city': {
          'name': snapshot.city.name,
          'country': snapshot.city.country,
          'latitude': snapshot.city.latitude,
          'longitude': snapshot.city.longitude,
          'admin1': snapshot.city.admin1,
        },
        'temperature': snapshot.temperature,
        'feelsLike': snapshot.feelsLike,
        'humidity': snapshot.humidity,
        'windSpeed': snapshot.windSpeed,
        'code': snapshot.code,
        'updatedAt': snapshot.updatedAt.toIso8601String(),
        'forecast': snapshot.forecast
            .map(
              (day) => {
                'date': day.date.toIso8601String(),
                'code': day.code,
                'max': day.max,
                'min': day.min,
                'precipitation': day.precipitation,
              },
            )
            .toList(growable: false),
        'hourlyForecast': snapshot.hourlyForecast
            .map(
              (hour) => {
                'time': hour.time.toIso8601String(),
                'temperature': hour.temperature,
                'code': hour.code,
                'precipitationProbability': hour.precipitationProbability,
              },
            )
            .toList(growable: false),
      }),
    );
  }

  Future<WeatherSnapshot?> get(City city) async {
    final encoded = _preferences.getString(_key(city));
    if (encoded == null) return null;
    try {
      final json = jsonDecode(encoded);
      if (json is! Map<String, dynamic>) return null;
      final rawCity = json['city'];
      final rawForecast = json['forecast'];
      final rawHourly = json['hourlyForecast'] ?? const [];
      if (rawCity is! Map<String, dynamic> ||
          rawForecast is! List ||
          rawHourly is! List) {
        return null;
      }
      final cachedCity = City(
        name: _requiredString(rawCity, 'name'),
        country: _requiredString(rawCity, 'country'),
        latitude: _requiredDouble(rawCity, 'latitude'),
        longitude: _requiredDouble(rawCity, 'longitude'),
        admin1: rawCity['admin1'] as String?,
      );
      final forecast = rawForecast
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Invalid cached forecast item.');
            }
            return ForecastDay(
              date: DateTime.parse(_requiredString(item, 'date')),
              code: _requiredInt(item, 'code'),
              max: _requiredDouble(item, 'max'),
              min: _requiredDouble(item, 'min'),
              precipitation: _requiredInt(item, 'precipitation'),
            );
          })
          .toList(growable: false);
      if (forecast.isEmpty) return null;
      final hourlyForecast = rawHourly
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Invalid cached hourly item.');
            }
            return HourlyForecast(
              time: DateTime.parse(_requiredString(item, 'time')),
              temperature: _requiredDouble(item, 'temperature'),
              code: _requiredInt(item, 'code'),
              precipitationProbability: _requiredInt(
                item,
                'precipitationProbability',
              ),
            );
          })
          .toList(growable: false);
      return WeatherSnapshot(
        city: cachedCity,
        temperature: _requiredDouble(json, 'temperature'),
        feelsLike: _requiredDouble(json, 'feelsLike'),
        humidity: _requiredInt(json, 'humidity'),
        windSpeed: _requiredDouble(json, 'windSpeed'),
        code: _requiredInt(json, 'code'),
        updatedAt: DateTime.parse(_requiredString(json, 'updatedAt')),
        forecast: forecast,
        hourlyForecast: hourlyForecast,
        isStale: true,
      );
    } catch (_) {
      return null;
    }
  }
}

String _requiredString(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('Invalid cached field: $key.');
  }
  return value;
}

double _requiredDouble(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value is! num || !value.isFinite) {
    throw FormatException('Invalid cached field: $key.');
  }
  return value.toDouble();
}

int _requiredInt(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value is! num || !value.isFinite) {
    throw FormatException('Invalid cached field: $key.');
  }
  return value.toInt();
}
