import 'package:flutter/material.dart';

abstract final class ClimaColors {
  static const ink = Color(0xFF152343);
  static const muted = Color(0xFF5E6B80);
  static const primary = Color(0xFF365FC9);
  static const canvas = Color(0xFFF4F7FC);
  static const surface = Colors.white;
  static const paleBlue = Color(0xFFEAF0FF);
  static const paleBlueBorder = Color(0xFFD6E1FF);
  static const warning = Color(0xFFFFF4DE);
  static const warningInk = Color(0xFF78510F);
}

abstract final class ClimaSpacing {
  static const xsmall = 4.0;
  static const small = 8.0;
  static const medium = 12.0;
  static const large = 16.0;
  static const xlarge = 24.0;
}

abstract final class ClimaRadii {
  static const control = 14.0;
  static const card = 20.0;
  static const prominent = 28.0;
}

abstract final class ClimaTextStyles {
  static const title = TextStyle(
    color: ClimaColors.ink,
    fontSize: 20,
    fontWeight: FontWeight.w700,
  );
  static const secondary = TextStyle(color: ClimaColors.muted, fontSize: 12);
  static const button = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
}

ThemeData buildClimaTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: ClimaColors.primary,
    brightness: Brightness.light,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ClimaColors.canvas,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: ClimaColors.canvas,
      foregroundColor: ClimaColors.ink,
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ClimaRadii.control),
        ),
        textStyle: ClimaTextStyles.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: ClimaTextStyles.button),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ClimaColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: ClimaSpacing.large,
        vertical: ClimaSpacing.medium,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(ClimaRadii.control),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(ClimaRadii.control),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(ClimaRadii.control),
        borderSide: const BorderSide(color: ClimaColors.primary, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ClimaColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ClimaRadii.control),
      ),
    ),
  );
}
