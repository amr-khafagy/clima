import '../models/weather.dart';
import '../repositories/weather_repository.dart';

class GetWeather {
  const GetWeather(this._repository);
  final WeatherRepository _repository;
  Future<WeatherSnapshot> call(City city) => _repository.getWeather(city);
}

class SearchCities {
  const SearchCities(this._repository);
  final WeatherRepository _repository;
  Future<List<City>> call(String query) => _repository.searchCities(query);
}
