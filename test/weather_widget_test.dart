import 'dart:async';
import 'dart:math' as math;

import 'package:clima/src/domain/models/weather.dart';
import 'package:clima/src/domain/models/app_failure.dart';
import 'package:clima/src/domain/repositories/city_preferences_repository.dart';
import 'package:clima/src/domain/repositories/current_location_repository.dart';
import 'package:clima/src/domain/repositories/weather_repository.dart';
import 'package:clima/src/domain/usecases/city_preferences_use_cases.dart';
import 'package:clima/src/domain/usecases/weather_use_cases.dart';
import 'package:clima/src/presentation/screen/app.dart';
import 'package:clima/src/presentation/widgets/city_search_sheet.dart';
import 'package:clima/src/state/weather_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Weather UI', () {
    late _WeatherRepository weatherRepository;
    late _PreferencesRepository preferencesRepository;
    late _LocationRepository locationRepository;
    late WeatherCubit cubit;

    setUp(() {
      weatherRepository = _WeatherRepository();
      preferencesRepository = _PreferencesRepository();
      locationRepository = _LocationRepository();
      cubit = WeatherCubit(
        weatherRepository: weatherRepository,
        searchCities: SearchCities(weatherRepository),
        preferencesRepository: preferencesRepository,
        toggleFavorite: const ToggleFavorite(),
        currentLocationRepository: locationRepository,
      );
    });

    testWidgets(
      'shows loading UI while the initial weather request is pending',
      (tester) async {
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
      },
    );

    testWidgets('shows weather content after a successful request', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await cubit.refresh();

      await tester.pumpWidget(ClimaApp(cubit: cubit));

      expect(find.text('Cairo, Egypt'), findsOneWidget);
      expect(find.text('Clear sky'), findsOneWidget);
      expect(find.text('Next 24 hours'), findsOneWidget);
      expect(find.text('12:00'), findsOneWidget);
      expect(find.text('10%'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('This week'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('This week'), findsOneWidget);
    });

    testWidgets('labels cached weather as potentially outdated', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      weatherRepository.weatherHandler = (city) async =>
          _snapshot(city, 24).copyWith(isStale: true);
      await cubit.refresh();

      await tester.pumpWidget(ClimaApp(cubit: cubit));

      expect(find.textContaining('Offline forecast'), findsOneWidget);
      expect(find.textContaining('may be outdated'), findsOneWidget);
      expect(find.text('Clear sky'), findsOneWidget);
    });

    testWidgets(
      'switches all temperatures to Fahrenheit and saves the choice',
      (tester) async {
        addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
        await cubit.refresh();
        await tester.pumpWidget(ClimaApp(cubit: cubit));

        await tester.tap(find.text('°F'));
        await tester.pumpAndSettle();

        expect(cubit.state.temperatureUnit, TemperatureUnit.fahrenheit);
        expect(
          preferencesRepository.temperatureUnit,
          TemperatureUnit.fahrenheit,
        );
        expect(find.text('75°F'), findsAtLeastNWidgets(1));
        expect(find.text('77°F'), findsOneWidget);
      },
    );

    testWidgets('shows a friendly error and retry button after failure', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      weatherRepository.weatherHandler = (_) async =>
          throw StateError('internal failure detail');
      await cubit.refresh();

      await tester.pumpWidget(ClimaApp(cubit: cubit));

      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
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

    testWidgets('saving a city confirms the action and supports undo', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await cubit.refresh();
      await tester.pumpWidget(ClimaApp(cubit: cubit));

      await tester.tap(find.byTooltip('Save city'));
      await tester.pumpAndSettle();
      expect(find.text('Cairo saved'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      expect(cubit.isFavorite(cubit.selectedCity), isTrue);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(cubit.isFavorite(cubit.selectedCity), isFalse);
    });

    testWidgets('search interaction returns and selects a city', (
      tester,
    ) async {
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

    testWidgets('search keeps results visible and scrollable above keyboard', (
      tester,
    ) async {
      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
        tester.binding.platformDispatcher.textScaleFactorTestValue = 1;
        await tester.pumpWidget(const SizedBox.shrink());
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.binding.platformDispatcher.textScaleFactorTestValue = 1.5;
      weatherRepository.searchResult = List.generate(
        20,
        (index) => City(
          name: 'City $index',
          country: 'Testland',
          latitude: index.toDouble(),
          longitude: index.toDouble(),
        ),
      );
      await tester.pumpWidget(ClimaApp(cubit: cubit));
      await tester.tap(find.byTooltip('Search city'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField);
      expect(tester.getRect(searchField).bottom, lessThan(380));
      await tester.enterText(searchField, 'City');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      final resultsList = find.descendant(
        of: find.byType(CitySearchSheet),
        matching: find.byType(ListView),
      );
      final resultsScrollable = find.descendant(
        of: resultsList,
        matching: find.byType(Scrollable),
      );
      expect(resultsList, findsOneWidget);
      expect(find.text('City 0'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('City 19'),
        250,
        scrollable: resultsScrollable,
      );
      expect(find.text('City 19'), findsOneWidget);
      expect(tester.getRect(searchField).bottom, lessThan(380));
      expect(tester.takeException(), isNull);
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
      expect(find.text('Search cities'), findsOneWidget);
      await tester.tap(find.text('Search cities'));
      await tester.pumpAndSettle();
      expect(find.text('Find a city'), findsOneWidget);
    });

    testWidgets('search shows an empty state with a retry action', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await tester.pumpWidget(ClimaApp(cubit: cubit));
      await tester.tap(find.byTooltip('Search city'));
      await tester.pumpAndSettle();

      expect(find.text('Find a place'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Atlantis');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('No matching cities'), findsOneWidget);
      expect(
        find.text('No cities found. Try another spelling.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(weatherRepository.searchQueries, ['Atlantis', 'Atlantis']);
    });

    testWidgets('explains location use before requesting permission', (
      tester,
    ) async {
      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.binding.platformDispatcher.textScaleFactorTestValue = 1;
        await tester.pumpWidget(const SizedBox.shrink());
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      locationRepository.accessStatus = LocationAccessStatus.granted;
      await tester.pumpWidget(ClimaApp(cubit: cubit));

      await tester.tap(find.byTooltip('Use my location'));
      await tester.pumpAndSettle();
      expect(find.text('Use your location?'), findsOneWidget);
      expect(find.textContaining('show the weather near you'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(locationRepository.currentLocationRequests, 0);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(locationRepository.currentLocationRequests, 1);
    });

    testWidgets('permanently denied location offers settings and retry', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      locationRepository.accessStatus = LocationAccessStatus.permanentlyDenied;
      await tester.pumpWidget(ClimaApp(cubit: cubit));

      await tester.tap(find.byTooltip('Use my location'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.textContaining('permission is blocked'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Open app settings'), findsOneWidget);
      await tester.tap(find.text('Open app settings'));
      await tester.pumpAndSettle();
      expect(locationRepository.appSettingsRequests, 1);
    });

    testWidgets('temporary permission denial allows retry or city search', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      locationRepository.accessStatus = LocationAccessStatus.denied;
      await tester.pumpWidget(ClimaApp(cubit: cubit));

      await tester.tap(find.byTooltip('Use my location'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Location unavailable'), findsOneWidget);
      expect(find.textContaining('permission was not granted'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Search a city'), findsOneWidget);
    });

    testWidgets('disabled location services offer system settings', (
      tester,
    ) async {
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      locationRepository.accessStatus = LocationAccessStatus.serviceDisabled;
      await tester.pumpWidget(ClimaApp(cubit: cubit));

      await tester.tap(find.byTooltip('Use my location'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Location settings'), findsOneWidget);
      await tester.tap(find.text('Location settings'));
      await tester.pumpAndSettle();
      expect(locationRepository.locationSettingsRequests, 1);
    });

    testWidgets(
      'location timeout explains the problem and offers alternatives',
      (tester) async {
        addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
        locationRepository.currentLocationFailure = const AppFailure(
          AppFailureKind.timeout,
        );
        await tester.pumpWidget(ClimaApp(cubit: cubit));

        await tester.tap(find.byTooltip('Use my location'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Location unavailable'), findsOneWidget);
        expect(find.textContaining('took too long'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(find.text('Search a city'), findsOneWidget);
        expect(find.textContaining('AppFailure'), findsNothing);
      },
    );

    testWidgets('icon actions expose descriptive screen reader labels', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await cubit.refresh();
      await tester.pumpWidget(ClimaApp(cubit: cubit));

      expect(
        tester
            .getSemantics(find.byTooltip('Search city'))
            .getSemanticsData()
            .tooltip,
        'Search city',
      );
      expect(
        tester
            .getSemantics(find.byTooltip('Use my location'))
            .getSemanticsData()
            .tooltip,
        'Use my location',
      );
      expect(
        tester
            .getSemantics(find.byTooltip('Save city'))
            .getSemanticsData()
            .tooltip,
        'Save city',
      );

      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(
        tester
            .getSemantics(find.byTooltip('Search cities'))
            .getSemanticsData()
            .tooltip,
        'Search cities',
      );
      expect(find.bySemanticsLabel('Saved places'), findsOneWidget);
      semantics.dispose();
    });

    test('text colors meet WCAG AA contrast on their backgrounds', () {
      const muted = Color(0xFF5E6B80);
      const blue = Color(0xFF365FC9);
      const heroStart = Color(0xFF315FD2);
      const heroEnd = Color(0xFF456CC9);
      const canvas = Color(0xFFF4F7FC);
      const paleBlue = Color(0xFFEAF0FF);

      expect(_contrastRatio(muted, Colors.white), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(muted, canvas), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(blue, Colors.white), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(blue, paleBlue), greaterThanOrEqualTo(4.5));
      expect(
        _contrastRatio(Colors.white, heroStart),
        greaterThanOrEqualTo(4.5),
      );
      expect(_contrastRatio(Colors.white, heroEnd), greaterThanOrEqualTo(4.5));
    });

    testWidgets('larger text scales keep weather and saved layouts usable', (
      tester,
    ) async {
      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.binding.platformDispatcher.textScaleFactorTestValue = 1;
        await tester.pumpWidget(const SizedBox.shrink());
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);

      for (final scale in [1.3, 1.5, 2.0]) {
        tester.binding.platformDispatcher.textScaleFactorTestValue = scale;
        final scaledCubit = WeatherCubit(
          weatherRepository: weatherRepository,
          searchCities: SearchCities(weatherRepository),
          preferencesRepository: preferencesRepository,
          toggleFavorite: const ToggleFavorite(),
          currentLocationRepository: locationRepository,
        );
        await scaledCubit.refresh();
        await tester.pumpWidget(ClimaApp(cubit: scaledCubit));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Weather'));
        await tester.pumpAndSettle();
        final layoutError = tester.takeException();
        expect(layoutError, isNull, reason: 'text scale: $scale');

        await tester.tap(find.text('Saved'));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'saved tab text scale: $scale',
        );
      }
    });

    testWidgets(
      'layout fits narrow and wide screens, including search keyboard',
      (tester) async {
        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewInsets();
          tester.view.resetViewPadding();
          tester.binding.platformDispatcher.textScaleFactorTestValue = 1;
          await tester.pumpWidget(const SizedBox.shrink());
        });

        for (final size in [
          const Size(320, 568),
          const Size(360, 740),
          const Size(800, 1024),
        ]) {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          tester.binding.platformDispatcher.textScaleFactorTestValue = 1;

          final screenCubit = WeatherCubit(
            weatherRepository: weatherRepository,
            searchCities: SearchCities(weatherRepository),
            preferencesRepository: preferencesRepository,
            toggleFavorite: const ToggleFavorite(),
          );
          await screenCubit.refresh();
          await tester.pumpWidget(ClimaApp(cubit: screenCubit));
          await tester.pumpAndSettle();
          final layoutException = tester.takeException();
          expect(
            layoutException,
            isNull,
            reason: 'screen size: $size; $layoutException',
          );
          await tester.tap(find.text('Saved'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'saved tab: $size');
        }

        tester.view.physicalSize = const Size(320, 568);
        final searchCubit = WeatherCubit(
          weatherRepository: weatherRepository,
          searchCities: SearchCities(weatherRepository),
          preferencesRepository: preferencesRepository,
          toggleFavorite: const ToggleFavorite(),
          currentLocationRepository: locationRepository,
        );
        await searchCubit.refresh();
        await tester.pumpWidget(ClimaApp(cubit: searchCubit));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Weather'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Search city'));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'search keyboard');
      },
    );
  });
}

double _contrastRatio(Color foreground, Color background) {
  double luminance(Color color) {
    double linear(int channel) {
      final value = channel / 255;
      return value <= .04045
          ? value / 12.92
          : math.pow((value + .055) / 1.055, 2.4).toDouble();
    }

    return .2126 * linear((color.r * 255).round()) +
        .7152 * linear((color.g * 255).round()) +
        .0722 * linear((color.b * 255).round());
  }

  final first = luminance(foreground);
  final second = luminance(background);
  return (first > second ? first + .05 : second + .05) /
      (first > second ? second + .05 : first + .05);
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
  hourlyForecast: [
    for (var index = 0; index < 6; index++)
      HourlyForecast(
        time: DateTime(2026, 11, 30, 12 + index),
        temperature: temperature + index / 2,
        code: 0,
        precipitationProbability: index * 10,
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
  AppThemeMode themeMode = AppThemeMode.light;
  TemperatureUnit temperatureUnit = TemperatureUnit.celsius;

  @override
  Future<AppThemeMode> getThemeMode() async => themeMode;

  @override
  Future<void> saveThemeMode(AppThemeMode value) async => themeMode = value;

  @override
  Future<TemperatureUnit> getTemperatureUnit() async => temperatureUnit;

  @override
  Future<void> saveTemperatureUnit(TemperatureUnit value) async =>
      temperatureUnit = value;

  @override
  Future<List<City>> getFavoriteCities() async => const [];

  @override
  Future<City?> getSelectedCity() async => null;

  @override
  Future<void> saveFavoriteCities(List<City> cities) async {}

  @override
  Future<void> saveSelectedCity(City city) async {}
}

class _LocationRepository implements CurrentLocationRepository {
  LocationAccessStatus accessStatus = LocationAccessStatus.granted;
  int currentLocationRequests = 0;
  int appSettingsRequests = 0;
  int locationSettingsRequests = 0;
  Object? currentLocationFailure;

  @override
  Future<LocationAccessStatus> getAccessStatus() async => accessStatus;

  @override
  Future<City?> getCurrentCity({bool userInitiated = false}) async {
    currentLocationRequests++;
    final failure = currentLocationFailure;
    if (failure != null) throw failure;
    return accessStatus == LocationAccessStatus.granted
        ? const City(
            name: 'My location',
            country: '',
            latitude: 30.0444,
            longitude: 31.2357,
          )
        : null;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsRequests++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsRequests++;
    return true;
  }
}
