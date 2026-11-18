import '../models/weather.dart';

abstract interface class CityPreferencesRepository {
  Future<City?> getSelectedCity();
  Future<void> saveSelectedCity(City city);
  Future<List<City>> getFavoriteCities();
  Future<void> saveFavoriteCities(List<City> cities);
}
