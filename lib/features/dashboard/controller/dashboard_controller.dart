import 'dart:async';

import 'package:get/get.dart';
import 'package:rebs_hrms/core/error/toast.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/attendance/data/attendance_repository.dart';
import 'package:rebs_hrms/features/attendance/domain/attendance_problem.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';
import 'package:rebs_hrms/features/employee/data/employee_repository.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';
import 'package:rebs_hrms/features/leave/data/leave_repository.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';

class DashboardData {
  const DashboardData({
    required this.employee,
    required this.today,
    required this.recent,
    required this.balance,
    required this.latestLeave,
  });

  final Employee employee;
  final AttendanceRecord today;
  final List<AttendanceRecord> recent;
  final LeaveBalance balance;
  final LeaveRequest? latestLeave;
}

class DashboardController extends LoadController<DashboardData> {
  DashboardController({
    required this._employees,
    required this._attendance,
    required this._leave,
    required this._clock,
  });

  static const int recentCount = 5;

  final EmployeeRepository _employees;
  final AttendanceRepository _attendance;
  final LeaveRepository _leave;
  final CompanyClock _clock;

  final RxBool submitting = false.obs;

  /// Moves the elapsed time forward while the page is open.
  late final Rx<DateTime> now = _clock.now().obs;
  Timer? _ticker;

  @override
  void onInit() {
    super.onInit();
    refreshOn(_attendance.changes);
    refreshOn(_leave.changes);
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) => _tick());
  }

  void _tick() {
    final before = CompanyClock.dateOnly(now.value);
    now.value = _clock.now();
    if (_clock.today() != before) unawaited(load());
  }

  @override
  Future<Fetched<DashboardData>> fetch(Source source) async {
    // First, because it brings the timezone that decides what today is.
    final employee = await _employees.me(source);
    final attendance = _attendance.overview(source, recentCount);
    final leave = _leave.load(source);
    await Future.wait([attendance, leave]);
    final (days, requests) = (await attendance, await leave);
    now.value = _clock.now();
    return Fetched(
      DashboardData(
        employee: employee.value,
        today: days.value.today,
        recent: days.value.recent,
        balance: requests.value.balance,
        latestLeave: requests.value.requests.firstOrNull,
      ),
      days.updatedAt,
    );
  }

  /// Checks in or out, whichever is next. Extra taps are ignored. Returns the
  /// problem when nothing was recorded.
  Future<AttendanceProblem?> submitNext() async {
    final status = data?.today.status;
    if (submitting.value || status == null || status == DayStatus.checkedOut) {
      return null;
    }
    submitting.value = true;
    try {
      final type = status == DayStatus.notCheckedIn
          ? EventType.checkIn
          : EventType.checkOut;
      await _attendance.record(type);
      await refreshLocal();
      Toast.show('${type.label} saved');
      return null;
    } on AttendanceProblem catch (problem) {
      await refreshLocal();
      return problem;
    } finally {
      submitting.value = false;
    }
  }

  @override
  void onClose() {
    _ticker?.cancel();
    super.onClose();
  }
}
