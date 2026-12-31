import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:rebs_hrms/core/location/device_location.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';

/// Google Play services can stop answering, and then every call hangs.
class _StuckGeolocator extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() => Completer<bool>().future;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) =>
      Completer<Position>().future;
}

void main() {
  testWidgets('a phone that never answers ends in a clear failure', (
    tester,
  ) async {
    final original = GeolocatorPlatform.instance;
    GeolocatorPlatform.instance = _StuckGeolocator();
    addTearDown(() => GeolocatorPlatform.instance = original);

    Object? failure;
    const office = OfficeConfig(
      name: 'Office',
      latitude: 0,
      longitude: 0,
      radiusMetres: 200,
      timezone: 'Asia/Kolkata',
      standardWork: Duration(hours: 8),
    );
    unawaited(
      const DeviceLocation()
          .current(office)
          .then((_) {}, onError: (Object e) => failure = e),
    );
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 20));
    expect(
      failure,
      isA<LocationFailure>().having(
        (f) => f.kind,
        'kind',
        LocationFailureKind.unavailable,
      ),
    );
  });
}
