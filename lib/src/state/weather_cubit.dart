import 'dart:async';

import 'package:clima/src/state/weather_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/models/weather.dart';
import '../domain/models/app_failure.dart';
import '../domain/repositories/city_preferences_repository.dart';
import '../domain/repositories/current_location_repository.dart';
import '../domain/repositories/weather_repository.dart';
import '../domain/usecases/city_preferences_use_cases.dart';
import '../domain/usecases/weather_use_cases.dart';
import 'app_error_handler.dart';

class WeatherCubit extends Cubit<WeatherState> {
  WeatherCubit({
    required this._weatherRepository,
    required this._searchCities,
    required this._preferencesRepository,
    required this._toggleFavorite,
    this._currentLocationRepository,
  }) : super(const WeatherState());

  final WeatherRepository _weatherRepository;
  final SearchCities _searchCities;
  final CityPreferencesRepository _preferencesRepository;
  final ToggleFavorite _toggleFavorite;
  final CurrentLocationRepository? _currentLocationRepository;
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
    emit(state.copyWith(loading: true, initializing: true, clearError: true));
    try {
      final themeMode = await _preferencesRepository.getThemeMode();
      if (isClosed) return;
      final temperatureUnit = await _preferencesRepository.getTemperatureUnit();
      if (isClosed) return;
      final selected = await _preferencesRepository.getSelectedCity();
      if (isClosed) return;
      final favorites = await _preferencesRepository.getFavoriteCities();
      if (isClosed) return;
      var initialCity = selected;
      final locationRepository = _currentLocationRepository;
      if (initialCity == null && locationRepository != null) {
        try {
          initialCity = await locationRepository.getCurrentCity();
        } catch (error, stackTrace) {
          _logFailure('initial location lookup', error, stackTrace);
          // Keep the default city if location is unavailable.
        }
      }
      if (isClosed) return;
      emit(
        state.copyWith(
          selectedCity: initialCity,
          favorites: favorites,
          themeMode: themeMode,
          temperatureUnit: temperatureUnit,
        ),
      );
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
    } finally {
      if (!isClosed) emit(state.copyWith(initializing: false));
    }
  }

  Future<void> toggleThemeMode() async {
    if (isClosed) return;
    final nextMode = state.themeMode == AppThemeMode.light
        ? AppThemeMode.dark
        : AppThemeMode.light;
    emit(state.copyWith(themeMode: nextMode));
    try {
      await _preferencesRepository.saveThemeMode(nextMode);
    } catch (error, stackTrace) {
      _logFailure('save theme preference', error, stackTrace);
      // Keep the selected theme for this session; the next launch uses the
      // last preference successfully persisted.
    }
  }

  Future<void> setTemperatureUnit(TemperatureUnit unit) async {
    if (isClosed || unit == state.temperatureUnit) return;
    emit(state.copyWith(temperatureUnit: unit));
    try {
      await _preferencesRepository.saveTemperatureUnit(unit);
    } catch (error, stackTrace) {
      _logFailure('save temperature unit', error, stackTrace);
    }
  }

  Future<void> useCurrentLocation() async {
    final locationRepository = _currentLocationRepository;
    if (locationRepository == null || isClosed) return;
    emit(state.copyWith(locating: true, clearLocationError: true));
    try {
      final access = await locationRepository.getAccessStatus();
      if (isClosed) return;
      if (access == LocationAccessStatus.serviceDisabled) {
        emit(
          state.copyWith(
            locationError: 'Location services are turned off. Turn them on to get local weather.',
            locationRecoveryAction: LocationRecoveryAction.locationSettings,
          ),
        );
        return;
      }
      if (access == LocationAccessStatus.permanentlyDenied) {
        emit(
          state.copyWith(
            locationError: 'Location permission is blocked. Allow it in app settings to use your current location.',
            locationRecoveryAction: LocationRecoveryAction.appSettings,
          ),
        );
        return;
      }

      final city = await locationRepository.getCurrentCity(userInitiated: true);
      if (isClosed) return;
      if (city == null) {
        final afterRequest = await locationRepository.getAccessStatus();
        if (isClosed) return;
        final message = switch (afterRequest) {
          LocationAccessStatus.serviceDisabled => 'Location services are turned off. Turn them on to get local weather.',
          LocationAccessStatus.permanentlyDenied => 'Location permission is blocked. Allow it in app settings to use your current location.',
          LocationAccessStatus.denied => 'Location permission was not granted. Try again whenever you are ready.',
          LocationAccessStatus.granted =>
            'Could not determine your location. Please try again.',
        };
        emit(
          state.copyWith(
            locationError: message,
            locationRecoveryAction: switch (afterRequest) {
              LocationAccessStatus.serviceDisabled =>
                LocationRecoveryAction.locationSettings,
              LocationAccessStatus.permanentlyDenied =>
                LocationRecoveryAction.appSettings,
              _ => LocationRecoveryAction.retry,
            },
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
      if (isClosed) return;
      LocationAccessStatus? currentAccess;
      try {
        currentAccess = await locationRepository.getAccessStatus();
      } catch (statusError, statusStackTrace) {
        _logFailure(
          'check location access after failure',
          statusError,
          statusStackTrace,
        );
      }
      if (isClosed) return;
      final message = switch (currentAccess) {
        LocationAccessStatus.serviceDisabled =>
          'Location services are off. Turn them on, then try again.',
        LocationAccessStatus.permanentlyDenied => 'Location access is blocked. Allow it in app settings, then try again.',
        LocationAccessStatus.denied => 'Location permission was not granted. You can try again or search for a city.',
        LocationAccessStatus.granted => switch (error) {
          AppFailure(kind: AppFailureKind.timeout) => 'Finding your location took too long. Move somewhere with a clearer signal and try again.',
          TimeoutException() => 'Finding your location took too long. Move somewhere with a clearer signal and try again.',
          AppFailure(kind: AppFailureKind.locationUnavailable) => 'Your device could not determine your location. Check that Location is on and try again.',
          _ => 'We could not determine your location. Try again or search for a city.',
        },
        null => 'We could not check your location access. Try again or search for a city.',
      };
      emit(
        state.copyWith(
          locationError: message,
          locationRecoveryAction: switch (currentAccess) {
            LocationAccessStatus.serviceDisabled =>
              LocationRecoveryAction.locationSettings,
            LocationAccessStatus.permanentlyDenied =>
              LocationRecoveryAction.appSettings,
            _ => LocationRecoveryAction.retry,
          },
        ),
      );
    } finally {
      if (!isClosed) emit(state.copyWith(locating: false));
    }
  }

  Future<void> openAppSettings() async {
    final repository = _currentLocationRepository;
    if (repository == null || isClosed) return;
    try {
      final opened = await repository.openAppSettings();
      if (!opened && !isClosed) {
        emit(
          state.copyWith(
            locationError:
                'Could not open app settings. You can still search for a city.',
          ),
        );
      }
    } catch (error, stackTrace) {
      _logFailure('open app settings', error, stackTrace);
      if (!isClosed) {
        emit(
          state.copyWith(
            locationError:
                'Could not open app settings. You can still search for a city.',
          ),
        );
      }
    }
  }

  Future<void> openLocationSettings() async {
    final repository = _currentLocationRepository;
    if (repository == null || isClosed) return;
    try {
      final opened = await repository.openLocationSettings();
      if (!opened && !isClosed) {
        emit(
          state.copyWith(
            locationError: 'Could not open location settings. You can still search for a city.',
          ),
        );
      }
    } catch (error, stackTrace) {
      _logFailure('open location settings', error, stackTrace);
      if (!isClosed) {
        emit(
          state.copyWith(
            locationError: 'Could not open location settings. You can still search for a city.',
          ),
        );
      }
    }
  }

  Future<void> refresh() async {
    if (isClosed) return;
    final sequence = ++_weatherRequestSequence;
    _weatherRequestsInFlight++;
    final city = state.selectedCity;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final result = await _weatherRepository.getWeather(city);
      if (!isClosed &&
          sequence == _weatherRequestSequence &&
          city == state.selectedCity) {
        emit(state.copyWith(weather: result));
      }
    } catch (error, stackTrace) {
      _logFailure('weather refresh', error, stackTrace);
      if (!isClosed &&
          sequence == _weatherRequestSequence &&
          city == state.selectedCity) {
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
    emit(state.copyWith(searching: true, clearSearchError: true));
    try {
      final results = await _searchCities(query);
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
    try {
      await _preferencesRepository.saveSelectedCity(city);
    } catch (error, stackTrace) {
      // Keep the selected city usable for this session if persistence fails.
      _logFailure('save selected city', error, stackTrace);
    }
    if (isClosed) return;
    await refresh();
  }

  bool isFavorite(City city) => _toggleFavorite.contains(state.favorites, city);

  Future<void> toggleFavorite(City city) async {
    if (isClosed) return;
    final updated = _toggleFavorite(state.favorites, city);
    emit(state.copyWith(favorites: updated));
    try {
      await _preferencesRepository.saveFavoriteCities(updated);
    } catch (error, stackTrace) {
      // Keep the optimistic update in memory; it will not survive a restart.
      _logFailure('save favorite cities', error, stackTrace);
    }
  }

  void _logFailure(String operation, Object error, StackTrace stackTrace) {
    AppErrorHandler.logFailure(
      operation: operation,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
