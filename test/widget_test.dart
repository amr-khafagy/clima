import 'dart:async';

import 'package:clima/src/data/datasources/city_preferences_data_source.dart';
import 'package:clima/src/data/datasources/weather_remote_data_source.dart';
import 'package:clima/src/data/repositories/city_preferences_repository_impl.dart';
import 'package:clima/src/domain/models/weather.dart';
import 'package:clima/src/domain/repositories/city_preferences_repository.dart';
import 'package:clima/src/domain/repositories/weather_repository.dart';
import 'package:clima/src/domain/usecases/city_preferences_use_cases.dart';
import 'package:clima/src/domain/usecases/weather_use_cases.dart';
import 'package:clima/src/state/weather_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WeatherCubit', () {
    late _FakeWeatherRepository weatherRepository;
    late _FakeCityPreferencesRepository preferencesRepository;
    late WeatherCubit cubit;

    setUp(() {
      weatherRepository = _FakeWeatherRepository();
      preferencesRepository = _FakeCityPreferencesRepository();
      cubit = _createCubit(weatherRepository, preferencesRepository);
    });

    tearDown(() async {
      await cubit.close();
    });

    test('loads initial weather', () async {
      await cubit.initialize();

      expect(cubit.weather, isNotNull);
      expect(cubit.weather!.city.name, 'Cairo');
      expect(cubit.loading, isFalse);
      expect(weatherRepository.weatherRequests.single.name, 'Cairo');
    });

    test('search returns cities', () async {
      const london = City(
        name: 'London',
        country: 'United Kingdom',
        latitude: 51.5072,
        longitude: -0.1276,
      );
      weatherRepository.searchResponse = [london];

      await cubit.search('  Lon  ');

      expect(weatherRepository.searchQueries, ['Lon']);
      expect(cubit.searchResults, [london]);
      expect(cubit.searching, isFalse);
      expect(cubit.searchError, isNull);
    });

    test('search ignores stale responses', () async {
      const newYork = City(
        name: 'New York',
        country: 'United States',
        latitude: 40.7,
        longitude: -74,
      );
      const paris = City(
        name: 'Paris',
        country: 'France',
        latitude: 48.8566,
        longitude: 2.3522,
      );
      final oldResponse = Completer<List<City>>();
      final newResponse = Completer<List<City>>();
      weatherRepository.pendingSearches['New York'] = oldResponse;
      weatherRepository.pendingSearches['Paris'] = newResponse;

      final oldSearch = cubit.search('New York');
      final newSearch = cubit.search('Paris');

      newResponse.complete([paris]);
      await newSearch;
      oldResponse.complete([newYork]);
      await oldSearch;

      expect(cubit.searchResults, [paris]);
      expect(cubit.searching, isFalse);
    });

    test('selecting a city loads its weather', () async {
      const tokyo = City(
        name: 'Tokyo',
        country: 'Japan',
        latitude: 35.6762,
        longitude: 139.6503,
      );

      await cubit.selectCity(tokyo);

      expect(cubit.selectedCity.name, 'Tokyo');
      expect(cubit.weather!.city.name, 'Tokyo');
      expect(preferencesRepository.savedSelectedCity!.name, 'Tokyo');
    });

    test('refresh ignores stale responses for the same city', () async {
      final olderRequest = Completer<WeatherSnapshot>();
      final newerRequest = Completer<WeatherSnapshot>();
      weatherRepository.pendingWeather['Cairo'] = [olderRequest, newerRequest];

      final olderRefresh = cubit.refresh();
      final newerRefresh = cubit.refresh();
      newerRequest.complete(_snapshot(cubit.selectedCity, temperature: 30));
      await newerRefresh;
      expect(cubit.loading, isTrue);
      olderRequest.complete(_snapshot(cubit.selectedCity, temperature: 10));
      await olderRefresh;

      expect(cubit.weather!.temperature, 30);
      expect(cubit.loading, isFalse);
    });

    test('stale refresh error does not replace the latest state', () async {
      final olderRequest = Completer<WeatherSnapshot>();
      final newerRequest = Completer<WeatherSnapshot>();
      weatherRepository.pendingWeather['Cairo'] = [olderRequest, newerRequest];

      final olderRefresh = cubit.refresh();
      final newerRefresh = cubit.refresh();
      newerRequest.complete(_snapshot(cubit.selectedCity, temperature: 30));
      await newerRefresh;
      olderRequest.completeError(Exception('stale failure'));
      await olderRefresh;

      expect(cubit.weather!.temperature, 30);
      expect(cubit.error, isNull);
      expect(cubit.loading, isFalse);
    });

    test('toggle favorite adds and removes a city', () async {
      const london = City(
        name: 'London',
        country: 'United Kingdom',
        latitude: 51.5072,
        longitude: -0.1276,
      );

      await cubit.toggleFavorite(london);
      expect(cubit.favorites, [london]);
      expect(preferencesRepository.savedFavorites, [london]);

      await cubit.toggleFavorite(london);
      expect(cubit.favorites, isEmpty);
      expect(preferencesRepository.savedFavorites, isEmpty);
    });

    test('preferences restore the saved city on app restart', () async {
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      final firstRepository = CityPreferencesRepositoryImpl(
        CityPreferencesDataSource(sharedPreferences),
      );
      const tokyo = City(
        name: 'Tokyo',
        country: 'Japan',
        latitude: 35.6762,
        longitude: 139.6503,
      );
      const london = City(
        name: 'London',
        country: 'United Kingdom',
        latitude: 51.5072,
        longitude: -0.1276,
      );
      await firstRepository.saveSelectedCity(tokyo);
      await firstRepository.saveFavoriteCities([london]);

      final restartedRepository = CityPreferencesRepositoryImpl(
        CityPreferencesDataSource(sharedPreferences),
      );
      final restartedCubit = _createCubit(
        _FakeWeatherRepository(),
        restartedRepository,
      );
      addTearDown(restartedCubit.close);

      await restartedCubit.initialize();

      expect(restartedCubit.selectedCity.name, 'Tokyo');
      expect(restartedCubit.favorites.single.name, 'London');
      expect(restartedCubit.weather!.city.name, 'Tokyo');
    });
  });

  test('weather API mapping parses the forecast response', () async {
    const cairo = City(
      name: 'Cairo',
      country: 'Egypt',
      latitude: 30.0444,
      longitude: 31.2357,
    );
    final responseBody = <String, dynamic>{
      'current': {
        'time': '2026-11-22T12:00',
        'temperature_2m': 24.5,
        'relative_humidity_2m': 42,
        'apparent_temperature': 25.1,
        'weather_code': 1,
        'wind_speed_10m': 13.2,
      },
      'daily': {
        'time': ['2026-11-22', '2026-11-23'],
        'weather_code': [1, 61],
        'temperature_2m_max': [27.0, 23.5],
        'temperature_2m_min': [18.0, 16.5],
        'precipitation_probability_max': [0, 35],
      },
    };
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: responseBody,
            ),
          );
        },
      ),
    );
    final dataSource = WeatherRemoteDataSource(dio: dio);

    final weather = await dataSource.getWeather(cairo);

    expect(weather.city.name, 'Cairo');
    expect(weather.temperature, 24.5);
    expect(weather.feelsLike, 25.1);
    expect(weather.humidity, 42);
    expect(weather.windSpeed, 13.2);
    expect(weather.code, 1);
    expect(weather.updatedAt, DateTime(2026, 11, 22, 12));
    expect(weather.forecast, hasLength(2));
    expect(weather.forecast.first.max, 27.0);
    expect(weather.forecast.first.min, 18.0);
    expect(weather.forecast.last.precipitation, 35);
  });
}

