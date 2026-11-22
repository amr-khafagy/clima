import 'package:clima/src/domain/models/weather.dart';

class WeatherState {
  const WeatherState({
    this.selectedCity = const City(name: 'Cairo', country: 'Egypt', latitude: 30.0444, longitude: 31.2357),
    this.weather,
    this.favorites = const [],
    this.searchResults = const [],
    this.loading = false,
    this.searching = false,
    this.error,
    this.searchError,
  });

  final City selectedCity;
  final WeatherSnapshot? weather;
  final List<City> favorites;
  final List<City> searchResults;
  final bool loading;
  final bool searching;
  final String? error;
  final String? searchError;

  WeatherState copyWith({City? selectedCity, WeatherSnapshot? weather,
    bool clearWeather = false, List<City>? favorites, List<City>? searchResults,
    bool? loading, bool? searching, String? error, bool clearError = false,
    String? searchError, bool clearSearchError = false}) => WeatherState(
      selectedCity: selectedCity ?? this.selectedCity,
      weather: clearWeather ? null : weather ?? this.weather,
      favorites: favorites ?? this.favorites,
      searchResults: searchResults ?? this.searchResults,
      loading: loading ?? this.loading,
      searching: searching ?? this.searching,
      error: clearError ? null : error ?? this.error,
      searchError: clearSearchError ? null : searchError ?? this.searchError,
    );
}