# Architecture and decisions

Clima uses a small layered structure. The goal is to keep weather and preference
behavior independent of Flutter widgets and concrete network or storage tools,
without introducing a service locator or generated dependency graph.

## Dependency direction

```text
Presentation -> State -> Domain
Data ----------------> Domain

main.dart (composition root) creates and connects concrete implementations.
```

- **Domain** contains `City`, `WeatherSnapshot`, `ForecastDay`, repository
  contracts, use cases, and technology-independent `AppFailure` values. It does
  not import Flutter, Dio, Geolocator, SharedPreferences, or other app layers.
- **Data** implements the repository contracts. DataSources handle HTTP,
  preferences, and device location. Data models parse API or stored JSON and
  repositories map those models to Domain types.
- **State** uses `WeatherCubit` to coordinate loading, errors, search and
  weather request ordering. It depends on Domain contracts and use cases, not
  Dio or persistence APIs.
- **Presentation** renders `WeatherState` and sends user actions to the Cubit.
- **`main.dart`** is the composition root: it creates DataSources,
  implementations, use cases, and the Cubit, then starts `ClimaApp`.

Dependencies point inward toward Domain. The composition root is the one place
that knows both contracts and concrete implementations.

## Decisions

### Constructor injection instead of a DI container

Dependencies are passed through constructors from `main.dart`. This keeps the
dependency graph visible and easy to follow at the current app size. GetIt or
Injectable can be considered if the graph becomes substantially larger or needs
multiple environment-specific configurations.

### Repository contracts at external boundaries

Domain contracts describe weather, city preferences, and current location.
Their Data implementations currently stay thin because DataSources own the
transport, platform calls, and serialization. The contracts still isolate the
Cubit and use cases from those implementation details and make test fakes easy
to provide.

### Domain models versus Data models

Domain models describe the app's concepts and do not serialize themselves.
`GeocodingCityModel` and `WeatherResponseModel` represent API responses;
`CityPreferencesModel` represents the locally stored city shape. Repositories
perform the mapping between Data and Domain models.

### Use cases only for rules

`SearchCities` trims queries and skips queries shorter than two characters.
`ToggleFavorite` applies the coordinate-based city identity rule. Straightforward
repository operations remain direct calls from the Cubit to avoid pass-through
UseCase classes.

### Technology-independent failures

Data repositories translate Dio, parsing, and location plugin errors into
Domain `AppFailure` categories. `AppErrorHandler` turns those categories into
user-facing messages and logs only safe metadata such as the failure kind and,
when available, an HTTP status code.

### Lifecycle ownership

`BlocProvider` owns and closes the Cubit. `ClimaApp` invokes the disposal
callback for the HTTP DataSource created by the composition root.

## Tests

Tests are grouped by behavior in `test/`: Cubit transitions and races, use case
rules, repository mapping and failures, API parsing, local persistence, location
permissions, and widget interactions. Run them with:

```sh
flutter test
```
