import 'package:get/get.dart';
import 'package:rebs_hrms/features/leave/binding/apply_leave_binding.dart';
import 'package:rebs_hrms/features/leave/view/apply_leave_view.dart';
import 'package:rebs_hrms/features/shell/binding/shell_binding.dart';
import 'package:rebs_hrms/features/shell/view/shell_view.dart';

class AppRoutes {
  AppRoutes._();

  static const String shell = '/';
  static const String applyLeave = '/leave/apply';
}

class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: AppRoutes.shell,
      page: () => const ShellView(),
      binding: ShellBinding(),
    ),
    GetPage(
      name: AppRoutes.applyLeave,
      page: () => const ApplyLeaveView(),
      binding: ApplyLeaveBinding(),
    ),
  ];
}
