import '../../domain/models/weather.dart';
import '../../domain/repositories/city_preferences_repository.dart';
import '../data_failure_mapper.dart';
import '../datasources/city_preferences_data_source.dart';
import '../models/city_preferences_model.dart';

class CityPreferencesRepositoryImpl implements CityPreferencesRepository {
  const CityPreferencesRepositoryImpl(this._dataSource);
  final CityPreferencesDataSource _dataSource;

  @override
  Future<City?> getSelectedCity() => DataFailureMapper.guarded(
    () async => (await _dataSource.getSelectedCity())?.toDomain(),
  );

  @override
  Future<void> saveSelectedCity(City city) => DataFailureMapper.guarded(
    () => _dataSource.saveSelectedCity(CityPreferencesModel.fromDomain(city)),
  );

  @override
  Future<List<City>> getFavoriteCities() => DataFailureMapper.guarded(
    () async => (await _dataSource.getFavoriteCities())
        .map((model) => model.toDomain())
        .toList(growable: false),
  );

  @override
  Future<void> saveFavoriteCities(List<City> cities) =>
      DataFailureMapper.guarded(
        () => _dataSource.saveFavoriteCities(
          cities.map(CityPreferencesModel.fromDomain).toList(growable: false),
        ),
      );

  @override
  Future<AppThemeMode> getThemeMode() => DataFailureMapper.guarded(() async {
    final value = await _dataSource.getThemeMode();
    return switch (value) {
      'dark' => AppThemeMode.dark,
      _ => AppThemeMode.light,
    };
  });

  @override
  Future<void> saveThemeMode(AppThemeMode themeMode) =>
      DataFailureMapper.guarded(
        () => _dataSource.saveThemeMode(themeMode.name),
      );

  @override
  Future<TemperatureUnit> getTemperatureUnit() =>
      DataFailureMapper.guarded(() async {
        final value = await _dataSource.getTemperatureUnit();
        return switch (value) {
          'fahrenheit' => TemperatureUnit.fahrenheit,
          _ => TemperatureUnit.celsius,
        };
      });

  @override
  Future<void> saveTemperatureUnit(TemperatureUnit unit) =>
      DataFailureMapper.guarded(
        () => _dataSource.saveTemperatureUnit(unit.name),
      );
}
