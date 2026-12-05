import 'package:clima/src/state/weather_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/weather.dart';
import '../../domain/repositories/city_preferences_repository.dart';
import '../../state/weather_cubit.dart';
import '../theme/clima_design.dart';
import '../widgets/city_search_sheet.dart';
import '../widgets/saved_cities_widget.dart';
import '../widgets/status_panel.dart';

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
        home: const WeatherHome(),
      ),
    ),
  );
}

class WeatherHome extends StatefulWidget {
  const WeatherHome({super.key});

  @override
  State<WeatherHome> createState() => _WeatherHomeState();
}

class _WeatherHomeState extends State<WeatherHome> {
  int _tab = 0;
  WeatherCubit get c => context.read<WeatherCubit>();
  ColorScheme get colors => Theme.of(context).colorScheme;
  Color get _ink => colors.onSurface;
  Color get _muted => colors.onSurfaceVariant;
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
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
          children: [
            _topBar(),
            if (c.locationError != null) _locationErrorCard(),
            if (c.error != null && c.weather != null)
              _weatherUpdateWarning(c.error!, c.refresh, c.loading),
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
              _errorCard(c.error!, c.refresh),
            if (c.weather case final snapshot?) ...[
              if (snapshot.isStale) _staleWeatherNotice(snapshot),
              _hero(snapshot),
              const SizedBox(height: 22),
              _temperatureUnitSelector(),
              const SizedBox(height: 14),
              _sectionTitle('Next 24 hours', 'Temperature · rain chance'),
              const SizedBox(height: 12),
              _hourlyForecast(snapshot),
              const SizedBox(height: 23),
              _sectionTitle('This week', '7 day forecast'),
              const SizedBox(height: 12),
              _forecast(snapshot.forecast),
              const SizedBox(height: 23),
              _sectionTitle(
                'Today\u2019s highlights',
                'Local time \u00B7 ${_time(snapshot.updatedAt)}',
              ),
              const SizedBox(height: 12),
              _highlights(snapshot),
              const SizedBox(height: 15),
              Center(
                child: Text(
                  'Weather data by Open-Meteo',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _topBar() => Row(
    children: [
      IconButton.filledTonal(
        onPressed: c.toggleThemeMode,
        icon: Icon(
          c.state.themeMode == AppThemeMode.dark
              ? Icons.wb_sunny_rounded
              : Icons.dark_mode_rounded,
        ),
        style: IconButton.styleFrom(
          backgroundColor: colors.surface,
          foregroundColor: _blue,
          fixedSize: const Size(42, 42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        tooltip: c.state.themeMode == AppThemeMode.dark
            ? 'Switch to light mode'
            : 'Switch to dark mode',
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CLIMA',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: _ink,
              ),
            ),
            Text(
              'Your day, at a glance',
              style: TextStyle(fontSize: 11, color: _muted),
            ),
          ],
        ),
      ),
      IconButton.filledTonal(
        onPressed: () => _openSearch(context),
        icon: const Icon(Icons.search_rounded),
        style: IconButton.styleFrom(
          backgroundColor: colors.surface,
          foregroundColor: _ink,
        ),
        tooltip: 'Search city',
      ),
      IconButton.filledTonal(
        onPressed: c.locating ? null : _requestLocationWithRationale,
        icon: c.locating
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.my_location_rounded),
        style: IconButton.styleFrom(
          backgroundColor: colors.surface,
          foregroundColor: _blue,
        ),
        tooltip: c.locating ? 'Finding your location' : 'Use my location',
      ),
      IconButton.filledTonal(
        onPressed: c.weather == null ? null : _toggleSelectedFavorite,
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Icon(
            key: ValueKey(c.isFavorite(c.selectedCity)),
            c.isFavorite(c.selectedCity)
                ? Icons.bookmark_rounded
                : Icons.bookmark_add_outlined,
          ),
        ),
        style: IconButton.styleFrom(
          backgroundColor: colors.surface,
          foregroundColor: c.isFavorite(c.selectedCity) ? _blue : _ink,
        ),
        tooltip: c.isFavorite(c.selectedCity)
            ? 'Remove city from saved cities'
            : 'Save city',
      ),
    ],
  );

