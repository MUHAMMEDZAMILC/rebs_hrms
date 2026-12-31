import 'package:get/get.dart';
import 'package:rebs_hrms/features/leave/controller/apply_leave_controller.dart';

class ApplyLeaveBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(
    () => ApplyLeaveController(
      repository: Get.find(),
      leave: Get.find(),
      clock: Get.find(),
      network: Get.find(),
    ),
  );
}
