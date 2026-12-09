import 'package:flutter/material.dart';

import '../../domain/repositories/city_preferences_repository.dart';
import '../../state/weather_cubit.dart';

class WeatherHomeHeader extends StatelessWidget {
  const WeatherHomeHeader({
    super.key,
    required this.cubit,
    required this.onSearch,
    required this.onLocate,
    required this.onToggleFavorite,
  });

  final WeatherCubit cubit;
  final VoidCallback onSearch;
  final VoidCallback onLocate;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final c = cubit;
    final colors = Theme.of(context).colorScheme;
    final ink = colors.onSurface;
    final muted = colors.onSurfaceVariant;
    final blue = colors.primary;
    return Row(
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
            foregroundColor: blue,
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
                  color: ink,
                ),
              ),
              Text(
                'Your day, at a glance',
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: () => onSearch(),
          icon: const Icon(Icons.search_rounded),
          style: IconButton.styleFrom(
            backgroundColor: colors.surface,
            foregroundColor: ink,
          ),
          tooltip: 'Search city',
        ),
        IconButton.filledTonal(
          onPressed: c.locating ? null : onLocate,
          icon: c.locating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location_rounded),
          style: IconButton.styleFrom(
            backgroundColor: colors.surface,
            foregroundColor: blue,
          ),
          tooltip: c.locating ? 'Finding your location' : 'Use my location',
        ),
        IconButton.filledTonal(
          onPressed: c.weather == null ? null : onToggleFavorite,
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
            foregroundColor: c.isFavorite(c.selectedCity) ? blue : ink,
          ),
          tooltip: c.isFavorite(c.selectedCity)
              ? 'Remove city from saved cities'
              : 'Save city',
        ),
      ],
    );
  }
}
