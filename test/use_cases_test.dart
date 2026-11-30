import 'package:clima/src/domain/models/weather.dart';
import 'package:clima/src/domain/repositories/city_preferences_repository.dart';
import 'package:clima/src/domain/repositories/current_location_repository.dart';
import 'package:clima/src/domain/repositories/weather_repository.dart';
import 'package:clima/src/domain/usecases/city_preferences_use_cases.dart';
import 'package:clima/src/domain/usecases/location_use_cases.dart';
import 'package:clima/src/domain/usecases/weather_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GetWeather', () {
    test('returns weather for the requested city', () async {
      final expected = _weather(_cairo);
      final repository = _FakeWeatherRepository(weather: expected);

      final result = await GetWeather(repository)(_cairo);

      expect(result, same(expected));
      expect(repository.requestedCity, same(_cairo));
    });

    test('propagates repository failures', () async {
      final failure = Exception('weather unavailable');

      await expectLater(
        GetWeather(_FakeWeatherRepository(error: failure))(_cairo),
        throwsA(same(failure)),
      );
    });
  });

  group('SearchCities', () {
    test('returns results and forwards the query unchanged', () async {
      const cities = [_cairo, _london];
      final repository = _FakeWeatherRepository(searchResult: cities);

      final result = await SearchCities(repository)('  London  ');

      expect(result, same(cities));
      expect(repository.requestedQuery, '  London  ');
    });

    test('returns an empty list when there are no matches', () async {
      final result = await SearchCities(_FakeWeatherRepository())('NoSuchCity');

      expect(result, isEmpty);
    });

    test('propagates repository failures', () async {
      final failure = Exception('search unavailable');

      await expectLater(
        SearchCities(_FakeWeatherRepository(error: failure))('Paris'),
        throwsA(same(failure)),
      );
    });
  });

  group('LoadCityPreferences', () {
    test('loads the selected city and favorites', () async {
      final favorites = [_london];
      final useCase = LoadCityPreferences(
        _FakeCityPreferencesRepository(
          selectedCity: _cairo,
          favorites: favorites,
        ),
      );

      expect(await useCase.selectedCity, same(_cairo));
      expect(await useCase.favorites, same(favorites));
    });

    test('supports no selected city and no favorites', () async {
      final useCase = LoadCityPreferences(_FakeCityPreferencesRepository());

      expect(await useCase.selectedCity, isNull);
      expect(await useCase.favorites, isEmpty);
    });

    test('propagates repository failures', () async {
      final selectedFailure = Exception('selected city read failed');
      final favoritesFailure = Exception('favorites read failed');
      final useCase = LoadCityPreferences(
        _FakeCityPreferencesRepository(
          selectedError: selectedFailure,
          favoritesError: favoritesFailure,
        ),
      );

      await expectLater(useCase.selectedCity, throwsA(same(selectedFailure)));
      await expectLater(useCase.favorites, throwsA(same(favoritesFailure)));
    });
  });

  group('SaveSelectedCity', () {
    test('forwards the selected city', () async {
      final repository = _FakeCityPreferencesRepository();

      await SaveSelectedCity(repository)(_london);

      expect(repository.savedSelectedCity, same(_london));
    });

    test('propagates repository failures', () async {
      final failure = Exception('selected city write failed');

      await expectLater(
        SaveSelectedCity(
          _FakeCityPreferencesRepository(selectedSaveError: failure),
        )(_london),
        throwsA(same(failure)),
      );
    });
  });

  group('SaveFavoriteCities', () {
    test('forwards the favorites list', () async {
      final favorites = [_cairo, _london];
      final repository = _FakeCityPreferencesRepository();

      await SaveFavoriteCities(repository)(favorites);

      expect(repository.savedFavorites, same(favorites));
    });

    test('accepts an empty list to clear favorites', () async {
      final repository = _FakeCityPreferencesRepository();

      await SaveFavoriteCities(repository)(const []);

      expect(repository.savedFavorites, isEmpty);
    });

    test('propagates repository failures', () async {
      final failure = Exception('favorites write failed');

      await expectLater(
        SaveFavoriteCities(
          _FakeCityPreferencesRepository(favoritesSaveError: failure),
        )(const []),
        throwsA(same(failure)),
      );
    });
  });

  group('GetCurrentLocation', () {
    test('returns the current city and defaults to a non-initiated lookup', () async {
      final repository = _FakeCurrentLocationRepository(city: _cairo);

      expect(await GetCurrentLocation(repository)(), same(_cairo));
      expect(repository.lastUserInitiated, isFalse);
    });

    test('forwards an explicitly user-initiated lookup', () async {
      final repository = _FakeCurrentLocationRepository(city: _cairo);

      await GetCurrentLocation(repository)(userInitiated: true);

      expect(repository.lastUserInitiated, isTrue);
    });

    test('returns null when location is unavailable', () async {
      final result = await GetCurrentLocation(_FakeCurrentLocationRepository())();

      expect(result, isNull);
    });

    test('propagates repository failures', () async {
      final failure = Exception('location unavailable');

      await expectLater(
        GetCurrentLocation(_FakeCurrentLocationRepository(error: failure))(),
        throwsA(same(failure)),
      );
    });
  });
}

