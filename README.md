# Clima

[![CI](https://github.com/amr-khafagy/clima/actions/workflows/ci.yml/badge.svg)](https://github.com/amr-khafagy/clima/actions/workflows/ci.yml)

Clima is a Flutter weather app for checking current conditions and forecasts by city. Search for places around the world, save favorite cities, and keep using the latest saved forecast when the network is unavailable.

This project demonstrates a layered Flutter architecture, API integration with Dio, resilient asynchronous state handling, local persistence, and automated unit and widget tests.

[Try the web demo](https://amr-khafagy.github.io/clima/)

## Download

[Download the Android APK (v1.0.0)](https://github.com/amr-khafagy/clima/releases/latest/download/clima-v1.0.0.apk) - arm64 release build signed with the debug key, so allow installs from unknown sources. Not on Google Play.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/3-home-24h-dark.jpg" width="170" alt="Home screen with 24-hour forecast, dark theme"><br><sub>Home, next 24 hours (dark)</sub></td>
    <td align="center"><img src="docs/screenshots/4-home-24h-light.jpg" width="170" alt="Home screen with 24-hour forecast, light theme"><br><sub>Home, next 24 hours (light)</sub></td>
    <td align="center"><img src="docs/screenshots/56-location-dialog.jpg" width="170" alt="Location prompt"><br><sub>Location prompt</sub></td>
    <td align="center"><img src="docs/screenshots/52-search-empty.jpg" width="170" alt="City search"><br><sub>City search</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/51-search-results.jpg" width="170" alt="Search results"><br><sub>Search results</sub></td>
    <td align="center"><img src="docs/screenshots/57-search-dark.jpg" width="170" alt="City search in dark theme"><br><sub>City search (dark)</sub></td>
    <td align="center"><img src="docs/screenshots/54-saved-empty-dark.jpg" width="170" alt="Saved places, empty"><br><sub>Saved places, empty (dark)</sub></td>
    <td align="center"><img src="docs/screenshots/55-saved-cairo-dark.jpg" width="170" alt="Saved places with Cairo"><br><sub>Saved places (dark)</sub></td>
  </tr>
</table>

## Features

- Current conditions: temperature, feels-like temperature, humidity, and wind speed
- 24-hour hourly forecast and 7-day daily forecast, including precipitation chances
- Search for cities with debouncing and protection against stale responses
- Optional current-location weather with a clear permission explanation and recovery actions
- Save favorite cities and restore the selected city after restarting the app
- Cache the latest successful forecast per city and show it as potentially outdated when offline
- Light and dark themes, plus Celsius and Fahrenheit settings, persisted on the device
- Pull to refresh, loading indicators, empty states, and retryable error feedback
- Responsive layouts, accessible labels, and Material 3 components

## Tech stack

- **Flutter / Dart** for the cross-platform app
- **flutter_bloc** for Cubit-based application state
- **Dio** for HTTP requests, timeouts, and limited retry handling
- **Open-Meteo Forecast and Geocoding APIs** for weather and city search (no API key required)
- **Geolocator** for optional device location
- **SharedPreferences** for saved cities, settings, and cached forecasts

## Architecture

The app uses a small layered structure. Dependencies point inward toward Domain; `lib/main.dart` is the composition root that creates and connects implementations.

```text
lib/
  main.dart                         # App entry point and dependency wiring
  src/
    domain/
      models/                       # City, weather snapshots, app failures
      repositories/                 # Contracts for weather, location, preferences
      usecases/                     # Search and favorite business rules
    data/
      datasources/                  # Open-Meteo, device location, preferences, cache
      models/                       # API and persisted-data models and parsing
      repositories/                 # Implementations and Data-to-Domain mapping
      data_failure_mapper.dart      # Maps plugin/API errors into Domain failures
    state/
      weather_cubit.dart            # Async flows, loading, races, and UI state
      weather_state.dart
      app_error_handler.dart        # Safe user-facing errors and diagnostics
    presentation/
      screen/                       # App shell and weather screen
      widgets/                      # Search, saved cities, and status panels
      theme/                        # Shared design tokens and themes
test/                               # Unit, data, Cubit, persistence, and widget tests
```

See [ARCHITECTURE.md](ARCHITECTURE.md) for dependency direction and design decisions.

## Run locally

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install), Android Studio or the Android SDK, and create an emulator or connect an Android device.
2. Clone this repository and open a terminal in the project directory.
3. Fetch packages and run the app:

   ```sh
   flutter pub get
   flutter run
   ```

The app does not require an API key. Location is optional; city search remains available if location permission is denied or location services are disabled.

## Tests and analysis

Run the complete unit and widget test suite:

```sh
flutter test
```

Run static analysis and format Dart source:

```sh
flutter analyze
dart format lib test
```

The `test/` directory covers Cubit state transitions and request races, use cases, repositories, API parsing and malformed responses, persistence, location permissions, error messages, and widget interactions.

## Android release build

The current app version is **1.0.0**, defined as `1.0.0+1` in `pubspec.yaml`.
The published APK is the arm64-v8a split build, so it reports versionCode
**2001**: `flutter build apk --release --split-per-abi` adds an ABI suffix to
the version code.

Build or regenerate the APK with:

```sh
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Open
that file from the project directory to install or copy the local artifact.
The `build/` directory is ignored by Git, so the APK is not automatically
included in a repository clone or GitHub page; regenerate it with the command
above when needed.

The checked-in Android Gradle configuration currently signs this APK with the
debug key. It is suitable for local Release-mode testing, but not for store
distribution. Configure a private release keystore and signing properties
before publishing; never commit signing credentials.

## API and attribution

Weather and city data are provided by [Open-Meteo](https://open-meteo.com/). Review the provider's current terms and attribution requirements before commercial use or a significant increase in request volume.

The app displays an Open-Meteo weather attribution in the forecast screen.
Images under `docs/screenshots/` are screenshots of the app UI. The interface
uses Flutter's Material icons; no third-party photo library is included.

## License

This project is released under the MIT License. Weather data remains subject to Open-Meteo's terms and attribution requirements.
