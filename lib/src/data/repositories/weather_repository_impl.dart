import '../../domain/models/weather.dart';
import '../../domain/repositories/weather_repository.dart';
import '../datasources/weather_remote_data_source.dart';

class WeatherRepositoryImpl implements WeatherRepository {
  const WeatherRepositoryImpl(this._remote);
  final WeatherRemoteDataSource _remote;
  @override
  Future<List<City>> searchCities(String query) => _remote.searchCities(query);
  @override
  Future<WeatherSnapshot> getWeather(City city) => _remote.getWeather(city);
}
