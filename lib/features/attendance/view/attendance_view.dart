import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_card.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/filter_chips.dart';
import 'package:rebs_hrms/core/widget/icon_tile.dart';
import 'package:rebs_hrms/core/widget/message_state.dart';
import 'package:rebs_hrms/core/widget/page_body.dart';
import 'package:rebs_hrms/core/widget/page_header.dart';
import 'package:rebs_hrms/core/widget/pill_button.dart';
import 'package:rebs_hrms/core/widget/skeleton.dart';
import 'package:rebs_hrms/features/attendance/controller/attendance_controller.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';
import 'package:rebs_hrms/features/attendance/widget/attendance_list.dart';
import 'package:rebs_hrms/features/sync/widget/offline_notice.dart';
import 'package:rebs_hrms/features/sync/widget/sync_chip.dart';

class AttendanceView extends GetView<AttendanceController> {
  const AttendanceView({super.key});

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
                'Attendance',
                trailing: PillButton(
                  key: const ValueKey('sync_now'),
                  label: 'Sync Now',
                  icon: LucideIcons.refreshCw,
                  style: PillStyle.soft,
                  busy: controller.syncing.value,
                  onPressed: controller.syncNow,
                ),
              ),
            ),
            ...switch (controller.status.value) {
              LoadStatus.loading => [
                PagePadding(child: _MonthBar(controller)),
                SizedBox(height: 14.h),
                const PagePadding(child: ListSkeleton(count: 6)),
              ],
              LoadStatus.ready => _content(),
              LoadStatus.error || LoadStatus.offline => [
                PagePadding(child: MessageState.failure(controller)),
              ],
            },
          ],
        ),
      ),
    ),
  );

  List<Widget> _content() {
    final records = controller.visible;
    final filter = controller.filter.value;
    return [
      PagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OfflineNotice(controller),
            if (controller.pending.value > 0) ...[
              _PendingCard(controller.pending.value),
              SizedBox(height: 14.h),
            ],
            _MonthBar(controller),
          ],
        ),
      ),
      SizedBox(height: 10.h),
      ContentWidth(
        child: FilterChips<SyncState?>(
          values: const [
            null,
            SyncState.pending,
            SyncState.synced,
            SyncState.rejected,
          ],
          selected: filter,
          label: (v) => v?.label ?? 'All',
          onSelected: (v) => controller.filter.value = v,
        ),
      ),
      SizedBox(height: 8.h),
      PagePadding(
        child: records.isEmpty
            ? MessageState(
                icon: LucideIcons.calendarX,
                title: filter == null
                    ? 'No attendance this month'
                    : 'Nothing here',
                message: filter == null
                    ? 'Days you check in will show here.'
                    : 'No ${filter.label.toLowerCase()} attendance in ${Fmt.month(controller.month.value)}.',
              )
            : AttendanceList(records: records),
      ),
    ];
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      children: [
        const IconTile(
          LucideIcons.cloudUpload,
          color: AppColors.pending,
          background: AppColors.pendingBg,
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                count == 1
                    ? '1 event waiting to sync'
                    : '$count events waiting to sync',
                size: 15,
                weight: FontWeight.w600,
              ),
              SizedBox(height: 2.h),
              const AppText.muted(
                'Saved on this phone. Sent in order when you are online.',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MonthBar extends StatelessWidget {
  const _MonthBar(this.controller);

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.all(8.w),
    child: Row(
      children: [
        _arrow(LucideIcons.chevronLeft, 'Previous month', true, -1),
        Expanded(
          child: Column(
            children: [
              AppText(
                Fmt.month(controller.month.value),
                size: 16,
                weight: FontWeight.w600,
                align: TextAlign.center,
              ),
              SizedBox(height: 2.h),
              AppText.muted(
                controller.status.value == LoadStatus.ready
                    ? '${Fmt.days(controller.daysPresent)} present  ·  ${Fmt.duration(controller.totalWorked)}'
                    : 'Loading',
                align: TextAlign.center,
              ),
            ],
          ),
        ),
        _arrow(
          LucideIcons.chevronRight,
          'Next month',
          controller.canGoForward,
          1,
        ),
      ],
    ),
  );

  Widget _arrow(IconData icon, String tooltip, bool enabled, int step) =>
      IconButton(
        tooltip: tooltip,
        onPressed: enabled ? () => controller.moveMonth(step) : null,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(48),
          backgroundColor: AppColors.iconTile,
          foregroundColor: AppColors.primary,
          disabledForegroundColor: AppColors.textMuted.withValues(alpha: 0.4),
        ),
        icon: Icon(icon, size: 20.r),
      );
}
