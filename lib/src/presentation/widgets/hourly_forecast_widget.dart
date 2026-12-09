import 'package:flutter/material.dart';

import '../../domain/models/weather.dart';
import '../../state/weather_cubit.dart';
import 'status_panel.dart';

class HourlyForecastWidget extends StatefulWidget {
  const HourlyForecastWidget({
    super.key,
    required this.cubit,
    required this.snapshot,
  });

  final WeatherCubit cubit;
  final WeatherSnapshot snapshot;

  @override
  State<HourlyForecastWidget> createState() => _HourlyForecastWidgetState();
}

class _HourlyForecastWidgetState extends State<HourlyForecastWidget> {
  WeatherCubit get c => widget.cubit;
  ColorScheme get colors => Theme.of(context).colorScheme;

  @override
  Widget build(BuildContext context) {
    final hours = widget.snapshot.hourlyForecast
        .where((hour) => !hour.time.isBefore(widget.snapshot.updatedAt))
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

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return SizedBox(
      height: 137 * textScale,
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
              width: 78 * textScale,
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

  String _formatTemperature(double celsius) {
    final unit = c.state.temperatureUnit;
    return '${unit.fromCelsius(celsius).round()}${unit.symbol}';
  }
}
