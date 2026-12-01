import '../../domain/models/weather.dart';

/// One city returned by the Open-Meteo geocoding API.
class GeocodingCityModel {
  const GeocodingCityModel({
    required this.name,
    required this.country,
    required this.latitude,
    required this.longitude,
    this.admin1,
  });

  final String name;
  final String country;
  final double latitude;
  final double longitude;
  final String? admin1;

  factory GeocodingCityModel.fromJson(Object? json) {
    if (json is! Map || json.keys.any((key) => key is! String)) {
      throw const FormatException('Invalid city search result.');
    }
    final values = Map<String, dynamic>.from(json);
    final name = values['name'];
    final country = values['country'];
    final admin1 = values['admin1'];
    final latitude = values['latitude'];
    final longitude = values['longitude'];
    if (name is! String ||
        name.trim().isEmpty ||
        (country != null && country is! String) ||
        (admin1 != null && admin1 is! String) ||
        latitude is! num ||
        !latitude.isFinite ||
        longitude is! num ||
        !longitude.isFinite) {
      throw const FormatException('Invalid city search result.');
    }
    final lat = latitude.toDouble();
    final lon = longitude.toDouble();
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) {
      throw const FormatException('Invalid city coordinates.');
    }
    return GeocodingCityModel(
      name: name,
      country: country as String? ?? '',
      latitude: lat,
      longitude: lon,
      admin1: admin1 as String?,
    );
  }

  City toDomain() => City(
    name: name,
    country: country,
    latitude: latitude,
    longitude: longitude,
    admin1: admin1,
  );
}
