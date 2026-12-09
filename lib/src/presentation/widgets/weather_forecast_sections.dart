import 'package:flutter/material.dart';

import '../../domain/models/weather.dart';
import '../../state/weather_cubit.dart';
import 'daily_forecast_widget.dart';
import 'forecast_section_title.dart';
import 'hourly_forecast_widget.dart';
import 'temperature_unit_selector.dart';
import 'weather_hero_card.dart';
import 'weather_highlights_widget.dart';
import 'weather_stale_notice.dart';

class WeatherForecastSections extends StatelessWidget {
  const WeatherForecastSections({
    super.key,
    required this.cubit,
    required this.snapshot,
  });

  final WeatherCubit cubit;
  final WeatherSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final updatedAt = snapshot.updatedAt;
    final updatedTime =
        '${updatedAt.hour.toString().padLeft(2, '0')}:${updatedAt.minute.toString().padLeft(2, '0')}';

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= 960
          ? _wideLayout(context, updatedTime)
          : _compactLayout(context, updatedTime),
    );
  }

  Widget _wideLayout(BuildContext context, String updatedTime) => Column(
    children: [
      if (snapshot.isStale) WeatherStaleNotice(snapshot: snapshot),
      WeatherHeroCard(cubit: cubit, snapshot: snapshot),
      const SizedBox(height: 28),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ForecastSectionTitle(
                  title: 'Next 24 hours',
                  trailing: 'Temperature \u00B7 rain chance',
                ),
                const SizedBox(height: 12),
                HourlyForecastWidget(cubit: cubit, snapshot: snapshot),
                const SizedBox(height: 25),
                const ForecastSectionTitle(
                  title: 'This week',
                  trailing: '7 day forecast',
                ),
                const SizedBox(height: 12),
                DailyForecastWidget(cubit: cubit, days: snapshot.forecast),
              ],
            ),
          ),
          const SizedBox(width: 28),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TemperatureUnitSelector(cubit: cubit),
                const SizedBox(height: 20),
                ForecastSectionTitle(
                  title: 'Today\u2019s highlights',
                  trailing: 'Local time \u00B7 $updatedTime',
                ),
                const SizedBox(height: 12),
                WeatherHighlightsWidget(snapshot: snapshot),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      _attribution(context),
    ],
  );

  Widget _compactLayout(BuildContext context, String updatedTime) => Column(
    children: [
      if (snapshot.isStale) WeatherStaleNotice(snapshot: snapshot),
      WeatherHeroCard(cubit: cubit, snapshot: snapshot),
      const SizedBox(height: 22),
      TemperatureUnitSelector(cubit: cubit),
      const SizedBox(height: 14),
      const ForecastSectionTitle(
        title: 'Next 24 hours',
        trailing: 'Temperature \u00B7 rain chance',
      ),
      const SizedBox(height: 12),
      HourlyForecastWidget(cubit: cubit, snapshot: snapshot),
      const SizedBox(height: 23),
      const ForecastSectionTitle(
        title: 'This week',
        trailing: '7 day forecast',
      ),
      const SizedBox(height: 12),
      DailyForecastWidget(cubit: cubit, days: snapshot.forecast),
      const SizedBox(height: 23),
      ForecastSectionTitle(
        title: 'Today\u2019s highlights',
        trailing: 'Local time \u00B7 $updatedTime',
      ),
      const SizedBox(height: 12),
      WeatherHighlightsWidget(snapshot: snapshot),
      const SizedBox(height: 15),
      _attribution(context),
    ],
  );

  Widget _attribution(BuildContext context) => Center(
    child: Text(
      'Weather data by Open-Meteo',
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 11,
      ),
    ),
  );
}
