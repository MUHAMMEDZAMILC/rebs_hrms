import 'package:get/get.dart';
import 'package:rebs_hrms/core/config/app_config.dart';
import 'package:rebs_hrms/core/helper/app_binding.dart';
import 'package:rebs_hrms/features/attendance/controller/attendance_controller.dart';
import 'package:rebs_hrms/features/dashboard/controller/dashboard_controller.dart';
import 'package:rebs_hrms/features/leave/controller/leave_controller.dart';
import 'package:rebs_hrms/features/profile/controller/profile_controller.dart';
import 'package:rebs_hrms/features/profile/controller/reviewer_controller.dart';
import 'package:rebs_hrms/features/shell/controller/shell_controller.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    final s = Get.find<AppServices>();
    final reload = s.reload.requests;
    Get.put(
      ShellController(
        attendance: s.attendance,
        network: s.network,
        reload: s.reload,
      ),
    );
    Get.put(
      DashboardController(
        employees: s.employees,
        attendance: s.attendance,
        leave: s.leave,
        clock: s.clock,
      ),
    ).reloadOn(reload);
    Get.put(AttendanceController(repository: s.attendance, clock: s.clock))
        .reloadOn(reload);
    Get.put(LeaveController(repository: s.leave)).reloadOn(reload);
    Get.put(ProfileController(repository: s.employees)).reloadOn(reload);
    if (AppConfig.reviewerTools) {
      Get.put(
        ReviewerController(
          api: s.api,
          database: s.database,
          controls: s.controls,
          reload: s.reload,
          location: s.location,
        ),
      );
    }
  }
}
