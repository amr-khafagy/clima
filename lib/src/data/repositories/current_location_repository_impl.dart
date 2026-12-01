import '../../domain/models/weather.dart';
import '../../domain/repositories/current_location_repository.dart';
import '../data_failure_mapper.dart';
import '../datasources/device_location_data_source.dart';

class CurrentLocationRepositoryImpl implements CurrentLocationRepository {
  const CurrentLocationRepositoryImpl(this._dataSource);

  final DeviceLocationDataSource _dataSource;

  @override
  Future<LocationAccessStatus> getAccessStatus() =>
      DataFailureMapper.guarded(_dataSource.getAccessStatus);

  @override
  Future<City?> getCurrentCity({bool userInitiated = false}) =>
      DataFailureMapper.guarded(
        () => _dataSource.getCurrentCity(userInitiated: userInitiated),
      );

  @override
  Future<bool> openAppSettings() =>
      DataFailureMapper.guarded(_dataSource.openAppSettings);

  @override
  Future<bool> openLocationSettings() =>
      DataFailureMapper.guarded(_dataSource.openLocationSettings);
}
