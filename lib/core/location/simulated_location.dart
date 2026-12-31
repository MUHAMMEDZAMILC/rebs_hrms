import 'package:get/get.dart';
import 'package:rebs_hrms/core/database/app_database.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';

enum LocationMode {
  device('Real GPS'),
  inside('At the office'),
  outside('500 m away'),
  denied('Denied'),
  deniedForever('Denied permanently'),
  serviceOff('Location off'),
  unavailable('No GPS signal');

  const LocationMode(this.label);

  final String label;
}

/// Uses the phone's GPS unless a reviewer has chosen a simulated result.
class SwitchableLocation implements LocationSource {
  SwitchableLocation(this._device, this._database);

  final LocationSource _device;
  final AppDatabase _database;

  final Rx<LocationMode> mode = LocationMode.device.obs;

  Future<void> restore() async {
    final saved = (await _database.read(CacheKeys.location))?.value['mode'];
    mode.value =
        LocationMode.values.where((m) => m.name == saved).firstOrNull ??
        LocationMode.device;
  }

  Future<void> select(LocationMode value) {
    mode.value = value;
    return _database.write(CacheKeys.location, {
      'mode': value.name,
    }, DateTime.now());
  }

  @override
  Future<GeoPoint> current(OfficeConfig office) async => switch (mode.value) {
    LocationMode.device => await _device.current(office),
    LocationMode.inside => GeoPoint(
      office.latitude,
      office.longitude,
      accuracy: 5,
    ),
    // One degree of latitude is about 111 km.
    LocationMode.outside => GeoPoint(
      office.latitude + 500 / 111195,
      office.longitude,
      accuracy: 5,
    ),
    LocationMode.denied => throw const LocationFailure(
      LocationFailureKind.denied,
    ),
    LocationMode.deniedForever => throw const LocationFailure(
      LocationFailureKind.deniedForever,
    ),
    LocationMode.serviceOff => throw const LocationFailure(
      LocationFailureKind.serviceOff,
    ),
    LocationMode.unavailable => throw const LocationFailure(
      LocationFailureKind.unavailable,
    ),
  };
}
