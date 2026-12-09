import 'package:flutter/material.dart';

import '../../domain/models/weather.dart';
import '../../state/weather_cubit.dart';

class DailyForecastWidget extends StatefulWidget {
  const DailyForecastWidget({
    super.key,
    required this.cubit,
    required this.days,
  });

  final WeatherCubit cubit;
  final List<ForecastDay> days;

  @override
  State<DailyForecastWidget> createState() => _DailyForecastWidgetState();
}

class _DailyForecastWidgetState extends State<DailyForecastWidget> {
  WeatherCubit get c => widget.cubit;
  ColorScheme get colors => Theme.of(context).colorScheme;
  Color get _ink => colors.onSurface;
  Color get _muted => colors.onSurfaceVariant;
  Color get _blue => colors.primary;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return SizedBox(
      height: 133 * textScale,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: widget.days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final day = widget.days[index];
          return Container(
            width: 73 * textScale,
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
  }

  String _weekday(DateTime date) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];

  String _formatTemperature(double celsius) {
    final unit = c.state.temperatureUnit;
    return '${unit.fromCelsius(celsius).round()}${unit.symbol}';
  }
}
