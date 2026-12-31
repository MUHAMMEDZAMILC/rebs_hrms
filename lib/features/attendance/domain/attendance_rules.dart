import 'package:rebs_hrms/features/attendance/domain/attendance_problem.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';

class AttendanceRules {
  AttendanceRules._();

  /// Null when [type] is allowed for a day in [status].
  static AttendanceProblem? check(EventType type, DayStatus status) =>
      switch ((type, status)) {
        (EventType.checkIn, DayStatus.notCheckedIn) => null,
        (EventType.checkOut, DayStatus.checkedIn) => null,
        (EventType.checkOut, DayStatus.notCheckedIn) => const AttendanceProblem(
          'Check in first',
          'You can check out only after you have checked in today.',
        ),
        (EventType.checkIn, _) => const AttendanceProblem(
          'Already checked in',
          'You can check in once per working day.',
        ),
        (EventType.checkOut, DayStatus.checkedOut) => const AttendanceProblem(
          'Already checked out',
          'Your attendance for today is complete.',
        ),
      };
}
