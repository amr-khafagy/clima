import 'dart:async';

import 'package:clima/src/domain/models/weather.dart';
import 'package:clima/src/domain/repositories/city_preferences_repository.dart';
import 'package:clima/src/domain/repositories/weather_repository.dart';
import 'package:clima/src/domain/usecases/city_preferences_use_cases.dart';
import 'package:clima/src/domain/usecases/weather_use_cases.dart';
import 'package:clima/src/state/weather_cubit.dart';
import 'package:clima/src/state/weather_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WeatherCubit state transitions', () {
    late _WeatherRepository weatherRepository;
    late _PreferencesRepository preferencesRepository;
    late WeatherCubit cubit;

    setUp(() {
      weatherRepository = _WeatherRepository();
      preferencesRepository = _PreferencesRepository();
      cubit = WeatherCubit(
        weatherRepository: weatherRepository,
        searchCities: SearchCities(weatherRepository),
        preferencesRepository: preferencesRepository,
        toggleFavorite: const ToggleFavorite(),
      );
    });

    tearDown(() async => cubit.close());

    test('starts with the expected initial state', () {
      expect(cubit.state.selectedCity.name, 'Cairo');
      expect(cubit.state.weather, isNull);
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.error, isNull);
      expect(cubit.state.favorites, isEmpty);
    });

    test('loads initial weather during initialization', () async {
      await cubit.initialize();

      expect(cubit.weather?.city.name, 'Cairo');
      expect(cubit.loading, isFalse);
      expect(weatherRepository.weatherRequests.single.name, 'Cairo');
    });

    test('search returns matching cities', () async {
      weatherRepository.searchResult = [_london];

      await cubit.search('  London  ');

      expect(weatherRepository.searchQueries, ['London']);
      expect(cubit.searchResults, [_london]);
      expect(cubit.searching, isFalse);
      expect(cubit.searchError, isNull);
    });

    test('search keeps only the latest response', () async {
      final oldResponse = Completer<List<City>>();
      final newResponse = Completer<List<City>>();
      weatherRepository.pendingSearches['New York'] = oldResponse;
      weatherRepository.pendingSearches['Paris'] = newResponse;

      final oldSearch = cubit.search('New York');
      final newSearch = cubit.search('Paris');
      newResponse.complete([_paris]);
      await newSearch;
      oldResponse.complete([_newYork]);
      await oldSearch;

      expect(cubit.searchResults, [_paris]);
      expect(cubit.searching, isFalse);
    });

    test('selecting a city saves it and loads its weather', () async {
      await cubit.selectCity(_tokyo);

      expect(cubit.selectedCity, _tokyo);
      expect(cubit.weather?.city, _tokyo);
      expect(preferencesRepository.savedSelectedCity, _tokyo);
    });

    test('toggle favorite adds and removes the city', () async {
      await cubit.toggleFavorite(_london);
      expect(cubit.favorites, [_london]);
      expect(preferencesRepository.savedFavorites, [_london]);

      await cubit.toggleFavorite(_london);
      expect(cubit.favorites, isEmpty);
      expect(preferencesRepository.savedFavorites, isEmpty);
    });

    test('initialization restores a saved city and favorite list', () async {
      preferencesRepository.selectedCity = _tokyo;
      preferencesRepository.favoritesToLoad = [_london];

      await cubit.initialize();

      expect(cubit.selectedCity, _tokyo);
      expect(cubit.favorites, [_london]);
      expect(cubit.weather?.city, _tokyo);
    });

    test('emits loading then success and returns to not loading', () async {
      final response = Completer<WeatherSnapshot>();
      weatherRepository.pending['Cairo'] = [response];
      final states = <WeatherState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      final refresh = cubit.refresh();
      expect(cubit.state.loading, isTrue);
      response.complete(_snapshot(cubit.selectedCity, 27));
      await refresh;
      await Future<void>.delayed(Duration.zero);

      expect(states.map((state) => state.loading), [true, true, false]);
      expect(states[1].weather?.temperature, 27);
      expect(states.last.weather?.temperature, 27);
      expect(states.last.error, isNull);
    });

    test(
      'emits loading then a safe error and returns to not loading',
      () async {
        final response = Completer<WeatherSnapshot>();
        weatherRepository.pending['Cairo'] = [response];
        final states = <WeatherState>[];
        final subscription = cubit.stream.listen(states.add);
        addTearDown(subscription.cancel);

        final refresh = cubit.refresh();
        response.completeError(Exception('private technical detail'));
        await refresh;
        await Future<void>.delayed(Duration.zero);

        expect(states.map((state) => state.loading), [true, true, false]);
        expect(states.last.error, 'Something went wrong. Please try again.');
        expect(states.last.error, isNot(contains('private technical detail')));
      },
    );

    test(
      'newer weather request wins and stale response emits no weather state',
      () async {
        final oldResponse = Completer<WeatherSnapshot>();
        final newResponse = Completer<WeatherSnapshot>();
        weatherRepository.pending['Cairo'] = [oldResponse, newResponse];
        final states = <WeatherState>[];
        final subscription = cubit.stream.listen(states.add);
        addTearDown(subscription.cancel);

        final olderRefresh = cubit.refresh();
        final newerRefresh = cubit.refresh();
        expect(cubit.loading, isTrue);
        newResponse.complete(_snapshot(cubit.selectedCity, 31));
        await newerRefresh;
        expect(cubit.loading, isTrue);
        expect(cubit.error, isNull);
        expect(cubit.weather?.temperature, 31);
        oldResponse.complete(_snapshot(cubit.selectedCity, 12));
        await olderRefresh;
        await Future<void>.delayed(Duration.zero);

        expect(cubit.weather?.temperature, 31);
        expect(
          states
              .where((state) => state.weather != null)
              .every((state) => state.weather!.temperature == 31),
          isTrue,
        );
        expect(cubit.loading, isFalse);
      },
    );

    test(
      'older request finishes first without changing weather or loading',
      () async {
        final oldResponse = Completer<WeatherSnapshot>();
        final newResponse = Completer<WeatherSnapshot>();
        weatherRepository.pending['Cairo'] = [oldResponse, newResponse];

        final olderRefresh = cubit.refresh();
        final newerRefresh = cubit.refresh();
        oldResponse.complete(_snapshot(cubit.selectedCity, 12));
        await olderRefresh;

        expect(cubit.loading, isTrue);
        expect(cubit.error, isNull);
        expect(cubit.weather, isNull);

        newResponse.complete(_snapshot(cubit.selectedCity, 31));
        await newerRefresh;

        expect(cubit.loading, isFalse);
        expect(cubit.error, isNull);
        expect(cubit.weather?.temperature, 31);
      },
    );

    test(
      'older request failure after newer success leaves latest state intact',
      () async {
        final oldResponse = Completer<WeatherSnapshot>();
        final newResponse = Completer<WeatherSnapshot>();
        weatherRepository.pending['Cairo'] = [oldResponse, newResponse];

        final olderRefresh = cubit.refresh();
        final newerRefresh = cubit.refresh();
        newResponse.complete(_snapshot(cubit.selectedCity, 31));
        await newerRefresh;

        expect(cubit.loading, isTrue);
        expect(cubit.error, isNull);
        expect(cubit.weather?.temperature, 31);

        oldResponse.completeError(Exception('stale request failure'));
        await olderRefresh;

        expect(cubit.loading, isFalse);
        expect(cubit.error, isNull);
        expect(cubit.weather?.temperature, 31);
      },
    );

    test('async completion after close does not publish a state', () async {
      final response = Completer<WeatherSnapshot>();
      weatherRepository.pending['Cairo'] = [response];
      final states = <WeatherState>[];
      final subscription = cubit.stream.listen(states.add);
      final refresh = cubit.refresh();
      await Future<void>.delayed(Duration.zero);
      states.clear();
      await cubit.close();
      response.complete(_snapshot(cubit.selectedCity, 24));
      await refresh;
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      expect(states, isEmpty);
    });
  });
}

