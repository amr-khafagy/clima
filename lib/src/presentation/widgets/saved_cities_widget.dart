import 'package:flutter/material.dart';

import '../../state/weather_cubit.dart';

const _ink = Color(0xFF152343);
const _muted = Color(0xFF5E6B80);
const _blue = Color(0xFF365FC9);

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

  @override
  Widget build(BuildContext context) => Center(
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
                        child: const Text(
                          'Saved places',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Keep an eye on the cities you love',
                        style: TextStyle(color: _muted, fontSize: 12),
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 78,
                              height: 78,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEAF0FF),
                                shape: BoxShape.circle,
                              ),
                              child: const ExcludeSemantics(
                                child: Icon(
                                  Icons.bookmark_add_outlined,
                                  color: _blue,
                                  size: 32,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'No saved cities yet',
                              style: TextStyle(
                                color: _ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Search for a place and tap the bookmark icon.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: _muted, fontSize: 12),
                            ),
                          ],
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
                      color: Colors.white,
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
                                  color: const Color(0xFFEAF0FF),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.location_on_outlined,
                                  color: _blue,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      city.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _ink,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      city.country,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isCurrent)
                                const Text(
                                  'CURRENT',
                                  style: TextStyle(
                                    color: _blue,
                                    fontSize: 9,
                                    letterSpacing: 1,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              IconButton(
                                onPressed: () => c.toggleFavorite(city),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: _muted,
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
