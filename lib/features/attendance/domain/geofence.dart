import 'dart:math' as math;

import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/features/attendance/domain/attendance_problem.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';

class Geofence {
  Geofence._();

  /// Null when [point] is close enough to the office.
  static AttendanceProblem? check(GeoPoint point, OfficeConfig office) {
    final metres = distanceMetres(
      point.latitude,
      point.longitude,
      office.latitude,
      office.longitude,
    );
    // An approximate position can be kilometres off, so its distance says
    // nothing either way.
    if (point.accuracy > office.radiusMetres) {
      return const AttendanceProblem(
        'Location is not precise enough',
        'Turn on precise location for this app, or move near a window, and try again.',
        action: ProblemAction.retry,
      );
    }
    if (metres > office.radiusMetres) {
      return AttendanceProblem(
        'You are outside the office area',
        'You are about ${describe(metres)} from ${office.name}. Attendance works within ${office.radiusMetres} m.',
        action: ProblemAction.retry,
      );
    }
    return null;
  }

  static String describe(double metres) => metres < 1000
      ? '${metres.round()} m'
      : '${(metres / 1000).toStringAsFixed(1)} km';

  /// Great-circle distance (haversine).
  static double distanceMetres(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    double rad(double d) => d * math.pi / 180;
    final a =
        math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(rad(lng2 - lng1) / 2), 2);
    return 2 * 6371000 * math.asin(math.min(1, math.sqrt(a)));
  }
}
