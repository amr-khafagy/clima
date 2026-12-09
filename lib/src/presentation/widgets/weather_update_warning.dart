import 'package:flutter/material.dart';

class WeatherUpdateWarning extends StatelessWidget {
  const WeatherUpdateWarning({
    super.key,
    required this.message,
    required this.onRetry,
    required this.loading,
  });

  final String message;
  final Future<void> Function() onRetry;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: Color(0xFF9A6815),
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.onTertiaryContainer, fontSize: 11),
            ),
          ),
          IconButton(
            tooltip: 'Retry',
            onPressed: loading ? null : onRetry,
            icon: loading
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            color: colors.onTertiaryContainer,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
