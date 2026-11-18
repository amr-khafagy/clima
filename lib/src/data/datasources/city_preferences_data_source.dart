import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/weather.dart';

class CityPreferencesDataSource {
  CityPreferencesDataSource(this._preferences);
  final SharedPreferences _preferences;
  static const _favoritesKey = 'clima.favorite_cities';
  static const _selectedKey = 'clima.selected_city';

  Future<City?> getSelectedCity() async {
    final value = _preferences.getString(_selectedKey);
    if (value == null) return null;
    try { return City.fromJson(jsonDecode(value) as Map<String, dynamic>); } catch (_) { return null; }
  }
  Future<void> saveSelectedCity(City city) async => _preferences.setString(_selectedKey, jsonEncode(city.toJson()));
  Future<List<City>> getFavoriteCities() async => (_preferences.getStringList(_favoritesKey) ?? [])
      .map((value) { try { return City.fromJson(jsonDecode(value) as Map<String, dynamic>); } catch (_) { return null; } })
      .whereType<City>().toList();
  Future<void> saveFavoriteCities(List<City> cities) async => _preferences.setStringList(_favoritesKey, cities.map((city) => jsonEncode(city.toJson())).toList());
}
