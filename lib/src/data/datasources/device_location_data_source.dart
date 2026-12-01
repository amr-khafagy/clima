import 'package:geolocator/geolocator.dart';

import '../../domain/models/weather.dart';
import '../../domain/repositories/current_location_repository.dart';

class DeviceLocationDataSource {
  const DeviceLocationDataSource();

  Future<LocationAccessStatus> getAccessStatus() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccessStatus.serviceDisabled;
    }

    return switch (await Geolocator.checkPermission()) {
      LocationPermission.denied => LocationAccessStatus.denied,
      LocationPermission.deniedForever =>
        LocationAccessStatus.permanentlyDenied,
      LocationPermission.whileInUse ||
      LocationPermission.always => LocationAccessStatus.granted,
      LocationPermission.unableToDetermine => LocationAccessStatus.denied,
    };
  }

  Future<City?> getCurrentCity({bool userInitiated = false}) async {
    var status = await getAccessStatus();
    if (status == LocationAccessStatus.denied && userInitiated) {
      final permission = await Geolocator.requestPermission();
      status = switch (permission) {
        LocationPermission.denied => LocationAccessStatus.denied,
        LocationPermission.deniedForever =>
          LocationAccessStatus.permanentlyDenied,
        LocationPermission.whileInUse ||
        LocationPermission.always => LocationAccessStatus.granted,
        LocationPermission.unableToDetermine => LocationAccessStatus.denied,
      };
    }

    if (status != LocationAccessStatus.granted) return null;

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 12),
      ),
    );

    return City(
      name: 'My location',
      country: '',
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