WeatherSnapshot _snapshot(City city, double temperature) => WeatherSnapshot(
  city: city,
  temperature: temperature,
  feelsLike: temperature,
  humidity: 40,
  windSpeed: 8,
  code: 1,
  updatedAt: DateTime.utc(2026),
  forecast: const [],
);

class _WeatherRepository implements WeatherRepository {
  final Map<String, List<Completer<WeatherSnapshot>>> pending = {};
  final Map<String, Completer<List<City>>> pendingSearches = {};
  final List<String> searchQueries = [];
  final List<City> weatherRequests = [];
  List<City> searchResult = const [];

  @override
  Future<WeatherSnapshot> getWeather(City city) {
    weatherRequests.add(city);
    final requests = pending[city.name];
    if (requests != null && requests.isNotEmpty) {
      return requests.removeAt(0).future;
    }
    return Future.value(_snapshot(city, 20));
  }

  @override
  Future<List<City>> searchCities(String query) {
    searchQueries.add(query);
    return pendingSearches[query]?.future ?? Future.value(searchResult);
  }
}

class _PreferencesRepository implements CityPreferencesRepository {
  AppThemeMode themeMode = AppThemeMode.light;
  TemperatureUnit temperatureUnit = TemperatureUnit.celsius;
  City? selectedCity;
  List<City> favoritesToLoad = const [];
  City? savedSelectedCity;
  List<City> savedFavorites = const [];

  @override
  Future<List<City>> getFavoriteCities() async => favoritesToLoad;

  @override
  Future<City?> getSelectedCity() async => selectedCity;

  @override
  Future<void> saveFavoriteCities(List<City> cities) async {
    savedFavorites = List.of(cities);
  }

  @override
  Future<void> saveSelectedCity(City city) async {
    savedSelectedCity = city;
  }

  @override
  Future<AppThemeMode> getThemeMode() async => themeMode;

  @override
  Future<void> saveThemeMode(AppThemeMode value) async => themeMode = value;

  @override
  Future<TemperatureUnit> getTemperatureUnit() async => temperatureUnit;

  @override
  Future<void> saveTemperatureUnit(TemperatureUnit value) async =>
      temperatureUnit = value;
}

const _london = City(
  name: 'London',
  country: 'United Kingdom',
  latitude: 51.5072,
  longitude: -0.1276,
);

const _tokyo = City(
  name: 'Tokyo',
  country: 'Japan',
  latitude: 35.6762,
  longitude: 139.6503,
);

const _paris = City(
  name: 'Paris',
  country: 'France',
  latitude: 48.8566,
  longitude: 2.3522,
);

const _newYork = City(
  name: 'New York',
  country: 'United States',
  latitude: 40.7,
  longitude: -74,
);
