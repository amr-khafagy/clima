import '../models/weather.dart';

abstract interface class WeatherRepository {
  Future<List<City>> searchCities(String query);
  Future<WeatherSnapshot> getWeather(City city);
}
