import 'dart:math' as math;

import 'package:clima/src/presentation/theme/clima_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'light and dark text colors meet WCAG AA contrast on their surfaces',
    () {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        final scheme = buildClimaTheme(brightness).colorScheme;
        expect(
          _contrast(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(scheme.onSurfaceVariant, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(scheme.onSecondaryContainer, scheme.secondaryContainer),
          greaterThanOrEqualTo(4.5),
        );
      }
    },
  );
}

double _contrast(Color foreground, Color background) {
  double luminance(Color color) {
    double linear(double channel) => channel <= .04045
        ? channel / 12.92
        : math.pow((channel + .055) / 1.055, 2.4).toDouble();

    return .2126 * linear(color.r) +
        .7152 * linear(color.g) +
        .0722 * linear(color.b);
  }

  final a = luminance(foreground);
  final b = luminance(background);
  return (a > b ? a + .05 : b + .05) / (a > b ? b + .05 : a + .05);
}