const _cairo = City(
  name: 'Cairo',
  country: 'Egypt',
  latitude: 30.0444,
  longitude: 31.2357,
);

const _london = City(
  name: 'London',
  country: 'United Kingdom',
  latitude: 51.5072,
  longitude: -0.1276,
);

WeatherSnapshot _weather(City city) => WeatherSnapshot(
  city: city,
  temperature: 24,
  feelsLike: 25,
  humidity: 45,
  windSpeed: 12,
  code: 1,
  updatedAt: DateTime(2026, 11, 30, 12),
  forecast: const [],
);

class _FakeWeatherRepository implements WeatherRepository {
  _FakeWeatherRepository({
    this.weather,
    this.searchResult = const [],
    this.error,
  });

  final WeatherSnapshot? weather;
  final List<City> searchResult;
  final Object? error;
  City? requestedCity;
  String? requestedQuery;

  @override
  Future<WeatherSnapshot> getWeather(City city) async {
    requestedCity = city;
    if (error != null) throw error!;
    return weather!;
  }

  @override
  Future<List<City>> searchCities(String query) async {
    requestedQuery = query;
    if (error != null) throw error!;
    return searchResult;
  }
}

class _FakeCityPreferencesRepository implements CityPreferencesRepository {
  _FakeCityPreferencesRepository({
    this.selectedCity,
    this.favorites = const [],
    this.selectedError,
    this.favoritesError,
    this.selectedSaveError,
    this.favoritesSaveError,
  });

  final City? selectedCity;
  final List<City> favorites;
  final Object? selectedError;
  final Object? favoritesError;
  final Object? selectedSaveError;
  final Object? favoritesSaveError;
  City? savedSelectedCity;
  List<City>? savedFavorites;

  @override
  Future<City?> getSelectedCity() async {
    if (selectedError != null) throw selectedError!;
    return selectedCity;
  }

  @override
  Future<List<City>> getFavoriteCities() async {
    if (favoritesError != null) throw favoritesError!;
    return favorites;
  }

  @override
  Future<void> saveSelectedCity(City city) async {
    if (selectedSaveError != null) throw selectedSaveError!;
    savedSelectedCity = city;
  }

  @override
  Future<void> saveFavoriteCities(List<City> cities) async {
    if (favoritesSaveError != null) throw favoritesSaveError!;
    savedFavorites = cities;
  }
}

class _FakeCurrentLocationRepository implements CurrentLocationRepository {
  _FakeCurrentLocationRepository({this.city, this.error});

  final City? city;
  final Object? error;
  bool? lastUserInitiated;

  @override
  Future<City?> getCurrentCity({bool userInitiated = false}) async {
    lastUserInitiated = userInitiated;
    if (error != null) throw error!;
    return city;
  }
}
