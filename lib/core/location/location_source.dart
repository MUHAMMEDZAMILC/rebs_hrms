import 'package:rebs_hrms/features/employee/model/employee.dart';

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude, {this.accuracy = 0});

  final double latitude;
  final double longitude;

  final double accuracy;
}

enum LocationFailureKind { denied, deniedForever, serviceOff, unavailable }

class LocationFailure implements Exception {
  const LocationFailure(this.kind);

  final LocationFailureKind kind;
}

abstract class LocationSource {
  Future<GeoPoint> current(OfficeConfig office);
}
