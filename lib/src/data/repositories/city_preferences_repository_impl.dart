import '../../domain/models/weather.dart';
import '../../domain/repositories/city_preferences_repository.dart';
import '../datasources/city_preferences_data_source.dart';

class CityPreferencesRepositoryImpl implements CityPreferencesRepository {
  const CityPreferencesRepositoryImpl(this._dataSource);
  final CityPreferencesDataSource _dataSource;
  @override
  Future<City?> getSelectedCity() => _dataSource.getSelectedCity();
  @override
  Future<void> saveSelectedCity(City city) => _dataSource.saveSelectedCity(city);
  @override
  Future<List<City>> getFavoriteCities() => _dataSource.getFavoriteCities();
  @override
  Future<void> saveFavoriteCities(List<City> cities) => _dataSource.saveFavoriteCities(cities);
}
