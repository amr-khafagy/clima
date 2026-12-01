import '../models/weather.dart';

enum LocationAccessStatus {
  granted,
  denied,
  permanentlyDenied,
  serviceDisabled,
}

abstract interface class CurrentLocationRepository {
  Future<LocationAccessStatus> getAccessStatus();

  Future<City?> getCurrentCity({bool userInitiated = false});

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}
