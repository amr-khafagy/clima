# Clima Weather App

A Flutter weather app for discovering a city's current conditions and 7-day forecast. Search for places around the world, save favorites locally, and return to your selected city later.

> **Portfolio project:** demonstrates a maintainable Flutter structure, REST API integration, asynchronous state handling, and local persistence.

## Features

- Current temperature, feels-like temperature, humidity, and wind speed
- Optional current-location weather with foreground-only location access
- 7-day forecast with daily highs, lows, conditions, and precipitation probability
- City search with debouncing and stale-response protection
- Saved places and selected city persisted on the device
- Pull to refresh, loading indicators, empty states, and retryable error messages
- Material 3 interface

## Tech stack

- Flutter and Dart
- [Open-Meteo Forecast and Geocoding APIs](https://open-meteo.com/) (no API key required)
- `dio` for REST requests
- `geolocator` for one-time device location
- `shared_preferences` for lightweight local persistence

## Run locally

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and set up an emulator or device.
2. Clone this repository and enter the project folder.
3. Fetch dependencies and launch the app:

   ```sh
   flutter pub get
   flutter run
   ```

Run the automated tests with:

```sh
flutter test
```

## Project structure

```text
lib/
  main.dart                       # Composition root
  src/
    data/
      datasources/                # HTTP, local preferences, device location
      models/                     # API and persistence models
      repositories/                # Domain contract implementations and mapping
      data_failure_mapper.dart    # Converts external failures to Domain failures
    domain/
      models/                      # App concepts and technology-independent failures
      repositories/                # Contracts
      usecases/                    # Search and favorite business rules
    presentation/
      screen/
      widgets/
    state/
      app_error_handler.dart
      weather_cubit.dart
      weather_state.dart

test/                             # Unit, integration-style, and widget tests
```

`main.dart` creates and connects the concrete dependencies. The Domain layer stays independent of Flutter and external services. Data models parse API and stored JSON, and repositories map them to Domain models. The Cubit coordinates UI state and asynchronous operations; widgets render state and send user actions.

See [ARCHITECTURE.md](ARCHITECTURE.md) for the dependency direction and the decisions behind manual dependency injection, repository contracts, model mapping, UseCases, failure handling, and resource ownership.

## API and attribution

Weather data is provided by [Open-Meteo](https://open-meteo.com/). Review the provider's current terms and attribution requirements before commercial use or a significant increase in request volume.

## Possible next steps

- Hourly weather details and richer condition descriptions
- Accessibility review and localization
- CI workflow for formatting, analysis, and tests

## License

This project is released under the MIT License. Weather data remains subject to Open-Meteo's terms and attribution requirements.