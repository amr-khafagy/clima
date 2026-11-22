import '../../domain/models/weather.dart';
import '../../domain/repositories/current_location_repository.dart';
import '../datasources/device_location_data_source.dart';

class CurrentLocationRepositoryImpl implements CurrentLocationRepository {
  const CurrentLocationRepositoryImpl(this._dataSource);

  final DeviceLocationDataSource _dataSource;

  @override
  Future<City?> getCurrentCity({bool userInitiated = false}) =>
      _dataSource.getCurrentCity(userInitiated: userInitiated);
}
