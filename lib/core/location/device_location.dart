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
      throw const LocationFailure(LocationFailureKind.unavailable);
    }
  }
}
