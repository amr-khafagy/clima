import 'package:clima/src/data/datasources/city_preferences_data_source.dart';
import 'package:clima/src/data/datasources/device_location_data_source.dart';
import 'package:clima/src/data/datasources/weather_remote_data_source.dart';
import 'package:clima/src/data/datasources/weather_cache_data_source.dart';
import 'package:clima/src/data/repositories/city_preferences_repository_impl.dart';
import 'package:clima/src/data/repositories/current_location_repository_impl.dart';
import 'package:clima/src/data/repositories/weather_repository_impl.dart';
import 'package:clima/src/data/models/city_preferences_model.dart';
import 'package:clima/src/data/models/geocoding_city_model.dart';
import 'package:clima/src/data/models/weather_response_model.dart';
import 'package:clima/src/domain/models/app_failure.dart';
import 'package:clima/src/domain/models/weather.dart';
import 'package:dio/dio.dart';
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

    test('maps the API weather model into a domain snapshot', () async {
      const cairo = City(
        name: 'Cairo',
        country: 'Egypt',
        latitude: 30.0444,
        longitude: 31.2357,
      );
      dataSource.weatherResult = WeatherResponseModel(
        temperature: 25,
        feelsLike: 26,
        humidity: 50,
        windSpeed: 9,
        code: 1,
        updatedAt: DateTime.utc(2026, 11, 30),
        forecast: [],
        hourlyForecast: [],
      );

      final result = await repository.getWeather(cairo);

      expect(result.city, same(cairo));
      expect(result.temperature, 25);
      expect(result.forecast, isEmpty);
      expect(dataSource.requestedCity, same(cairo));
    });

    test(
      'returns the last cached forecast as stale when the network fails',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final cachedRepository = WeatherRepositoryImpl(
          dataSource,
          cache: WeatherCacheDataSource(preferences),
        );
        dataSource.weatherResult = WeatherResponseModel(
          temperature: 25,
          feelsLike: 26,
          humidity: 50,
          windSpeed: 9,
          code: 1,
          updatedAt: DateTime.utc(2026, 11, 30),
          forecast: [
            ForecastDayModel(
              date: DateTime.utc(2026, 11, 30),
              code: 1,
              max: 27,
              min: 18,
              precipitation: 10,
            ),
          ],
          hourlyForecast: [
            HourlyForecastModel(
              time: DateTime.utc(2026, 11, 30, 13),
              temperature: 24,
              code: 2,
              precipitationProbability: 15,
            ),
          ],
        );
        final fresh = await cachedRepository.getWeather(_cairo);
        expect(fresh.isStale, isFalse);

        dataSource.weatherFailure = DioException(
          requestOptions: RequestOptions(path: '/forecast'),
          type: DioExceptionType.connectionError,
        );
        final offline = await cachedRepository.getWeather(_cairo);
        expect(offline.isStale, isTrue);
        expect(offline.temperature, 25);
        expect(offline.forecast, hasLength(1));
        expect(offline.hourlyForecast, hasLength(1));
        expect(offline.hourlyForecast.single.temperature, 24);
      },
    );

    test('maps search result models to domain cities', () async {
      const london = GeocodingCityModel(
        name: 'London',
        country: 'United Kingdom',
        latitude: 51.5072,
        longitude: -0.1276,
      );
      dataSource.searchResult = [london];

      final result = await repository.searchCities('Lon');
      expect(result.single.name, 'London');
      expect(result.single.country, 'United Kingdom');
      expect(result.single.latitude, 51.5072);
      expect(dataSource.requestedQuery, 'Lon');
    });

    test('converts weather source failures to a domain failure', () async {
      final failure = StateError('weather source failed');
      dataSource.weatherFailure = failure;

      await expectLater(
        repository.getWeather(_cairo),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.kind,
            'kind',
            AppFailureKind.unknown,
          ),
        ),
      );
    });

    test('converts Dio network errors without leaking Dio types', () async {
      dataSource.weatherFailure = DioException(
        requestOptions: RequestOptions(path: '/forecast'),
        type: DioExceptionType.connectionTimeout,
      );

      await expectLater(
        repository.getWeather(_cairo),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.kind,
            'kind',
            AppFailureKind.timeout,
          ),
        ),
      );
    });

    test('keeps safe HTTP status metadata for diagnostics', () async {
      dataSource.weatherFailure = DioException(
        requestOptions: RequestOptions(path: '/forecast'),
        type: DioExceptionType.badResponse,
        response: Response<Object?>(
          requestOptions: RequestOptions(path: '/forecast'),
          statusCode: 503,
        ),
      );

      await expectLater(
        repository.getWeather(_cairo),
        throwsA(
          isA<AppFailure>()
              .having(
                (failure) => failure.kind,
                'kind',
                AppFailureKind.serviceUnavailable,
              )
              .having((failure) => failure.statusCode, 'status code', 503),
        ),
      );
    });

    test('converts search source failures to a domain failure', () async {
      final failure = StateError('search source failed');
      dataSource.searchFailure = failure;

      await expectLater(
        repository.searchCities('Cairo'),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  group('CityPreferencesRepositoryImpl', () {
    late _FakePreferencesDataSource dataSource;
    late CityPreferencesRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dataSource = _FakePreferencesDataSource(
        await SharedPreferences.getInstance(),
      );
      repository = CityPreferencesRepositoryImpl(dataSource);
    });

    test('returns selected and favorite cities from the data source', () async {
      const tokyo = City(
        name: 'Tokyo',
        country: 'Japan',
        latitude: 35.6762,
        longitude: 139.6503,
      );
      dataSource.selectedCity = CityPreferencesModel.fromDomain(tokyo);
      dataSource.favoriteCities = [CityPreferencesModel.fromDomain(tokyo)];

      expect((await repository.getSelectedCity())?.name, tokyo.name);
      expect((await repository.getFavoriteCities()).single.name, tokyo.name);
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

      expect(dataSource.savedSelectedCity?.toDomain().name, tokyo.name);
      expect(dataSource.savedFavoriteCities.single.toDomain().name, tokyo.name);
    });

    test('converts a data source read failure to a domain failure', () async {
      final failure = StateError('preferences source failed');
      dataSource.readFailure = failure;

      await expectLater(
        repository.getSelectedCity(),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  test(
    'CurrentLocationRepositoryImpl forwards the user initiated flag',
    () async {
      SharedPreferences.setMockInitialValues({});
      final dataSource = _FakeLocationDataSource();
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
    },
  );
}

const _cairo = City(
  name: 'Cairo',
  country: 'Egypt',
  latitude: 30.0444,
  longitude: 31.2357,
);

class _FakeWeatherDataSource extends WeatherRemoteDataSource {
  _FakeWeatherDataSource() : super();

  WeatherResponseModel? weatherResult;
  Object? weatherFailure;
  List<GeocodingCityModel>? searchResult;
  Object? searchFailure;
  City? requestedCity;
  String? requestedQuery;

  @override
  Future<WeatherResponseModel> getWeather(City city) async {
    requestedCity = city;
    if (weatherFailure case final failure?) throw failure;
    return weatherResult!;
  }

  @override
  Future<List<GeocodingCityModel>> searchCities(String query) async {
    requestedQuery = query;
    if (searchFailure case final failure?) throw failure;
    return searchResult!;
  }
}

class _FakePreferencesDataSource extends CityPreferencesDataSource {
  _FakePreferencesDataSource(SharedPreferences preferences)
    : super(preferences);

  CityPreferencesModel? selectedCity;
  List<CityPreferencesModel> favoriteCities = [];
  CityPreferencesModel? savedSelectedCity;
  List<CityPreferencesModel> savedFavoriteCities = [];
  Object? readFailure;

  @override
  Future<CityPreferencesModel?> getSelectedCity() async {
    if (readFailure case final failure?) throw failure;
    return selectedCity;
  }

  @override
  Future<List<CityPreferencesModel>> getFavoriteCities() async =>
      favoriteCities;

  @override
  Future<void> saveSelectedCity(CityPreferencesModel city) async {
    savedSelectedCity = city;
  }

  @override
  Future<void> saveFavoriteCities(List<CityPreferencesModel> cities) async {
    savedFavoriteCities = cities;
  }
}

class _FakeLocationDataSource extends DeviceLocationDataSource {
  _FakeLocationDataSource() : super();

  City? result;
  bool? wasUserInitiated;

  @override
  Future<City?> getCurrentCity({bool userInitiated = false}) async {
    wasUserInitiated = userInitiated;
    return result;
  }
}
