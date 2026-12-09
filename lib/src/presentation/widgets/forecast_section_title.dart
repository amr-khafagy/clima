import 'package:flutter/material.dart';

class ForecastSectionTitle extends StatelessWidget {
  const ForecastSectionTitle({
    super.key,
    required this.title,
    required this.trailing,
  });

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final titleText = Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
        final trailingText = Text(
          trailing,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
        );

        if (constraints.maxWidth < 360 || textScale > 1.15) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleText,
              const SizedBox(height: 3),
              Align(alignment: Alignment.centerRight, child: trailingText),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: titleText),
            const SizedBox(width: 8),
            Flexible(child: trailingText),
          ],
        );
      },
    );
  }
}
