import '../../domain/models/weather.dart';
import '../../domain/repositories/weather_repository.dart';
import '../data_failure_mapper.dart';
import '../datasources/weather_cache_data_source.dart';
import '../datasources/weather_remote_data_source.dart';

class WeatherRepositoryImpl implements WeatherRepository {
  const WeatherRepositoryImpl(this._remote, {this._cache});
  final WeatherRemoteDataSource _remote;
  final WeatherCacheDataSource? _cache;

  @override
  Future<List<City>> searchCities(String query) => DataFailureMapper.guarded(
    () async =>
        (await _remote.searchCities(query))
            .map((model) => model.toDomain())
            .toList(growable: false),
  );

  @override
  Future<WeatherSnapshot> getWeather(City city) async {
    try {
      final snapshot = await DataFailureMapper.guarded(
        () async => (await _remote.getWeather(city)).toDomain(city),
      );
      try {
        await _cache?.save(snapshot);
      } catch (_) {
        // Cache failure must never turn a successful network response into an
        // error shown to the user.
      }
      return snapshot.copyWith(isStale: false);
    } catch (_) {
      try {
        final cachedSnapshot = await _cache?.get(city);
        if (cachedSnapshot != null) return cachedSnapshot;
      } catch (_) {
        // Fall through to the original, user-safe repository failure.
      }
      rethrow;
    }
  }
}
