import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/weather.dart';

class DeviceLocationDataSource {
  const DeviceLocationDataSource(this._preferences);

  final SharedPreferences _preferences;
  static const _promptedKey = 'clima.location_permission_prompted';

  Future<City?> getCurrentCity({bool userInitiated = false}) async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      final alreadyPrompted = _preferences.getBool(_promptedKey) ?? false;
      if (!userInitiated && alreadyPrompted) return null;
      if (!userInitiated) await _preferences.setBool(_promptedKey, true);
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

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
}
