import 'package:flutter/material.dart';

import '../../domain/repositories/city_preferences_repository.dart';
import '../../state/weather_cubit.dart';

class TemperatureUnitSelector extends StatelessWidget {
  const TemperatureUnitSelector({super.key, required this.cubit});

  final WeatherCubit cubit;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          'Temperature unit',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      SegmentedButton<TemperatureUnit>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: TemperatureUnit.celsius, label: Text('\u00B0C')),
          ButtonSegment(
            value: TemperatureUnit.fahrenheit,
            label: Text('\u00B0F'),
          ),
        ],
        selected: {cubit.state.temperatureUnit},
        onSelectionChanged: (selection) =>
            cubit.setTemperatureUnit(selection.first),
      ),
    ],
  );
}
