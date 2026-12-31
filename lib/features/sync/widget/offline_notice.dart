import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/network/network_status.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';

/// Shown above saved data that could not be refreshed.
class OfflineNotice extends StatelessWidget {
  const OfflineNotice(this.controller, {super.key});

  final LoadController<dynamic> controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    final offline = Get.find<NetworkStatus>().offline.value;
    final at = controller.result.value?.updatedAt;
    if (!(controller.stale.value || offline) || at == null) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.pendingBg,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          Icon(
            offline ? LucideIcons.wifiOff : LucideIcons.cloudOff,
            size: 18.r,
            color: AppColors.pending,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: AppText(
              '${offline ? 'You are offline' : 'Could not refresh'}. '
              'Showing data from ${Fmt.stamp(at)}.',
              size: 13,
              weight: FontWeight.w600,
              color: AppColors.pending,
            ),
          ),
        ],
      ),
    );
  });
}
