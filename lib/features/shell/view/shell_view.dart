import 'package:get/get.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/features/attendance/view/attendance_view.dart';
import 'package:rebs_hrms/features/dashboard/view/dashboard_view.dart';
import 'package:rebs_hrms/features/leave/view/leave_view.dart';
import 'package:rebs_hrms/features/profile/view/profile_view.dart';
import 'package:rebs_hrms/features/shell/controller/shell_controller.dart';
import 'package:rebs_hrms/features/shell/widget/floating_nav_bar.dart';

class ShellView extends GetView<ShellController> {
  const ShellView({super.key});

  @override
  Widget build(BuildContext context) => Obx(
    () => PopScope(
      canPop: controller.tab.value == ShellTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.select(ShellTab.home);
      },
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: controller.tab.value.index,
          children: const [
            DashboardView(),
            AttendanceView(),
            LeaveView(),
            ProfileView(),
          ],
        ),
        bottomNavigationBar: FloatingNavBar(
          selected: controller.tab.value,
          onSelected: controller.select,
        ),
      ),
    ),
  );
}
