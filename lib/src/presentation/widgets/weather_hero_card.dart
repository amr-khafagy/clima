import 'package:flutter/material.dart';

import '../../domain/models/weather.dart';
import '../../state/weather_cubit.dart';

class WeatherHeroCard extends StatelessWidget {
  const WeatherHeroCard({
    super.key,
    required this.cubit,
    required this.snapshot,
  });

  final WeatherCubit cubit;
  final WeatherSnapshot snapshot;

  String _formatTemperature(double celsius) {
    final unit = cubit.state.temperatureUnit;
    return '${unit.fromCelsius(celsius).round()}${unit.symbol}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final blue = colors.primary;
    final w = snapshot;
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
            color: blue.withValues(alpha: .22),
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
}
