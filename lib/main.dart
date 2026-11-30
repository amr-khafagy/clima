import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/presentation/screen/app.dart';
import 'src/data/datasources/city_preferences_data_source.dart';
import 'src/data/datasources/device_location_data_source.dart';
import 'src/data/datasources/weather_remote_data_source.dart';
import 'src/data/repositories/city_preferences_repository_impl.dart';
import 'src/data/repositories/current_location_repository_impl.dart';
import 'src/data/repositories/weather_repository_impl.dart';
import 'src/domain/usecases/city_preferences_use_cases.dart';
import 'src/domain/usecases/location_use_cases.dart';
import 'src/domain/usecases/weather_use_cases.dart';
import 'src/state/weather_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final weatherDataSource = WeatherRemoteDataSource();
  final weatherRepository = WeatherRepositoryImpl(weatherDataSource);
  final cityPreferencesRepository = CityPreferencesRepositoryImpl(
    CityPreferencesDataSource(preferences),
  );
  final currentLocationRepository = CurrentLocationRepositoryImpl(
    DeviceLocationDataSource(preferences),
  );
  runApp(
    ClimaApp(
      onDispose: weatherDataSource.close,
      cubit: WeatherCubit(
        getWeather: GetWeather(weatherRepository),
        searchCities: SearchCities(weatherRepository),
        loadPreferences: LoadCityPreferences(cityPreferencesRepository),
        saveSelectedCity: SaveSelectedCity(cityPreferencesRepository),
        saveFavoriteCities: SaveFavoriteCities(cityPreferencesRepository),
        getCurrentLocation: GetCurrentLocation(currentLocationRepository),
      )..initialize(),
    ),
  );
}
