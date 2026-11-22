import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/presentation/screeb/app.dart';
import 'src/data/datasources/city_preferences_data_source.dart';
import 'src/data/datasources/weather_remote_data_source.dart';
import 'src/data/repositories/city_preferences_repository_impl.dart';
import 'src/data/repositories/weather_repository_impl.dart';
import 'src/domain/usecases/city_preferences_use_cases.dart';
import 'src/domain/usecases/weather_use_cases.dart';
import 'src/state/weather_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final weatherRepository = WeatherRepositoryImpl(WeatherRemoteDataSource());
  final cityPreferencesRepository = CityPreferencesRepositoryImpl(
    CityPreferencesDataSource(preferences),
  );
  runApp(
    ClimaApp(
      cubit: WeatherCubit(
        getWeather: GetWeather(weatherRepository),
        searchCities: SearchCities(weatherRepository),
        loadPreferences: LoadCityPreferences(cityPreferencesRepository),
        saveSelectedCity: SaveSelectedCity(cityPreferencesRepository),
        saveFavoriteCities: SaveFavoriteCities(cityPreferencesRepository),
      )..initialize(),
    ),
  );
}
