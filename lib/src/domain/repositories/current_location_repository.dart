import '../models/weather.dart';

abstract interface class CurrentLocationRepository {
  Future<City?> getCurrentCity({bool userInitiated = false});
}
