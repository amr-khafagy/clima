import '../models/weather.dart';

enum AppThemeMode { light, dark }

enum TemperatureUnit {
  celsius,
  fahrenheit;

  double fromCelsius(double value) =>
      this == TemperatureUnit.celsius ? value : value * 9 / 5 + 32;

  String get symbol => this == TemperatureUnit.celsius ? '°C' : '°F';
}

abstract interface class CityPreferencesRepository {
  Future<City?> getSelectedCity();
  Future<void> saveSelectedCity(City city);
  Future<List<City>> getFavoriteCities();
  Future<void> saveFavoriteCities(List<City> cities);
  Future<AppThemeMode> getThemeMode();
  Future<void> saveThemeMode(AppThemeMode themeMode);
  Future<TemperatureUnit> getTemperatureUnit();
  Future<void> saveTemperatureUnit(TemperatureUnit unit);
}
