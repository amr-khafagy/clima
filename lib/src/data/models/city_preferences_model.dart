import '../../domain/models/weather.dart';

/// JSON representation of a city stored in local preferences.
class CityPreferencesModel {
  const CityPreferencesModel({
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

  factory CityPreferencesModel.fromJson(Object? json) {
    if (json is! Map || json.keys.any((key) => key is! String)) {
      throw const FormatException('Invalid saved city.');
    }
    final values = Map<String, dynamic>.from(json);
    final name = values['name'];
    final country = values['country'];
    final latitude = values['latitude'];
    final longitude = values['longitude'];
    final admin1 = values['admin1'];
    if (name is! String ||
        name.trim().isEmpty ||
        (country != null && country is! String) ||
        latitude is! num ||
        !latitude.isFinite ||
        longitude is! num ||
        !longitude.isFinite ||
        (admin1 != null && admin1 is! String)) {
      throw const FormatException('Invalid saved city.');
    }
    return CityPreferencesModel(
      name: name,
      country: country as String? ?? '',
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      admin1: admin1 as String?,
    );
  }

  factory CityPreferencesModel.fromDomain(City city) => CityPreferencesModel(
    name: city.name,
    country: city.country,
    latitude: city.latitude,
    longitude: city.longitude,
    admin1: city.admin1,
  );

  City toDomain() => City(
    name: name,
    country: country,
    latitude: latitude,
    longitude: longitude,
    admin1: admin1,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'country': country,
    'latitude': latitude,
    'longitude': longitude,
    'admin1': admin1,
  };
}
