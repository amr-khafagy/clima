import 'package:clima/src/domain/repositories/city_preferences_repository.dart';
import 'package:clima/src/state/weather_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../state/weather_cubit.dart';
import '../theme/clima_design.dart';
import '../widgets/weather_splash_screen.dart';
import 'weather_home.dart';

final _lightTheme = buildClimaTheme(Brightness.light);
final _darkTheme = buildClimaTheme(Brightness.dark);

class ClimaApp extends StatefulWidget {
  const ClimaApp({super.key, required this.cubit, this.onDispose});
  final WeatherCubit cubit;
  final VoidCallback? onDispose;

  @override
  State<ClimaApp> createState() => _ClimaAppState();
}

class _ClimaAppState extends State<ClimaApp> {
  @override
  void dispose() {
    widget.onDispose?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider<WeatherCubit>(
    create: (_) => widget.cubit,
    child: BlocSelector<WeatherCubit, WeatherState, AppThemeMode>(
      selector: (state) => state.themeMode,
      builder: (context, themeMode) => MaterialApp(
        title: 'Clima - weather app',
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: themeMode == AppThemeMode.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        home: BlocBuilder<WeatherCubit, WeatherState>(
          builder: (context, state) => state.initializing
              ? const WeatherSplashScreen()
              : const WeatherHome(),
        ),
      ),
    ),
  );
}
