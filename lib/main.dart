import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/presentation/screen/app.dart';
import 'src/data/datasources/city_preferences_data_source.dart';
import 'src/data/datasources/device_location_data_source.dart';
import 'src/data/datasources/weather_remote_data_source.dart';
import 'src/data/datasources/weather_cache_data_source.dart';
import 'src/data/repositories/city_preferences_repository_impl.dart';
import 'src/data/repositories/current_location_repository_impl.dart';
import 'src/data/repositories/weather_repository_impl.dart';
import 'src/domain/usecases/city_preferences_use_cases.dart';
import 'src/domain/usecases/weather_use_cases.dart';
import 'src/state/weather_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final weatherDataSource = WeatherRemoteDataSource();
  final weatherRepository = WeatherRepositoryImpl(
    weatherDataSource,
    cache: WeatherCacheDataSource(preferences),
  );
  final cityPreferencesRepository = CityPreferencesRepositoryImpl(
    CityPreferencesDataSource(preferences),
  );
  final currentLocationRepository = CurrentLocationRepositoryImpl(
    const DeviceLocationDataSource(),
  );
  runApp(
    ClimaApp(
      onDispose: weatherDataSource.close,
      cubit: WeatherCubit(
        weatherRepository: weatherRepository,
        searchCities: SearchCities(weatherRepository),
        preferencesRepository: cityPreferencesRepository,
        toggleFavorite: const ToggleFavorite(),
        currentLocationRepository: currentLocationRepository,
      )..initialize(),
    ),
  );
}
