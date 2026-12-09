import 'package:flutter/material.dart';

import '../theme/clima_design.dart';
import 'status_panel.dart';

class ForecastErrorCard extends StatelessWidget {
  const ForecastErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: ClimaSpacing.xlarge),
    child: StatusPanel(
      icon: Icons.cloud_off_rounded,
      title: 'Could not load the forecast',
      message: message,
      actionLabel: 'Try again',
      onAction: onRetry,
    ),
  );
}
