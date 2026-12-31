import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/helper/app_pages.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/widget/filter_chips.dart';
import 'package:rebs_hrms/core/widget/message_state.dart';
import 'package:rebs_hrms/core/widget/page_body.dart';
import 'package:rebs_hrms/core/widget/page_header.dart';
import 'package:rebs_hrms/core/widget/pill_button.dart';
import 'package:rebs_hrms/core/widget/section_header.dart';
import 'package:rebs_hrms/core/widget/skeleton.dart';
import 'package:rebs_hrms/features/leave/controller/leave_controller.dart';
import 'package:rebs_hrms/features/leave/data/leave_repository.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';
import 'package:rebs_hrms/features/leave/widget/balance_tiles.dart';
import 'package:rebs_hrms/features/leave/widget/leave_request_card.dart';
import 'package:rebs_hrms/features/sync/widget/offline_notice.dart';

class LeaveView extends GetView<LeaveController> {
  const LeaveView({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: SafeArea(
      bottom: false,
      child: Obx(
        () => PageBody(
          onRefresh: controller.load,
          children: [
            ContentWidth(
              child: PageHeader(
                'Leave',
                trailing: PillButton(
                  key: const ValueKey('apply_leave'),
                  label: 'Apply',
                  icon: LucideIcons.plus,
                  onPressed: controller.status.value == LoadStatus.ready
                      ? () => Get.toNamed<void>(AppRoutes.applyLeave)
                      : null,
                ),
              ),
            ),
            ...switch (controller.status.value) {
              LoadStatus.loading => [
                const PagePadding(child: ListSkeleton(count: 5)),
              ],
              LoadStatus.ready => _content(controller.result.value!),
              LoadStatus.error || LoadStatus.offline => [
                PagePadding(child: MessageState.failure(controller)),
              ],
            },
          ],
        ),
      ),
    ),
  );

  List<Widget> _content(Fetched<LeaveData> result) {
    final requests = controller.visible;
    final filter = controller.filter.value;
    return [
      PagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OfflineNotice(controller),
            BalanceTiles(balance: result.value.balance),
            SizedBox(height: 14.h),
            const SectionHeader('My requests'),
          ],
        ),
      ),
      ContentWidth(
        child: FilterChips<LeaveStatus?>(
          values: const [null, ...LeaveStatus.values],
          selected: filter,
          label: (v) => v?.label ?? 'All',
          onSelected: (v) => controller.filter.value = v,
        ),
      ),
      SizedBox(height: 8.h),
      PagePadding(
        child: requests.isEmpty
            ? MessageState(
                icon: LucideIcons.palmtree,
                title: filter == null
                    ? 'No leave requests yet'
                    : 'No ${filter.label.toLowerCase()} requests',
                message: 'Tap Apply to ask for time off.',
              )
            : Column(
                spacing: 12.h,
                children: [for (final r in requests) LeaveRequestCard(r)],
              ),
      ),
    ];
  }
}
