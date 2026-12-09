import 'package:flutter/material.dart';

import '../../state/weather_state.dart';

class LocationErrorCard extends StatelessWidget {
  const LocationErrorCard({
    super.key,
    required this.message,
    required this.action,
    required this.locating,
    required this.onRetry,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
    required this.onSearch,
  });

  final String message;
  final LocationRecoveryAction? action;
  final bool locating;
  final VoidCallback onRetry;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final heading = switch (action) {
      LocationRecoveryAction.appSettings => 'Allow location access',
      LocationRecoveryAction.locationSettings => 'Turn on Location services',
      LocationRecoveryAction.retry || null => 'Location unavailable',
    };
    final actionLabel = switch (action) {
      LocationRecoveryAction.appSettings => 'Open app settings',
      LocationRecoveryAction.locationSettings => 'Location settings',
      LocationRecoveryAction.retry || null => null,
    };

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_off_outlined,
                color: colors.onTertiaryContainer,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: TextStyle(
                        color: colors.onTertiaryContainer,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      message,
                      style: TextStyle(
                        color: colors.onTertiaryContainer,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: locating ? null : onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
              if (actionLabel != null)
                TextButton.icon(
                  onPressed: action == LocationRecoveryAction.appSettings
                      ? onOpenAppSettings
                      : onOpenLocationSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: Text(actionLabel),
                ),
              TextButton.icon(
                onPressed: onSearch,
                icon: const Icon(Icons.search_rounded),
                label: const Text('Search a city'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
