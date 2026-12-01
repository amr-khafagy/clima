import 'package:flutter/material.dart';

import '../../domain/models/weather.dart';
import '../../state/weather_cubit.dart';
import '../theme/clima_design.dart';
import 'status_panel.dart';

class SavedCitiesWidget extends StatelessWidget {
  const SavedCitiesWidget({
    super.key,
    required this.cubit,
    required this.onSearch,
    required this.onCitySelected,
  });
  final WeatherCubit cubit;
  final VoidCallback onSearch;
  final VoidCallback onCitySelected;
  WeatherCubit get c => cubit;

  void _removeFavorite(BuildContext context, City city) {
    c.toggleFavorite(city);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${city.name} removed'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => c.toggleFavorite(city),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Saved places',
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Keep an eye on the cities you love',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => onSearch(),
                    icon: const Icon(Icons.add_rounded),
                    tooltip: 'Search cities',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (c.favorites.isEmpty)
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: ClimaSpacing.large,
                            ),
                            child: StatusPanel(
                              icon: Icons.bookmark_add_outlined,
                              title: 'No saved cities yet',
                              message: 'Search for a place and tap the bookmark icon.',
                              actionLabel: 'Search cities',
                              onAction: onSearch,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: c.favorites.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final city = c.favorites[index];
                      final isCurrent =
                          city.latitude == c.selectedCity.latitude &&
                          city.longitude == c.selectedCity.longitude;
                      return Material(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(19),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(19),
                          onTap: () async {
                            await c.selectCity(city);
                            onCitySelected();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: colors.secondaryContainer,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.location_on_outlined,
                                    color: colors.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        city.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: colors.onSurface,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        city.country,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: colors.onSurfaceVariant,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isCurrent)
                                  Text(
                                    'CURRENT',
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontSize: 9,
                                      letterSpacing: 1,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                IconButton(
                                  onPressed: () =>
                                      _removeFavorite(context, city),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: colors.onSurfaceVariant,
                                    size: 18,
                                  ),
                                  tooltip:
                                      'Remove ${city.name} from saved cities',
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
