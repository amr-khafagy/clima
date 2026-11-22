import '../models/weather.dart';
import '../repositories/current_location_repository.dart';

class GetCurrentLocation {
  const GetCurrentLocation(this._repository);

  final CurrentLocationRepository _repository;

  Future<City?> call({bool userInitiated = false}) =>
      _repository.getCurrentCity(userInitiated: userInitiated);
}
