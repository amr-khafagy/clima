import 'dart:async';

import 'package:clima/src/domain/models/weather.dart';
import 'package:clima/src/domain/repositories/city_preferences_repository.dart';
import 'package:clima/src/domain/repositories/weather_repository.dart';
import 'package:clima/src/domain/usecases/city_preferences_use_cases.dart';
import 'package:clima/src/domain/usecases/weather_use_cases.dart';
import 'package:clima/src/presentation/screen/app.dart';
import 'package:clima/src/state/weather_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Weather UI', () {
    late _WeatherRepository weatherRepository;
    late _PreferencesRepository preferencesRepository;
    late WeatherCubit cubit;

    setUp(() {
      weatherRepository = _WeatherRepository();
      preferencesRepository = _PreferencesRepository();
      cubit = WeatherCubit(
        getWeather: GetWeather(weatherRepository),
        searchCities: SearchCities(weatherRepository),
        loadPreferences: LoadCityPreferences(preferencesRepository),
        saveSelectedCity: SaveSelectedCity(preferencesRepository),
        saveFavoriteCities: SaveFavoriteCities(preferencesRepository),
      );
    });

    testWidgets('shows loading UI while the initial weather request is pending', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      final response = Completer<WeatherSnapshot>();
      weatherRepository.weatherHandler = (_) => response.future;
      final refresh = cubit.refresh();

      await tester.pumpWidget(ClimaApp(cubit: cubit));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      response.complete(_snapshot(cubit.selectedCity, 26));
      await refresh;
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('shows weather content after a successful request', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await cubit.refresh();

      await tester.pumpWidget(ClimaApp(cubit: cubit));

      expect(find.text('Cairo, Egypt'), findsOneWidget);
      expect(find.text('Clear sky'), findsOneWidget);
      expect(find.text('This week'), findsOneWidget);
    });

    testWidgets('shows a friendly error and retry button after failure', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      weatherRepository.weatherHandler = (_) async =>
          throw StateError('internal failure detail');
      await cubit.refresh();

      await tester.pumpWidget(ClimaApp(cubit: cubit));

      expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.textContaining('internal failure detail'), findsNothing);
    });

    testWidgets('retry interaction loads and displays weather', (tester) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      var attempts = 0;
      weatherRepository.weatherHandler = (city) async {
        attempts++;
        if (attempts == 1) throw StateError('first request failed');
        return _snapshot(city, 29);
      };
      await cubit.refresh();
      await tester.pumpWidget(ClimaApp(cubit: cubit));

      await tester.tap(find.text('Try again'));
      await tester.pump();

      expect(attempts, 2);
      expect(find.text('Try again'), findsNothing);
      expect(find.text('Clear sky'), findsOneWidget);
    });

    testWidgets('search interaction returns and selects a city', (tester) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      weatherRepository.searchResult = [_london];
      await tester.pumpWidget(ClimaApp(cubit: cubit));

      await tester.tap(find.byTooltip('Search city'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), 'London');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      final londonResult = find.widgetWithText(ListTile, 'London');
      expect(londonResult, findsOneWidget);
      await tester.tap(londonResult);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(cubit.selectedCity.name, 'London');
      expect(find.text('London, United Kingdom'), findsOneWidget);
      expect(weatherRepository.searchQueries, ['London']);
    });

    testWidgets('shows the empty state when there are no saved cities', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await tester.pumpWidget(ClimaApp(cubit: cubit));
      await tester.tap(find.text('Saved'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('No saved cities yet'), findsOneWidget);
      expect(
        find.text('Search for a place and tap the bookmark icon.'),
        findsOneWidget,
      );
    });
  });
}

const _london = City(
  name: 'London',
  country: 'United Kingdom',
  latitude: 51.5072,
  longitude: -0.1276,
);

WeatherSnapshot _snapshot(City city, double temperature) => WeatherSnapshot(
  city: city,
  temperature: temperature,
  feelsLike: temperature + 1,
  humidity: 45,
  windSpeed: 8,
  code: 0,
  updatedAt: DateTime(2026, 11, 30, 12),
  forecast: [
    ForecastDay(
      date: DateTime(2026, 11, 30),
      code: 0,
      max: temperature + 2,
      min: temperature - 2,
      precipitation: 0,
    ),
  ],
);

class _WeatherRepository implements WeatherRepository {
  Future<WeatherSnapshot> Function(City)? weatherHandler;
  List<City> searchResult = const [];
  final List<String> searchQueries = [];

  @override
  Future<WeatherSnapshot> getWeather(City city) =>
      weatherHandler?.call(city) ?? Future.value(_snapshot(city, 24));

  @override
  Future<List<City>> searchCities(String query) async {
    searchQueries.add(query);
    return searchResult;
  }
}

class _PreferencesRepository implements CityPreferencesRepository {
  @override
  Future<List<City>> getFavoriteCities() async => const [];

  @override
  Future<City?> getSelectedCity() async => null;

  @override
  Future<void> saveFavoriteCities(List<City> cities) async {}

  @override
  Future<void> saveSelectedCity(City city) async {}
}
