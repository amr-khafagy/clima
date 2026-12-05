import 'dart:async';

import 'package:clima/src/state/weather_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../state/weather_cubit.dart';
import '../theme/clima_design.dart';
import 'status_panel.dart';

class CitySearchSheet extends StatefulWidget {
  const CitySearchSheet({super.key});

  @override
  State<CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<CitySearchSheet> {
  final _field = TextEditingController();
  Timer? _debounce;
  late final WeatherCubit _cubit;
  WeatherCubit get c => _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<WeatherCubit>();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cubit.cancelSearch();
    _field.dispose();
    super.dispose();
  }

  Widget _searchFeedback(BuildContext context) {
    if (!c.searching &&
        c.searchError == null &&
        MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const Center(
        child: Text('Type a city name.', style: ClimaTextStyles.secondary),
      );
    }
    if (c.searching) {
      return const Center(
        child: StatusPanel(
          icon: Icons.search_rounded,
          title: 'Searching cities',
          message: 'Looking for matching places…',
          loading: true,
          compact: true,
        ),
      );
    }
    if (c.searchError != null) {
      final noMatches =
          c.searchError == 'No cities found. Try another spelling.';
      return Center(
        child: StatusPanel(
          icon: noMatches ? Icons.search_off_rounded : Icons.cloud_off_rounded,
          title: noMatches ? 'No matching cities' : 'Search failed',
          message: c.searchError!,
          actionLabel: 'Try again',
          onAction: () => c.search(_field.text),
          compact: true,
        ),
      );
    }
    return const Center(
      child: StatusPanel(
        icon: Icons.travel_explore_rounded,
        title: 'Find a place',
        message: 'Search by city name to see its weather.',
        compact: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<WeatherCubit, WeatherState>(
    buildWhen: (previous, current) =>
        previous.searching != current.searching ||
        previous.searchResults != current.searchResults ||
        previous.searchError != current.searchError,
    builder: (context, _) {
      final colors = Theme.of(context).colorScheme;
      final media = MediaQuery.of(context);
      final keyboardHeight = media.viewInsets.bottom;
      final availableHeight =
          (media.size.height - keyboardHeight - media.padding.top).clamp(
            0.0,
            media.size.height,
          );
      final sheetHeight = availableHeight * (keyboardHeight > 0 ? .96 : .78);

      return Padding(
        padding: EdgeInsets.only(bottom: keyboardHeight),
        child: Container(
          height: sheetHeight,
          padding: const EdgeInsets.fromLTRB(22, 13, 22, 20),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9DFE9),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              SizedBox(height: keyboardHeight > 0 ? 10 : 20),
              Semantics(
                header: true,
                child: Text(
                  'Find a city',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (keyboardHeight == 0) ...[
                const SizedBox(height: 4),
                Text(
                  'Search the world by city name',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
              ] else
                const SizedBox(height: 8),
              TextField(
                controller: _field,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (value) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 450),
                    () => c.search(value),
                  );
                },
                decoration: InputDecoration(
                  labelText: 'Search city',
                  hintText: 'Try Tokyo, London, Cairo\u2026',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                  suffixIcon: c.searching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: c.searchResults.isEmpty
                    ? _searchFeedback(context)
                    : ListView.separated(
                        itemCount: c.searchResults.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, indent: 56),
                        itemBuilder: (context, index) {
                          final city = c.searchResults[index];
                          return Material(
                            color: Colors.transparent,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 3,
                              ),
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: colors.secondaryContainer,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: ExcludeSemantics(
                                  child: Icon(
                                    Icons.location_on_outlined,
                                    color: colors.primary,
                                    size: 20,
                                  ),
                                ),
                              ),
                              title: Text(
                                city.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                [city.admin1, city.country]
                                    .where(
                                      (value) =>
                                          value != null && value.isNotEmpty,
                                    )
                                    .join(', '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 11,
                                ),
                              ),
                              trailing: Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: colors.onSurfaceVariant,
                              ),
                              onTap: () async {
                                Navigator.pop(context);
                                await c.selectCity(city);
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
