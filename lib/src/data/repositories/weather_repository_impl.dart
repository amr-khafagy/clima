import '../../domain/models/weather.dart';
import '../../domain/repositories/weather_repository.dart';
import '../data_failure_mapper.dart';
import '../datasources/weather_remote_data_source.dart';

class WeatherRepositoryImpl implements WeatherRepository {
  const WeatherRepositoryImpl(this._remote);
  final WeatherRemoteDataSource _remote;

  @override
  Future<List<City>> searchCities(String query) => DataFailureMapper.guarded(
    () async =>
        (await _remote.searchCities(query))
            .map((model) => model.toDomain())
            .toList(growable: false),
  );

  @override
  Future<WeatherSnapshot> getWeather(City city) => DataFailureMapper.guarded(
    () async => (await _remote.getWeather(city)).toDomain(city),
  );
}
