import 'package:clima/src/state/weather_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/models/weather.dart';
import '../domain/usecases/city_preferences_use_cases.dart';
import '../domain/usecases/location_use_cases.dart';
import '../domain/usecases/weather_use_cases.dart';

class WeatherCubit extends Cubit<WeatherState> {
  WeatherCubit({
    required this._getWeather,
    required this._searchCities,
    required this._loadPreferences,
    required this._saveSelectedCity,
    required this._saveFavoriteCities,
    this.getCurrentLocation,
  }) : super(const WeatherState());

  final GetWeather _getWeather;
  final SearchCities _searchCities;
  final LoadCityPreferences _loadPreferences;
  final SaveSelectedCity _saveSelectedCity;
  final SaveFavoriteCities _saveFavoriteCities;
  final GetCurrentLocation? getCurrentLocation;
  int _searchSequence = 0;

  City get selectedCity => state.selectedCity;
  WeatherSnapshot? get weather => state.weather;
  List<City> get favorites => state.favorites;
  List<City> get searchResults => state.searchResults;
  bool get loading => state.loading;
  bool get searching => state.searching;
  String? get error => state.error;
  String? get searchError => state.searchError;
  bool get locating => state.locating;
  String? get locationError => state.locationError;

  Future<void> initialize() async {
    final selected = await _loadPreferences.selectedCity;
    final favorites = await _loadPreferences.favorites;
    if (isClosed) return;
    var initialCity = selected;
    if (initialCity == null && getCurrentLocation != null) {
      try {
        initialCity = await getCurrentLocation!();
      } catch (_) {
        // Keep the default city if location is unavailable.
      }
    }
    if (isClosed) return;
    emit(state.copyWith(selectedCity: initialCity, favorites: favorites));
    await refresh();
  }

  Future<void> useCurrentLocation() async {
    if (getCurrentLocation == null || isClosed) return;
    emit(state.copyWith(locating: true, clearLocationError: true));
    try {
      final city = await getCurrentLocation!(userInitiated: true);
      if (isClosed) return;
      if (city == null) {
        emit(
          state.copyWith(
            locationError: 'Location is unavailable. Check permission and location services.',
          ),
        );
        return;
      }
      emit(
        state.copyWith(
          selectedCity: city,
          clearWeather: true,
          clearError: true,
        ),
      );
      await refresh();
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            locationError:
                'Could not get your location. Try again or search for a city.',
          ),
        );
      }
    } finally {
      if (!isClosed) emit(state.copyWith(locating: false));
    }
  }

  Future<void> refresh() async {
    final city = state.selectedCity;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final result = await _getWeather(city);
      if (!isClosed && city == state.selectedCity) {
        emit(state.copyWith(weather: result));
      }
    } catch (exception) {
      if (!isClosed) emit(state.copyWith(error: _message(exception)));
    } finally {
      if (!isClosed) emit(state.copyWith(loading: false));
    }
  }

  Future<void> search(String query) async {
    final sequence = ++_searchSequence;
    if (query.trim().length < 2) {
      emit(
        state.copyWith(
          searchResults: const [],
          searching: false,
          clearSearchError: true,
        ),
      );
      return;
    }
    emit(state.copyWith(searching: true, clearSearchError: true));
    try {
      final results = await _searchCities(query.trim());
      if (isClosed || sequence != _searchSequence) return;
      emit(
        state.copyWith(
          searchResults: results,
          searchError: results.isEmpty
              ? 'No cities found. Try another spelling.'
              : null,
          clearSearchError: results.isNotEmpty,
        ),
      );
    } catch (exception) {
      if (isClosed || sequence != _searchSequence) return;
      emit(
        state.copyWith(
          searchResults: const [],
          searchError: _message(exception),
        ),
      );
    } finally {
      if (!isClosed && sequence == _searchSequence) {
        emit(state.copyWith(searching: false));
      }
    }
  }

  Future<void> selectCity(City city) async {
    emit(
      state.copyWith(
        selectedCity: city,
        clearWeather: true,
        clearError: true,
        clearLocationError: true,
      ),
    );
    await _saveSelectedCity(city);
    await refresh();
  }

  bool isFavorite(City city) =>
      state.favorites.any((item) => _sameCity(item, city));

  Future<void> toggleFavorite(City city) async {
    final updated = [...state.favorites];
    if (isFavorite(city)) {
      updated.removeWhere((item) => _sameCity(item, city));
    } else {
      updated.add(city);
    }
    emit(state.copyWith(favorites: updated));
    await _saveFavoriteCities(updated);
  }

  String _message(Object exception) =>
      exception.toString().replaceFirst('Exception: ', '');
  bool _sameCity(City a, City b) =>
      a.latitude == b.latitude && a.longitude == b.longitude;
}
