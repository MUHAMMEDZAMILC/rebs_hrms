import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:rebs_hrms/core/config/app_config.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';

class DeviceLocation implements LocationSource {
  const DeviceLocation();

  @override
  Future<GeoPoint> current(OfficeConfig office) async {
    try {
      // This can hang when Google Play services does not answer. Then the
      // position request, which has its own limit, decides.
      final enabled = await Geolocator.isLocationServiceEnabled().timeout(
        AppConfig.locationCheckTimeout,
        onTimeout: () => true,
      );
      if (!enabled) {
        throw const LocationFailure(LocationFailureKind.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationFailure(LocationFailureKind.deniedForever);
      }
      if (permission == LocationPermission.denied) {
        throw const LocationFailure(LocationFailureKind.denied);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(AppConfig.locationTimeout);
      return GeoPoint(p.latitude, p.longitude, accuracy: p.accuracy);
    } on LocationFailure {
      rethrow;
    } on Object {
      // A timeout, no fix, or a platform error. A last known position is not
      // used: it could be from before the employee left the office.
      throw const LocationFailure(LocationFailureKind.unavailable);
    }
  }
}
