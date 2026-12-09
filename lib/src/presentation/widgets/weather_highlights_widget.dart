import 'package:flutter/material.dart';

import '../../domain/models/weather.dart';
import 'weather_metric_card.dart';

class WeatherHighlightsWidget extends StatelessWidget {
  const WeatherHighlightsWidget({super.key, required this.snapshot});

  final WeatherSnapshot snapshot;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: WeatherMetricCard(
          icon: Icons.water_drop_rounded,
          label: 'Humidity',
          value: '${snapshot.humidity}%',
          caption: 'Relative humidity',
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: WeatherMetricCard(
          icon: Icons.air_rounded,
          label: 'Wind',
          value: '${snapshot.windSpeed.round()} km/h',
          caption: 'Wind speed',
        ),
      ),
    ],
  );
}
