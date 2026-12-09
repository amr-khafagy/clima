import 'package:clima/src/domain/models/weather.dart';

import '../domain/repositories/city_preferences_repository.dart';

enum LocationRecoveryAction { retry, appSettings, locationSettings }

class WeatherState {
  const WeatherState({
    this.selectedCity = const City(
      name: 'Cairo',
      country: 'Egypt',
      latitude: 30.0444,
      longitude: 31.2357,
    ),
    this.weather,
    this.favorites = const [],
    this.searchResults = const [],
    this.loading = false,
    this.initializing = false,
    this.searching = false,
    this.locating = false,
    this.error,
    this.searchError,
    this.locationError,
    this.locationRecoveryAction,
    this.themeMode = AppThemeMode.light,
    this.temperatureUnit = TemperatureUnit.celsius,
  });

  final City selectedCity;
  final WeatherSnapshot? weather;
  final List<City> favorites;
  final List<City> searchResults;
  final bool loading;
  final bool initializing;
  final bool searching;
  final bool locating;
  final String? error;
  final String? searchError;
  final String? locationError;
  final LocationRecoveryAction? locationRecoveryAction;
  final AppThemeMode themeMode;
  final TemperatureUnit temperatureUnit;

  WeatherState copyWith({
    City? selectedCity,
    WeatherSnapshot? weather,
    bool clearWeather = false,
    List<City>? favorites,
    List<City>? searchResults,
    bool? loading,
    bool? initializing,
    bool? searching,
    bool? locating,
    String? error,
    bool clearError = false,
    String? searchError,
    bool clearSearchError = false,
    String? locationError,
    bool clearLocationError = false,
    LocationRecoveryAction? locationRecoveryAction,
    AppThemeMode? themeMode,
    TemperatureUnit? temperatureUnit,
  }) => WeatherState(
    selectedCity: selectedCity ?? this.selectedCity,
    weather: clearWeather ? null : weather ?? this.weather,
    favorites: favorites ?? this.favorites,
    searchResults: searchResults ?? this.searchResults,
    loading: loading ?? this.loading,
    initializing: initializing ?? this.initializing,
    searching: searching ?? this.searching,
    locating: locating ?? this.locating,
    error: clearError ? null : error ?? this.error,
    searchError: clearSearchError ? null : searchError ?? this.searchError,
    locationError: clearLocationError
        ? null
        : locationError ?? this.locationError,
    locationRecoveryAction: clearLocationError
        ? null
        : locationRecoveryAction ?? this.locationRecoveryAction,
    themeMode: themeMode ?? this.themeMode,
    temperatureUnit: temperatureUnit ?? this.temperatureUnit,
  );
}
