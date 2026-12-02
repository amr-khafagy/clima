# Clima Weather App

A Flutter weather app for discovering a city's current conditions and 7-day forecast. Search for places around the world, save favorites locally, and return to your selected city later.

> **Portfolio project:** demonstrates a maintainable Flutter structure, REST API integration, asynchronous state handling, and local persistence.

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

Weather data is provided by [Open-Meteo](https://open-meteo.com/). Review the provider's current terms and attribution requirements before commercial use or a significant increase in request volume.

## Possible next steps

- Weather details by hour and richer condition descriptions
- Accessibility review and localization

## License

This project is released under the MIT License. Weather data remains subject to Open-Meteo's terms and attribution requirements.