WeatherCubit _createCubit(
  WeatherRepository weatherRepository,
  CityPreferencesRepository preferencesRepository,
) => WeatherCubit(
  getWeather: GetWeather(weatherRepository),
  searchCities: SearchCities(weatherRepository),
  loadPreferences: LoadCityPreferences(preferencesRepository),
  saveSelectedCity: SaveSelectedCity(preferencesRepository),
  saveFavoriteCities: SaveFavoriteCities(preferencesRepository),
);

WeatherSnapshot _snapshot(City city, {double temperature = 20}) => WeatherSnapshot(
  city: city,
  temperature: temperature,
  feelsLike: 20,
  humidity: 50,
  windSpeed: 10,
  code: 0,
  updatedAt: DateTime(2026, 11, 22, 12),
  forecast: const [],
);

class _FakeWeatherRepository implements WeatherRepository {
  List<City> searchResponse = const [];
  final Map<String, Completer<List<City>>> pendingSearches = {};
  final List<String> searchQueries = [];
  final List<City> weatherRequests = [];
  final Map<String, List<Completer<WeatherSnapshot>>> pendingWeather = {};

  @override
  Future<List<City>> searchCities(String query) {
    searchQueries.add(query);
    return pendingSearches[query]?.future ?? Future.value(searchResponse);
  }

  @override
  Future<WeatherSnapshot> getWeather(City city) async {
    weatherRequests.add(city);
    final pending = pendingWeather[city.name];
    if (pending != null && pending.isNotEmpty) return pending.removeAt(0).future;
    return _snapshot(city);
  }
}

class _FakeCityPreferencesRepository implements CityPreferencesRepository {
  City? selectedCity;
  List<City> favoritesToLoad = const [];
  City? savedSelectedCity;
  List<City> savedFavorites = const [];

  @override
  Future<City?> getSelectedCity() async => selectedCity;

  @override
  Future<List<City>> getFavoriteCities() async => favoritesToLoad;

  @override
  Future<void> saveSelectedCity(City city) async {
    savedSelectedCity = city;
  }

  @override
  Future<void> saveFavoriteCities(List<City> cities) async {
    savedFavorites = List.of(cities);
  }
}
