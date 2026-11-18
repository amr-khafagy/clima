import '../models/weather.dart';
import '../repositories/city_preferences_repository.dart';

class LoadCityPreferences {
  const LoadCityPreferences(this._repository);
  final CityPreferencesRepository _repository;
  Future<City?> get selectedCity => _repository.getSelectedCity();
  Future<List<City>> get favorites => _repository.getFavoriteCities();
}

class SaveSelectedCity {
  const SaveSelectedCity(this._repository);
  final CityPreferencesRepository _repository;
  Future<void> call(City city) => _repository.saveSelectedCity(city);
}

class SaveFavoriteCities {
  const SaveFavoriteCities(this._repository);
  final CityPreferencesRepository _repository;
  Future<void> call(List<City> cities) => _repository.saveFavoriteCities(cities);
}
