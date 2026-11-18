import 'package:flutter/foundation.dart';

import '../domain/models/weather.dart';
import '../domain/usecases/city_preferences_use_cases.dart';
import '../domain/usecases/weather_use_cases.dart';

class WeatherController extends ChangeNotifier {
  WeatherController({
    required this._getWeather,
    required this._searchCities,
    required this._loadPreferences,
    required this._saveSelectedCity,
    required this._saveFavoriteCities,
  });

  final GetWeather _getWeather;
  final SearchCities _searchCities;
  final LoadCityPreferences _loadPreferences;
  final SaveSelectedCity _saveSelectedCity;
  final SaveFavoriteCities _saveFavoriteCities;

  City selectedCity = const City(
    name: 'Cairo',
    country: 'Egypt',
    latitude: 30.0444,
    longitude: 31.2357,
  );
  WeatherSnapshot? weather;
  List<City> favorites = [];
  List<City> searchResults = [];
  bool loading = false;
  bool searching = false;
  String? error;
  String? searchError;
  int _searchSequence = 0;

  Future<void> initialize() async {
    selectedCity = await _loadPreferences.selectedCity ?? selectedCity;
    favorites = await _loadPreferences.favorites;
    await refresh();
  }

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      weather = await _getWeather(selectedCity);
    } catch (exception) {
      error = exception.toString().replaceFirst('Exception: ', '');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> search(String query) async {
    final sequence = ++_searchSequence;
    if (query.trim().length < 2) {
      searchResults = [];
      searchError = null;
      notifyListeners();
      return;
    }
    searching = true;
    searchError = null;
    notifyListeners();
    try {
      final results = await _searchCities(query.trim());
      if (sequence != _searchSequence) return;
      searchResults = results;
      if (searchResults.isEmpty) {
        searchError = 'No cities found. Try another spelling.';
      }
    } catch (exception) {
      if (sequence != _searchSequence) return;
      searchResults = [];
      searchError = exception.toString().replaceFirst('Exception: ', '');
    } finally {
      searching = false;
      notifyListeners();
    }
  }

  Future<void> selectCity(City city) async {
    selectedCity = city;
    weather = null;
    await _saveSelectedCity(city);
    await refresh();
  }

  bool isFavorite(City city) => favorites.any((item) => _sameCity(item, city));

  Future<void> toggleFavorite(City city) async {
    if (isFavorite(city)) {
      favorites.removeWhere((item) => _sameCity(item, city));
    } else {
      favorites.add(city);
    }
    await _saveFavoriteCities(favorites);
    notifyListeners();
  }

  bool _sameCity(City a, City b) =>
      a.latitude == b.latitude && a.longitude == b.longitude;
}
