import 'package:clima/src/data/datasources/city_preferences_data_source.dart';
import 'package:clima/src/data/datasources/device_location_data_source.dart';
import 'package:clima/src/data/datasources/weather_remote_data_source.dart';
import 'package:clima/src/data/repositories/city_preferences_repository_impl.dart';
import 'package:clima/src/data/repositories/current_location_repository_impl.dart';
import 'package:clima/src/data/repositories/weather_repository_impl.dart';
import 'package:clima/src/domain/models/weather.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WeatherRepositoryImpl', () {
    late _FakeWeatherDataSource dataSource;
    late WeatherRepositoryImpl repository;

    setUp(() {
      dataSource = _FakeWeatherDataSource();
      repository = WeatherRepositoryImpl(dataSource);
    });

    tearDown(() => dataSource.close());

    test('returns the weather snapshot produced by the data source', () async {
      const cairo = City(
        name: 'Cairo',
        country: 'Egypt',
        latitude: 30.0444,
        longitude: 31.2357,
      );
      final snapshot = _snapshot(cairo);
      dataSource.weatherResult = snapshot;

      final result = await repository.getWeather(cairo);

      expect(result, same(snapshot));
      expect(dataSource.requestedCity, same(cairo));
    });

    test('returns cities produced by the data source for the requested query', () async {
      const london = City(
        name: 'London',
        country: 'United Kingdom',
        latitude: 51.5072,
        longitude: -0.1276,
      );
      final result = [london];
      dataSource.searchResult = result;

      expect(await repository.searchCities('Lon'), same(result));
      expect(dataSource.requestedQuery, 'Lon');
    });

    test('propagates a weather data source failure unchanged', () async {
      final failure = StateError('weather source failed');
      dataSource.weatherFailure = failure;

      await expectLater(
        repository.getWeather(_cairo),
        throwsA(same(failure)),
      );
    });

    test('propagates a search data source failure unchanged', () async {
      final failure = StateError('search source failed');
      dataSource.searchFailure = failure;

      await expectLater(repository.searchCities('Cairo'), throwsA(same(failure)));
    });
  });

  group('CityPreferencesRepositoryImpl', () {
    late _FakePreferencesDataSource dataSource;
    late CityPreferencesRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dataSource = _FakePreferencesDataSource(await SharedPreferences.getInstance());
      repository = CityPreferencesRepositoryImpl(dataSource);
    });

    test('returns selected and favorite cities from the data source', () async {
      const tokyo = City(
        name: 'Tokyo',
        country: 'Japan',
        latitude: 35.6762,
        longitude: 139.6503,
      );
      dataSource.selectedCity = tokyo;
      dataSource.favoriteCities = [tokyo];

      expect(await repository.getSelectedCity(), same(tokyo));
      expect((await repository.getFavoriteCities()).single, same(tokyo));
    });

    test('delegates saves to the data source', () async {
      const tokyo = City(
        name: 'Tokyo',
        country: 'Japan',
        latitude: 35.6762,
        longitude: 139.6503,
      );

      await repository.saveSelectedCity(tokyo);
      await repository.saveFavoriteCities([tokyo]);

      expect(dataSource.savedSelectedCity, same(tokyo));
      expect(dataSource.savedFavoriteCities.single, same(tokyo));
    });

    test('propagates a data source read failure unchanged', () async {
      final failure = StateError('preferences source failed');
      dataSource.readFailure = failure;

      await expectLater(repository.getSelectedCity(), throwsA(same(failure)));
    });
  });

  test('CurrentLocationRepositoryImpl forwards the user initiated flag', () async {
    SharedPreferences.setMockInitialValues({});
    final dataSource = _FakeLocationDataSource(
      await SharedPreferences.getInstance(),
    );
    const tokyo = City(
      name: 'Tokyo',
      country: 'Japan',
      latitude: 35.6762,
      longitude: 139.6503,
    );
    dataSource.result = tokyo;
    final repository = CurrentLocationRepositoryImpl(dataSource);

    expect(await repository.getCurrentCity(userInitiated: true), same(tokyo));
    expect(dataSource.wasUserInitiated, isTrue);
  });
}

const _cairo = City(
  name: 'Cairo',
  country: 'Egypt',
  latitude: 30.0444,
  longitude: 31.2357,
);

WeatherSnapshot _snapshot(City city) => WeatherSnapshot(
  city: city,
  temperature: 25,
  feelsLike: 26,
  humidity: 50,
  windSpeed: 9,
  code: 1,
  updatedAt: DateTime.utc(2026, 11, 30),
  forecast: const [],
);

class _FakeWeatherDataSource extends WeatherRemoteDataSource {
  _FakeWeatherDataSource() : super();

  WeatherSnapshot? weatherResult;
  Object? weatherFailure;
  List<City>? searchResult;
  Object? searchFailure;
  City? requestedCity;
  String? requestedQuery;

  @override
  Future<WeatherSnapshot> getWeather(City city) async {
    requestedCity = city;
    if (weatherFailure case final failure?) throw failure;
    return weatherResult!;
  }

  @override
  Future<List<City>> searchCities(String query) async {
    requestedQuery = query;
    if (searchFailure case final failure?) throw failure;
    return searchResult!;
  }
}

class _FakePreferencesDataSource extends CityPreferencesDataSource {
  _FakePreferencesDataSource(SharedPreferences preferences)
    : super(preferences);

  City? selectedCity;
  List<City> favoriteCities = [];
  City? savedSelectedCity;
  List<City> savedFavoriteCities = [];
  Object? readFailure;

  @override
  Future<City?> getSelectedCity() async {
    if (readFailure case final failure?) throw failure;
    return selectedCity;
  }

  @override
  Future<List<City>> getFavoriteCities() async => favoriteCities;

  @override
  Future<void> saveSelectedCity(City city) async {
    savedSelectedCity = city;
  }

  @override
  Future<void> saveFavoriteCities(List<City> cities) async {
    savedFavoriteCities = cities;
  }
}

class _FakeLocationDataSource extends DeviceLocationDataSource {
  _FakeLocationDataSource(SharedPreferences preferences)
    : super(preferences);

  City? result;
  bool? wasUserInitiated;

  @override
  Future<City?> getCurrentCity({bool userInitiated = false}) async {
    wasUserInitiated = userInitiated;
    return result;
  }
}
