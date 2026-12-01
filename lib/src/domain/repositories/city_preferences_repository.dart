import '../models/weather.dart';

enum AppThemeMode { light, dark }

abstract interface class CityPreferencesRepository {
  Future<City?> getSelectedCity();
  Future<void> saveSelectedCity(City city);
  Future<List<City>> getFavoriteCities();
  Future<void> saveFavoriteCities(List<City> cities);
  Future<AppThemeMode> getThemeMode();
  Future<void> saveThemeMode(AppThemeMode themeMode);
}
