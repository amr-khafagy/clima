import 'dart:convert';

import 'package:clima/src/data/datasources/city_preferences_data_source.dart';
import 'package:clima/src/data/models/city_preferences_model.dart';
import 'package:clima/src/data/repositories/city_preferences_repository_impl.dart';
import 'package:clima/src/domain/models/weather.dart';
import 'package:clima/src/domain/repositories/city_preferences_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('City preferences persistence', () {
    late SharedPreferences preferences;
    late CityPreferencesRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      repository = CityPreferencesRepositoryImpl(
        CityPreferencesDataSource(preferences),
      );
    });

    test(
      'restores selected city and favorites from saved preferences',
      () async {
        await repository.saveSelectedCity(_tokyo);
        await repository.saveFavoriteCities([_london, _paris]);

        // A new data source and repository model a fresh app launch.
        final restartedRepository = CityPreferencesRepositoryImpl(
          CityPreferencesDataSource(preferences),
        );

        expect(await restartedRepository.getSelectedCity(), _sameCity(_tokyo));
        expect(
          (await restartedRepository.getFavoriteCities()).map(
            (city) => city.name,
          ),
          ['London', 'Paris'],
        );
      },
    );

    test('persists adding and removing a favorite city', () async {
      await repository.saveFavoriteCities([_london]);
      expect((await repository.getFavoriteCities()).map((city) => city.name), [
        'London',
      ]);

      await repository.saveFavoriteCities([]);
      expect(await repository.getFavoriteCities(), isEmpty);
    });

    test(
      'returns empty defaults when no preferences have been saved',
      () async {
        expect(await repository.getSelectedCity(), isNull);
        expect(await repository.getFavoriteCities(), isEmpty);
      },
    );

    test('restores the saved light or dark theme after restart', () async {
      expect(await repository.getThemeMode(), AppThemeMode.light);
      await repository.saveThemeMode(AppThemeMode.dark);
      final restartedRepository = CityPreferencesRepositoryImpl(
        CityPreferencesDataSource(preferences),
      );
      expect(await restartedRepository.getThemeMode(), AppThemeMode.dark);
      await restartedRepository.saveThemeMode(AppThemeMode.light);
      expect(await repository.getThemeMode(), AppThemeMode.light);
    });

    test('restores the Fahrenheit preference after restart', () async {
      expect(await repository.getTemperatureUnit(), TemperatureUnit.celsius);
      await repository.saveTemperatureUnit(TemperatureUnit.fahrenheit);
      final restartedRepository = CityPreferencesRepositoryImpl(
        CityPreferencesDataSource(preferences),
      );
      expect(
        await restartedRepository.getTemperatureUnit(),
        TemperatureUnit.fahrenheit,
      );
    });

    test(
      'ignores malformed saved city data without losing valid favorites',
      () async {
        await preferences.setString('clima.selected_city', '{invalid json');
        await preferences.setStringList('clima.favorite_cities', [
          jsonEncode(CityPreferencesModel.fromDomain(_london).toJson()),
          '{invalid json',
          jsonEncode({'name': 'Incomplete', 'country': 'Nowhere'}),
        ]);

        expect(await repository.getSelectedCity(), isNull);
        final favorites = await repository.getFavoriteCities();
        expect(favorites, hasLength(1));
        expect(favorites.single.name, 'London');
      },
    );
  });
}

const _tokyo = City(
  name: 'Tokyo',
  country: 'Japan',
  latitude: 35.6762,
  longitude: 139.6503,
);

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

Matcher _sameCity(City city) => isA<City>()
    .having((value) => value.name, 'name', city.name)
    .having((value) => value.country, 'country', city.country)
    .having((value) => value.latitude, 'latitude', city.latitude)
    .having((value) => value.longitude, 'longitude', city.longitude);
