import 'package:clima/src/state/weather_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/models/weather.dart';
import '../domain/usecases/city_preferences_use_cases.dart';
import '../domain/usecases/location_use_cases.dart';
import '../domain/usecases/weather_use_cases.dart';
import 'app_error_handler.dart';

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
  int _weatherRequestSequence = 0;
  int _weatherRequestsInFlight = 0;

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
    if (isClosed) return;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final selected = await _loadPreferences.selectedCity;
      if (isClosed) return;
      final favorites = await _loadPreferences.favorites;
      if (isClosed) return;
      var initialCity = selected;
      if (initialCity == null && getCurrentLocation != null) {
        try {
          initialCity = await getCurrentLocation!();
        } catch (error, stackTrace) {
          _logFailure('initial location lookup', error, stackTrace);
          // Keep the default city if location is unavailable.
        }
      }
      if (isClosed) return;
      emit(state.copyWith(selectedCity: initialCity, favorites: favorites));
      await refresh();
    } catch (error, stackTrace) {
      _logFailure('initialization', error, stackTrace);
      if (!isClosed) {
        emit(
          state.copyWith(
            error: AppErrorHandler.userMessage(error),
            loading: _weatherRequestsInFlight > 0,
          ),
        );
      }
    }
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
    } catch (error, stackTrace) {
      _logFailure('current location lookup', error, stackTrace);
      if (!isClosed) {
        emit(
          state.copyWith(
            locationError:
                'Could not get your location. Check your permission and try again.',
          ),
        );
      }
    } finally {
      if (!isClosed) emit(state.copyWith(locating: false));
    }
  }

  Future<void> refresh() async {
    if (isClosed) return;
    final sequence = ++_weatherRequestSequence;
    _weatherRequestsInFlight++;
    final city = state.selectedCity;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final result = await _getWeather(city);
      if (!isClosed && sequence == _weatherRequestSequence && city == state.selectedCity) {
        emit(state.copyWith(weather: result));
      }
    } catch (error, stackTrace) {
      _logFailure('weather refresh', error, stackTrace);
      if (!isClosed && sequence == _weatherRequestSequence && city == state.selectedCity) {
        emit(state.copyWith(error: AppErrorHandler.userMessage(error)));
      }
    } finally {
      _weatherRequestsInFlight--;
      if (!isClosed) {
        emit(state.copyWith(loading: _weatherRequestsInFlight > 0));
      }
    }
  }

  Future<void> search(String query) async {
    if (isClosed) return;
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
    } catch (error, stackTrace) {
      if (isClosed || sequence != _searchSequence) return;
      _logFailure('city search', error, stackTrace);
      emit(
        state.copyWith(
          searchResults: const [],
          searchError: AppErrorHandler.userMessage(error),
        ),
      );
    } finally {
      if (!isClosed && sequence == _searchSequence) {
        emit(state.copyWith(searching: false));
      }
    }
  }

  /// Stops this search from publishing a result after its screen is dismissed.
  /// The underlying HTTP request may continue because SearchCities has no
  /// cancellation contract.
  void cancelSearch() {
    if (isClosed) return;
    ++_searchSequence;
    emit(
      state.copyWith(
        searchResults: const [],
        searching: false,
        clearSearchError: true,
      ),
    );
  }

  Future<void> selectCity(City city) async {
    if (isClosed) return;
    emit(
      state.copyWith(
        selectedCity: city,
        clearWeather: true,
        clearError: true,
        clearLocationError: true,
      ),
    );
    await _saveSelectedCity(city);
    if (isClosed) return;
    await refresh();
  }

  bool isFavorite(City city) =>
      state.favorites.any((item) => _sameCity(item, city));

  Future<void> toggleFavorite(City city) async {
    if (isClosed) return;
    final updated = [...state.favorites];
    if (isFavorite(city)) {
      updated.removeWhere((item) => _sameCity(item, city));
    } else {
      updated.add(city);
    }
    emit(state.copyWith(favorites: updated));
    await _saveFavoriteCities(updated);
  }

  void _logFailure(String operation, Object error, StackTrace stackTrace) {
    AppErrorHandler.logFailure(
      operation: operation,
      error: error,
      stackTrace: stackTrace,
    );
  }

  bool _sameCity(City a, City b) =>
      a.latitude == b.latitude && a.longitude == b.longitude;
}
