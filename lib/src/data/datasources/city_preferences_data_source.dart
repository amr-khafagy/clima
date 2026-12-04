import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/city_preferences_model.dart';

class CityPreferencesDataSource {
  CityPreferencesDataSource(this._preferences);
  final SharedPreferences _preferences;
  static const _favoritesKey = 'clima.favorite_cities';
  static const _selectedKey = 'clima.selected_city';
  static const _themeModeKey = 'clima.theme_mode';
  static const _temperatureUnitKey = 'clima.temperature_unit';

  Future<String?> getThemeMode() async => _preferences.getString(_themeModeKey);

  Future<void> saveThemeMode(String themeMode) async =>
      _preferences.setString(_themeModeKey, themeMode);

  Future<String?> getTemperatureUnit() async =>
      _preferences.getString(_temperatureUnitKey);

  Future<void> saveTemperatureUnit(String unit) async =>
      _preferences.setString(_temperatureUnitKey, unit);

  Future<CityPreferencesModel?> getSelectedCity() async {
    final value = _preferences.getString(_selectedKey);
    if (value == null) return null;
    try {
      return CityPreferencesModel.fromJson(jsonDecode(value));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSelectedCity(CityPreferencesModel city) async =>
      _preferences.setString(_selectedKey, jsonEncode(city.toJson()));

  Future<List<CityPreferencesModel>> getFavoriteCities() async =>
      (_preferences.getStringList(_favoritesKey) ?? [])
          .map((value) {
            try {
              return CityPreferencesModel.fromJson(jsonDecode(value));
            } catch (_) {
              return null;
            }
          })
          .whereType<CityPreferencesModel>()
          .toList(growable: false);

  Future<void> saveFavoriteCities(List<CityPreferencesModel> cities) async =>
      _preferences.setStringList(
        _favoritesKey,
        cities.map((city) => jsonEncode(city.toJson())).toList(),
      );
}
