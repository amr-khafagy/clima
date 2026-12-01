import 'package:clima/src/domain/models/weather.dart';
import 'package:clima/src/domain/repositories/weather_repository.dart';
import 'package:clima/src/domain/usecases/city_preferences_use_cases.dart';
import 'package:clima/src/domain/usecases/weather_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SearchCities', () {
    test('trims a valid query before searching', () async {
      final repository = _WeatherRepository();

      final result = await SearchCities(repository)('  London  ');

      expect(result, [_london]);
      expect(repository.lastQuery, 'London');
    });

    test('does not search when the normalized query is shorter than two characters', () async {
      final repository = _WeatherRepository();

      expect(await SearchCities(repository)(' A '), isEmpty);
      expect(repository.lastQuery, isNull);
    });

    test('propagates repository failures', () async {
      final failure = Exception('search failed');

      await expectLater(
        SearchCities(_WeatherRepository(error: failure))('London'),
        throwsA(same(failure)),
      );
    });
  });

  group('ToggleFavorite', () {
    const useCase = ToggleFavorite();

    test('adds a city that is not already saved', () {
      expect(useCase(const [], _london), [_london]);
    });

    test('removes a city with matching coordinates', () {
      const renamedLondon = City(
        name: 'London City',
        country: 'UK',
        latitude: 51.5072,
        longitude: -0.1276,
      );

      expect(useCase([_london], renamedLondon), isEmpty);
    });

    test('preserves other favorites when toggling one city', () {
      expect(useCase([_london], _paris), [_london, _paris]);
    });

    test('detects favorites by coordinates', () {
      expect(useCase.contains([_london], _london), isTrue);
      expect(useCase.contains([_london], _paris), isFalse);
    });
  });
}

class _WeatherRepository implements WeatherRepository {
  _WeatherRepository({this.error});

  final Object? error;
  String? lastQuery;

  @override
  Future<List<City>> searchCities(String query) async {
    lastQuery = query;
    if (error != null) throw error!;
    return [_london];
  }

  @override
  Future<WeatherSnapshot> getWeather(City city) => throw UnimplementedError();
}

const _london = City(
  name: 'London',
  country: 'United Kingdom',
  latitude: 51.5072,
  longitude: -0.1276,
);

const _paris = City(
  name: 'Paris',
  country: 'France',
  latitude: 48.8566,
  longitude: 2.3522,
);
