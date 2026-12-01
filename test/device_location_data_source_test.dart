import 'dart:async';

import 'package:clima/src/data/datasources/device_location_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:clima/src/domain/repositories/current_location_repository.dart';

void main() {
  group('DeviceLocationDataSource', () {
    late _FakeGeolocatorPlatform platform;
    late GeolocatorPlatform originalPlatform;
    late DeviceLocationDataSource dataSource;

    setUp(() async {
      originalPlatform = GeolocatorPlatform.instance;
      platform = _FakeGeolocatorPlatform();
      GeolocatorPlatform.instance = platform;
      dataSource = const DeviceLocationDataSource();
    });

    tearDown(() {
      GeolocatorPlatform.instance = originalPlatform;
    });

    test('returns a city when permission is granted', () async {
      platform.permission = LocationPermission.whileInUse;

      final city = await dataSource.getCurrentCity();

      expect(city?.name, 'My location');
      expect(city?.latitude, 30.0444);
      expect(city?.longitude, 31.2357);
      expect(platform.positionRequestCount, 1);
      expect(platform.permissionRequestCount, 0);
    });

    test(
      'does not ask for permission until the user requests location',
      () async {
        platform.permission = LocationPermission.denied;
        platform.permissionAfterRequest = LocationPermission.denied;

        expect(await dataSource.getCurrentCity(), isNull);
        expect(platform.permissionRequestCount, 0);
        expect(platform.positionRequestCount, 0);
      },
    );

    test(
      'requests permission after a user initiated location request',
      () async {
        platform.permission = LocationPermission.denied;
        platform.permissionAfterRequest = LocationPermission.whileInUse;

        final city = await dataSource.getCurrentCity(userInitiated: true);

        expect(city?.name, 'My location');
        expect(platform.permissionRequestCount, 1);
        expect(platform.positionRequestCount, 1);
      },
    );

    test('reports permanently denied permission', () async {
      platform.permission = LocationPermission.deniedForever;

      expect(
        await dataSource.getAccessStatus(),
        LocationAccessStatus.permanentlyDenied,
      );
    });

    test(
      'does not request permission again when permission is denied forever',
      () async {
        platform.permission = LocationPermission.deniedForever;

        expect(await dataSource.getCurrentCity(), isNull);
        expect(platform.permissionRequestCount, 0);
        expect(platform.positionRequestCount, 0);
      },
    );

    test('returns no city when location services are disabled', () async {
      platform.serviceEnabled = false;

      expect(await dataSource.getCurrentCity(), isNull);
      expect(platform.permissionCheckCount, 0);
      expect(platform.positionRequestCount, 0);
    });

    test('propagates a location timeout', () async {
      platform.positionFailure = TimeoutException('location timed out');

      await expectLater(
        dataSource.getCurrentCity(),
        throwsA(isA<TimeoutException>()),
      );
      expect(platform.positionRequestCount, 1);
    });

    test(
      'returns no city when the user cancels the permission prompt',
      () async {
        platform.permission = LocationPermission.denied;
        // A dismissed permission dialog is reported by the platform as denied.
        platform.permissionAfterRequest = LocationPermission.denied;

        final city = await dataSource.getCurrentCity(userInitiated: true);

        expect(city, isNull);
        expect(platform.permissionRequestCount, 1);
        expect(platform.positionRequestCount, 0);
      },
    );
  });
}

class _FakeGeolocatorPlatform extends GeolocatorPlatform {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission permissionAfterRequest = LocationPermission.whileInUse;
  Object? positionFailure;
  int permissionCheckCount = 0;
  int permissionRequestCount = 0;
  int positionRequestCount = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async {
    permissionCheckCount++;
    return permission;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    permissionRequestCount++;
    return permissionAfterRequest;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positionRequestCount++;
    if (positionFailure case final failure?) throw failure;
    return Position(
      longitude: 31.2357,
      latitude: 30.0444,
      timestamp: DateTime.utc(2026),
      accuracy: 10,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}
