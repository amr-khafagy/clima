# Clima ☀️

A Flutter weather app for discovering a city’s current conditions and 7-day forecast. Search for places around the world, save favorites locally, and come back to your selected city later.

> **Portfolio project:** built to demonstrate a maintainable Flutter app structure, REST API integration, asynchronous UI states, and local persistence.

## Features

- Current temperature, feels-like temperature, humidity, and wind speed
- Optional current-location weather with foreground-only location access
- 7-day forecast with daily highs, lows, weather conditions, and precipitation probability
- City search with debounced requests and stale-response protection
- Saved places and selected city persisted on the device
- Pull to refresh, loading indicators, empty states, and retryable error messages
- Responsive Material 3 interface

## Tech stack

- Flutter and Dart
- Open-Meteo Forecast API and Geocoding API (no API key required)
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

## Project structure

```text
lib/
  main.dart
  src/
    data/
      datasources/      # Open-Meteo remote, device location, saved cities
      repositories/     # repository implementations
    domain/
      models/           # weather models
      repositories/     # repository interfaces
      usecases/         # weather, location and saved-city use cases
    presentation/
      screen/           # main app screen
      widgets/          # city search sheet, saved cities
    state/              # WeatherCubit, WeatherState, error handler
test/                   # unit and widget tests
```

The app follows a layered structure. The data layer owns API requests, device location, local storage and JSON mapping. The domain layer holds the models, repository interfaces and use cases. The state layer uses a Cubit to coordinate UI state. Widgets in the presentation layer render the current state and send user actions to the Cubit.

## Testing

Run the tests with `flutter test`. The `test/` folder covers:

- `weather_cubit_test.dart`: Cubit state transitions
- `repositories_test.dart`: repository behavior
- `use_cases_test.dart`: use cases
- `weather_remote_data_source_test.dart`: API data source and mapping
- `device_location_data_source_test.dart`: device location data source
- `city_preferences_persistence_test.dart`: saved cities and selected city persistence
- `weather_widget_test.dart`: widget test

## API and attribution

Weather data is provided by [Open-Meteo](https://open-meteo.com/). Its free API is available for non-commercial use under its published terms; attribution is required by the data license. Check the provider’s current terms before using this project commercially or increasing request volume.

## Roadmap

- Weather details by hour and richer condition descriptions
- Accessibility review and localization
- CI workflow for formatting, analysis, and tests

## License

This project is released under the MIT License. Weather data remains subject to Open-Meteo’s terms and attribution requirements.