  Widget _hero(WeatherSnapshot w) {
    final description = WeatherDescription.fromCode(w.code);
    return Container(
      padding: const EdgeInsets.fromLTRB(23, 22, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF315FD2), Color(0xFF456CC9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _blue.withValues(alpha: .22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ExcludeSemantics(
                child: Icon(
                  Icons.location_on_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  w.city.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'NOW',
                style: TextStyle(
                  color: Colors.white,
                  letterSpacing: 1.4,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatTemperature(w.temperature),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 76,
                        height: .98,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -4,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      description.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Feels like ${_formatTemperature(w.feelsLike)}',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  description.icon,
                  style: const TextStyle(fontSize: 64),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _staleWeatherNotice(WeatherSnapshot snapshot) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: colors.secondaryContainer,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(Icons.cloud_off_outlined, color: colors.onSecondaryContainer),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Offline forecast · Last updated ${_time(snapshot.updatedAt)}. '
            'This data may be outdated.',
            style: TextStyle(
              color: colors.onSecondaryContainer,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _sectionTitle(String title, String trailing) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      Text(trailing, style: TextStyle(color: _muted, fontSize: 10)),
    ],
  );

  Widget _forecast(List<ForecastDay> days) => SizedBox(
    height: 133,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: days.length,
      separatorBuilder: (_, _) => const SizedBox(width: 9),
      itemBuilder: (context, index) {
        final day = days[index];
        return Container(
          width: 73,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: index == 0 ? colors.secondaryContainer : colors.surface,
            borderRadius: BorderRadius.circular(18),
            border: index == 0 ? Border.all(color: colors.outline) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                index == 0 ? 'Today' : _weekday(day.date),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: index == 0 ? _blue : _muted,
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  WeatherDescription.fromCode(day.code).icon,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              Text(
                '${_formatTemperature(day.max)}  ${_formatTemperature(day.min)}',
                style: TextStyle(
                  color: _ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: Icon(Icons.water_drop, size: 10, color: _blue),
                  ),
                  Text(
                    ' ${day.precipitation}%',
                    style: TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _hourlyForecast(WeatherSnapshot snapshot) {
    final hours = snapshot.hourlyForecast
        .where((hour) => !hour.time.isBefore(snapshot.updatedAt))
        .take(24)
        .toList(growable: false);
    if (hours.isEmpty) {
      return StatusPanel(
        icon: Icons.schedule_outlined,
        title: 'Hourly forecast unavailable',
        message: 'There are no upcoming hourly readings for this location.',
        compact: true,
      );
    }

    return SizedBox(
      height: 137,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: hours.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final hour = hours[index];
          final isCurrentHour = index == 0;
          final foreground = isCurrentHour
              ? colors.onSecondaryContainer
              : colors.onSurface;
          return Semantics(
            label:
                '${_hourLabel(hour.time)}, ${_formatTemperature(hour.temperature)}, '
                '${hour.precipitationProbability}% chance of rain',
            child: Container(
              width: 78,
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
              decoration: BoxDecoration(
                color: isCurrentHour
                    ? colors.secondaryContainer
                    : colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isCurrentHour ? colors.outline : colors.surface,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _hourLabel(hour.time),
                    style: TextStyle(
                      color: foreground,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  ExcludeSemantics(
                    child: Icon(
                      _weatherIcon(hour.code),
                      color: colors.primary,
                      size: 24,
                    ),
                  ),
                  Text(
                    _formatTemperature(hour.temperature),
                    style: TextStyle(
                      color: foreground,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.water_drop_outlined,
                        color: colors.onSurfaceVariant,
                        size: 11,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${hour.precipitationProbability}%',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _weatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny_outlined;
    if (code <= 3) return Icons.cloud_outlined;
    if (code == 45 || code == 48) return Icons.foggy;
    if (code <= 67 || (code >= 80 && code <= 82)) {
      return Icons.water_drop_outlined;
    }
    if ((code >= 71 && code <= 77) || (code >= 85 && code <= 86)) {
      return Icons.ac_unit;
    }
    if (code >= 95) return Icons.thunderstorm_outlined;
    return Icons.cloud_outlined;
  }

  String _hourLabel(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:00';

  Widget _temperatureUnitSelector() => Row(
    children: [
      Expanded(
        child: Text(
          'Temperature unit',
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      SegmentedButton<TemperatureUnit>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: TemperatureUnit.celsius, label: Text('°C')),
          ButtonSegment(value: TemperatureUnit.fahrenheit, label: Text('°F')),
        ],
        selected: {c.state.temperatureUnit},
        onSelectionChanged: (selection) =>
            c.setTemperatureUnit(selection.first),
      ),
    ],
  );

  String _formatTemperature(double celsius) {
    final value = c.state.temperatureUnit.fromCelsius(celsius).round();
    return '$value${c.state.temperatureUnit.symbol}';
  }

  Widget _highlights(WeatherSnapshot w) => Row(
    children: [
      Expanded(
        child: _metric(
          Icons.water_drop_rounded,
          'Humidity',
          '${w.humidity}%',
          'Relative humidity',
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _metric(
          Icons.air_rounded,
          'Wind',
          '${w.windSpeed.round()} km/h',
          'Wind speed',
        ),
      ),
    ],
  );

  Widget _metric(IconData icon, String label, String value, String caption) =>
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(19),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _blue, size: 18),
            const SizedBox(height: 13),
            Text(label, style: TextStyle(color: _muted, fontSize: 11)),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(caption, style: TextStyle(color: _muted, fontSize: 9)),
          ],
        ),
      );

  Widget _errorCard(String message, Future<void> Function() retry) => Padding(
    padding: const EdgeInsets.only(top: ClimaSpacing.xlarge),
    child: StatusPanel(
      icon: Icons.cloud_off_rounded,
      title: 'Could not load the forecast',
      message: message,
      actionLabel: 'Try again',
      onAction: retry,
    ),
  );

  Widget _weatherUpdateWarning(
    String message,
    Future<void> Function() retry,
    bool loading,
  ) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: colors.tertiaryContainer,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          color: Color(0xFF9A6815),
          size: 18,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            message,
            style: TextStyle(color: colors.onTertiaryContainer, fontSize: 11),
          ),
        ),
        IconButton(
          tooltip: 'Retry',
          onPressed: loading ? null : retry,
          icon: loading
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
          color: colors.onTertiaryContainer,
          visualDensity: VisualDensity.compact,
        ),
      ],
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

  Widget _locationErrorCard() {
    final action = c.state.locationRecoveryAction;
    final heading = switch (action) {
      LocationRecoveryAction.appSettings => 'Allow location access',
      LocationRecoveryAction.locationSettings => 'Turn on Location services',
      LocationRecoveryAction.retry || null => 'Location unavailable',
    };
    final actionLabel = switch (action) {
      LocationRecoveryAction.appSettings => 'Open app settings',
      LocationRecoveryAction.locationSettings => 'Location settings',
      LocationRecoveryAction.retry || null => null,
    };

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_off_outlined,
                color: colors.onTertiaryContainer,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: TextStyle(
                        color: colors.onTertiaryContainer,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      c.locationError!,
                      style: TextStyle(
                        color: colors.onTertiaryContainer,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: c.locating ? null : _requestLocationWithRationale,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
              if (actionLabel != null)
                TextButton.icon(
                  onPressed: action == LocationRecoveryAction.appSettings
                      ? c.openAppSettings
                      : c.openLocationSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: Text(actionLabel),
                ),
              TextButton.icon(
                onPressed: () => _openSearch(context),
                icon: const Icon(Icons.search_rounded),
                label: const Text('Search a city'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _weekday(DateTime date) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];
String _time(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
