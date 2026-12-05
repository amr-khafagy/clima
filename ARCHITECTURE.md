# Architecture and decisions

Clima uses a small layered structure. The goal is to keep weather and preference
behavior independent of Flutter widgets and concrete network or storage tools,
without introducing a service locator or generated dependency graph.

## Dependency direction

```mermaid
flowchart TD
    UI["Presentation<br/>Screens and widgets"] -->|user actions and state| CUBIT["State<br/>WeatherCubit and WeatherState"]
    CUBIT -->|business rules| USECASES["Domain use cases<br/>SearchCities and ToggleFavorite"]
    CUBIT -->|contracts| CONTRACTS["Domain repository contracts"]
    DATA["Data implementations"] -. implements .-> CONTRACTS
    DATA --> SOURCES["Data sources<br/>HTTP, cache, preferences, location"]
    MODELS["Data models and mapping"] --> DATA
    MAIN["main.dart<br/>Composition root"] -->|creates and injects| UI
    MAIN --> CUBIT
    MAIN --> DATA

    classDef inner fill:#e8f0ff,stroke:#3157a4,color:#172b4d;
    classDef outer fill:#f2f4f7,stroke:#667085,color:#101828;
    class CONTRACTS,USECASES inner;
    class UI,CUBIT,DATA,SOURCES,MODELS,MAIN outer;
```

The solid arrows show runtime calls or dependency injection. The dotted arrow
means the Data implementations fulfill contracts owned by Domain. Runtime
results travel back through the same calls to the Cubit, then the UI rebuilds
from `WeatherState`.

## Weather request and offline data flow

```mermaid
sequenceDiagram
    actor User
    participant UI as Weather screen
    participant Cubit as WeatherCubit
    participant Repo as WeatherRepository contract
    participant Impl as WeatherRepositoryImpl
    participant API as WeatherRemoteDataSource / Open-Meteo
    participant Cache as WeatherCacheDataSource

    User->>UI: Refresh or select city
    UI->>Cubit: refresh()
    Cubit-->>UI: loading state
    Cubit->>Repo: getWeather(city)
    Repo->>Impl: implementation call
    Impl->>API: fetch forecast
    alt API succeeds
        API-->>Impl: parsed API model
        Impl->>Impl: map to WeatherSnapshot
        Impl->>Cache: save successful snapshot
        Impl-->>Cubit: fresh snapshot
    else API unavailable or request fails
        API-->>Impl: mapped failure
        Impl->>Cache: get snapshot for this city
        alt cached snapshot exists
            Cache-->>Impl: snapshot marked stale
            Impl-->>Cubit: stale snapshot
        else no cached snapshot
            Cache-->>Impl: no usable snapshot
            Impl-->>Cubit: domain failure
        end
    end
    Cubit-->>UI: weather or friendly error state
    UI-->>User: forecast, stale notice, or retry action
```

Search follows a shorter path: the search widget debounces input, the Cubit
calls `SearchCities`, and `WeatherRepositoryImpl` maps geocoding results to
Domain `City` objects. A sequence number prevents an older response from
replacing newer search results.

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

### Cubit for feature state

`WeatherCubit` exposes direct methods for the small set of weather, search,
location, and preference actions. This keeps the flow easy to follow without
adding event classes or a separate state-management layer. The `WeatherState`
is the single UI-facing snapshot for loading, results, errors, selected city,
favorites, and settings. Business rules that need a distinct reusable decision
remain in Domain use cases; Cubit coordinates those rules and repository calls.

### Debounce city search

`CitySearchSheet` waits **450 ms** after the latest keystroke before asking the
Cubit to search. This reduces unnecessary geocoding requests while someone is
still typing. `SearchCities` also trims the query and skips searches shorter
than two characters, so the network is not called for incomplete input.

### Ignore stale async responses

Each search receives a sequence number. The Cubit publishes a result, error, or
loading completion only if that request is still the latest one. Weather
refreshes use the same latest-request rule and also check that the requested
city is still selected. This prevents an older response from replacing newer
weather or changing its loading/error state.

These sequence checks protect application state; they do **not** cancel the
underlying HTTP request. Closing the search sheet invalidates its pending
response, but an already-sent request can still finish in the background.

### Optional, user-initiated location

Location is an optional convenience, so the app explains why it needs access
before requesting permission from the user. Startup checks for a previously
saved city first; if there is none, it may use location only when permission
was already granted and never prompts during initialization. Otherwise the app
keeps its default city and the user can search manually.

When the user asks to use their location, the data source checks whether
location services are enabled and whether permission is granted. It requests
permission only after an explicit user action, uses medium accuracy with a
12-second timeout, and reports denied, permanently denied, disabled-service,
and timeout cases separately so the UI can offer retry or the relevant system
settings.

### Cache the latest usable forecast

The app caches a successfully parsed `WeatherSnapshot` per city coordinate in
`SharedPreferences`. This allows the forecast screen to remain useful when the
network is unavailable. The repository always prefers a successful fresh API
response; if that request fails, it reads the saved snapshot and marks it
`isStale` so the UI can show that it may be outdated. A cache write failure
does not discard a successful network response. Invalid or unreadable cached
data is ignored, and the original network failure is returned if no usable
snapshot exists.

Cache keys round coordinates to four decimal places, and the cache keeps the
latest forecast for each key. There is currently no time-based expiry or
eviction policy; the stored timestamp is used to inform the user that the data
may be old.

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
