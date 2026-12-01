import 'package:flutter/material.dart';

import '../theme/clima_design.dart';

class StatusPanel extends StatelessWidget {
  const StatusPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.loading = false,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool loading;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(compact ? ClimaSpacing.small : ClimaSpacing.xlarge),
    decoration: BoxDecoration(
      color: ClimaColors.surface,
      borderRadius: BorderRadius.circular(ClimaRadii.card),
    ),
    child: compact ? _compactContent() : _regularContent(),
  );

  Widget _compactContent() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          if (loading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(icon, color: ClimaColors.primary, size: 20),
          const SizedBox(width: ClimaSpacing.small),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: ClimaColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: ClimaSpacing.xsmall),
                Text(
                  message,
                  style: const TextStyle(
                    color: ClimaColors.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      if (actionLabel != null && onAction != null) ...[
        const SizedBox(height: ClimaSpacing.xsmall),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: loading ? null : onAction,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(actionLabel!),
          ),
        ),
      ],
    ],
  );

  Widget _regularContent() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (loading)
        const SizedBox(
          width: 30,
          height: 30,
          child: CircularProgressIndicator(strokeWidth: 3),
        )
      else
        Icon(icon, color: ClimaColors.primary, size: 34),
      const SizedBox(height: ClimaSpacing.medium),
      Text(title, textAlign: TextAlign.center, style: ClimaTextStyles.title),
      const SizedBox(height: ClimaSpacing.xsmall),
      Text(
        message,
        textAlign: TextAlign.center,
        style: ClimaTextStyles.secondary,
      ),
      if (actionLabel != null && onAction != null) ...[
        const SizedBox(height: ClimaSpacing.medium),
        FilledButton.icon(
          onPressed: loading ? null : onAction,
          icon: loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
          label: Text(actionLabel!),
        ),
      ],
    ],
  );
}
