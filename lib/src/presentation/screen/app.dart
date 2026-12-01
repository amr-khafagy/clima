import 'package:clima/src/state/weather_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/weather.dart';
import '../../state/weather_cubit.dart';
import '../widgets/city_search_sheet.dart';
import '../widgets/saved_cities_widget.dart';

const _ink = Color(0xFF152343);
const _muted = Color(0xFF5E6B80);
const _blue = Color(0xFF365FC9);
const _canvas = Color(0xFFF4F7FC);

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
    child: MaterialApp(
      title: 'Clima',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _canvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _blue,
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: _canvas,
          foregroundColor: _ink,
          elevation: 0,
        ),
      ),
      home: const WeatherHome(),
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

  @override
  Widget build(BuildContext context) => BlocBuilder<WeatherCubit, WeatherState>(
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
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFEAF0FF),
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
                child: Center(child: CircularProgressIndicator()),
              ),
            if (c.error != null && c.weather == null)
              _errorCard(c.error!, c.refresh),
            if (c.weather case final snapshot?) ...[
              _hero(snapshot),
              const SizedBox(height: 22),
              _sectionTitle('This week', '7 day forecast'),
              const SizedBox(height: 12),
              _forecast(snapshot.forecast),
              const SizedBox(height: 23),
              _sectionTitle(
                'TodayÃ¢â‚¬â„¢s highlights',
                'Local time Ã‚Â· ${_time(snapshot.updatedAt)}',
              ),
              const SizedBox(height: 12),
              _highlights(snapshot),
              const SizedBox(height: 15),
              const Center(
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
      ExcludeSemantics(
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.wb_sunny_rounded, color: _blue),
        ),
      ),
      const SizedBox(width: 11),
      const Expanded(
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
          backgroundColor: Colors.white,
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
          backgroundColor: Colors.white,
          foregroundColor: _blue,
        ),
        tooltip: 'Use my location',
      ),
      IconButton.filledTonal(
        onPressed: c.weather == null
            ? null
            : () => c.toggleFavorite(c.selectedCity),
        icon: Icon(
          c.isFavorite(c.selectedCity)
              ? Icons.bookmark_rounded
              : Icons.bookmark_add_outlined,
        ),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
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
              const Text(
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
                      '${w.temperature.round()}Â°',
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
                      'Feels like ${w.feelsLike.round()}°',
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

  Widget _sectionTitle(String title, String trailing) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      Text(trailing, style: const TextStyle(color: _muted, fontSize: 10)),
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
            color: index == 0 ? const Color(0xFFEAF0FF) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: index == 0
                ? Border.all(color: const Color(0xFFD6E1FF))
                : null,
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
                '${day.max.round()}Â°  ${day.min.round()}Â°',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const ExcludeSemantics(
                    child: Icon(Icons.water_drop, size: 10, color: _blue),
                  ),
                  Text(
                    ' ${day.precipitation}%',
                    style: const TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );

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
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _blue, size: 18),
            const SizedBox(height: 13),
            Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(caption, style: const TextStyle(color: _muted, fontSize: 9)),
          ],
        ),
      );

  Widget _errorCard(String message, Future<void> Function() retry) => Container(
    margin: const EdgeInsets.only(top: 35),
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      children: [
        const Icon(Icons.cloud_off_rounded, color: _blue, size: 38),
        const SizedBox(height: 10),
        const Text(
          'Couldnâ€™t load the forecast',
          style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: retry,
          icon: const Icon(Icons.refresh),
          label: const Text('Try again'),
        ),
      ],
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
      color: const Color(0xFFFFF4DE),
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
            style: const TextStyle(color: Color(0xFF78510F), fontSize: 11),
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
          color: const Color(0xFF78510F),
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

  bool _locationRationaleAccepted = false;

  Future<void> _requestLocationWithRationale() async {
    if (!_locationRationaleAccepted) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          icon: const Icon(Icons.my_location_rounded, color: _blue),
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
    final actionLabel = switch (action) {
      LocationRecoveryAction.appSettings => 'Open app settings',
      LocationRecoveryAction.locationSettings => 'Location settings',
      LocationRecoveryAction.retry || null => null,
    };

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_off_outlined, color: _ink, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  c.locationError!,
                  style: const TextStyle(color: _ink, fontSize: 13),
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
