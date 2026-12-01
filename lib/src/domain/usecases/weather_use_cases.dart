import '../models/weather.dart';
import '../repositories/weather_repository.dart';

class SearchCities {
  const SearchCities(this._repository);
  final WeatherRepository _repository;

  Future<List<City>> call(String query) {
    final normalizedQuery = query.trim();
    if (normalizedQuery.length < 2) return Future.value(const []);
    return _repository.searchCities(normalizedQuery);
  }
}
