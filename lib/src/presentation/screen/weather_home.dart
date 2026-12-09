import 'package:clima/src/state/weather_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../state/weather_cubit.dart';
import '../widgets/city_search_sheet.dart';
import '../widgets/forecast_error_card.dart';
import '../widgets/location_error_card.dart';
import '../widgets/weather_update_warning.dart';
import '../widgets/saved_cities_widget.dart';
import '../widgets/status_panel.dart';
import '../widgets/weather_forecast_sections.dart';
import '../widgets/weather_home_header.dart';

class WeatherHome extends StatefulWidget {
  const WeatherHome({super.key});

  @override
  State<WeatherHome> createState() => _WeatherHomeState();
}

class _WeatherHomeState extends State<WeatherHome> {
  int _tab = 0;
  WeatherCubit get c => context.read<WeatherCubit>();
  ColorScheme get colors => Theme.of(context).colorScheme;
  Color get _blue => colors.primary;

  @override
  Widget build(BuildContext context) => BlocBuilder<WeatherCubit, WeatherState>(
    buildWhen: (previous, current) =>
        previous.selectedCity != current.selectedCity ||
        previous.weather != current.weather ||
        previous.favorites != current.favorites ||
        previous.loading != current.loading ||
        previous.error != current.error ||
        previous.locating != current.locating ||
        previous.locationError != current.locationError ||
        previous.locationRecoveryAction != current.locationRecoveryAction ||
        previous.temperatureUnit != current.temperatureUnit,
    builder: (context, _) => Scaffold(
      body: SafeArea(
        child: _tab == 0
            ? _buildHome()
            : SavedCitiesWidget(
                cubit: c,
                onSearch: () => _openSearch(context),
                onCitySelected: () => setState(() => _tab = 0),
              ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: colors.surface,
        indicatorColor: colors.secondaryContainer,
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Weather',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline_rounded),
            label: 'Saved',
          ),
        ],
      ),
    ),
  );

  Widget _buildHome() => RefreshIndicator(
    onRefresh: c.refresh,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
          children: [
            WeatherHomeHeader(
              cubit: c,
              onSearch: () => _openSearch(context),
              onLocate: _requestLocationWithRationale,
              onToggleFavorite: _toggleSelectedFavorite,
            ),
            if (c.locationError != null)
              LocationErrorCard(
                message: c.locationError!,
                action: c.state.locationRecoveryAction,
                locating: c.locating,
                onRetry: _requestLocationWithRationale,
                onOpenAppSettings: c.openAppSettings,
                onOpenLocationSettings: c.openLocationSettings,
                onSearch: () => _openSearch(context),
              ),
            if (c.error != null && c.weather != null)
              WeatherUpdateWarning(
                message: c.error!,
                onRetry: c.refresh,
                loading: c.loading,
              ),
            const SizedBox(height: 22),
            if (c.loading && c.weather == null)
              const SizedBox(
                height: 440,
                child: Center(
                  child: StatusPanel(
                    icon: Icons.cloud_download_outlined,
                    title: 'Loading weather',
                    message: 'Getting the latest forecast for your city.',
                    loading: true,
                  ),
                ),
              ),
            if (c.error != null && c.weather == null)
              ForecastErrorCard(message: c.error!, onRetry: c.refresh),
            if (c.weather case final snapshot?)
              WeatherForecastSections(cubit: c, snapshot: snapshot),
          ],
        ),
      ),
    ),
  );

  void _openSearch(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CitySearchSheet(),
    );
  }

  void _toggleSelectedFavorite() {
    final wasFavorite = c.isFavorite(c.selectedCity);
    final city = c.selectedCity;
    c.toggleFavorite(city);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasFavorite ? '${city.name} removed' : '${city.name} saved',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => c.toggleFavorite(city),
          ),
        ),
      );
  }

  bool _locationRationaleAccepted = false;

  Future<void> _requestLocationWithRationale() async {
    if (!_locationRationaleAccepted) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          icon: Icon(Icons.my_location_rounded, color: _blue),
          title: const Text('Use your location?'),
          content: const Text(
            'Clima uses your device location to show the weather near you. '
            'Your coordinates are used to find the local forecast. You can '
            'also search for a city instead.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      _locationRationaleAccepted = true;
    }
    await c.useCurrentLocation();
  }
}
