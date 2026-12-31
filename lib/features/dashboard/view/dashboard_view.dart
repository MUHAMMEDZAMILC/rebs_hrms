import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/widget/message_state.dart';
import 'package:rebs_hrms/core/widget/page_body.dart';
import 'package:rebs_hrms/core/widget/page_header.dart';
import 'package:rebs_hrms/core/widget/section_header.dart';
import 'package:rebs_hrms/core/widget/skeleton.dart';
import 'package:rebs_hrms/features/attendance/widget/attendance_list.dart';
import 'package:rebs_hrms/features/dashboard/controller/dashboard_controller.dart';
import 'package:rebs_hrms/features/dashboard/widget/attendance_hero.dart';
import 'package:rebs_hrms/features/dashboard/widget/status_bar_strip.dart';
import 'package:rebs_hrms/features/leave/widget/balance_tiles.dart';
import 'package:rebs_hrms/features/leave/widget/latest_leave_card.dart';
import 'package:rebs_hrms/features/shell/controller/shell_controller.dart';
import 'package:rebs_hrms/features/sync/widget/offline_notice.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final status = controller.status.value;
    final failed = status == LoadStatus.error || status == LoadStatus.offline;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: failed ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: _withStrip(
        enabled: !failed,
        child: PageBody(
          onRefresh: controller.load,
          children: switch (status) {
            LoadStatus.loading => [const _Loading()],
            LoadStatus.ready => _content(controller.result.value!),
            LoadStatus.error || LoadStatus.offline => [
              SafeArea(
                bottom: false,
                child: ContentWidth(
                  child: Column(
                    children: [
                      const PageHeader('Home'),
                      PagePadding(child: MessageState.failure(controller)),
                    ],
                  ),
                ),
              ),
            ],
          },
        ),
      ),
    );
  });

  Widget _withStrip({required bool enabled, required Widget child}) =>
      enabled ? StatusBarStrip(child: child) : child;

  List<Widget> _content(Fetched<DashboardData> result) {
    final data = result.value;
    final shell = Get.find<ShellController>();
    void openLeave() => shell.select(ShellTab.leave);
    void openAttendance() => shell.select(ShellTab.attendance);
    return [
      AttendanceHero(data: data),
      SizedBox(height: 16.h),
      PagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OfflineNotice(controller),
            const SectionHeader('Leave balance'),
            BalanceTiles(balance: data.balance, onTap: openLeave),
            if (data.latestLeave case final leave?) ...[
              SizedBox(height: 14.h),
              LatestLeaveCard(request: leave, onTap: openLeave),
            ],
            SizedBox(height: 14.h),
            SectionHeader('Recent attendance', onViewAll: openAttendance),
            if (data.recent.isEmpty)
              const MessageState(
                icon: LucideIcons.calendarX,
                title: 'No attendance yet',
                message: 'Your last five days will show here.',
              )
            else
              Obx(
                () => AttendanceList(
                  records: data.recent,
                  now: controller.now.value,
                ),
              ),
          ],
        ),
      ),
    ];
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  static const Color _onDark = Color(0x26FFFFFF);

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading dashboard',
    child: Column(
      children: [
        HeroPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(height: 46.r, width: 210.w, color: _onDark),
              SizedBox(height: 26.h),
              Skeleton(height: 28.h, width: 250.w, radius: 10, color: _onDark),
              SizedBox(height: 24.h),
              Center(
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: 0.5,
                    child: Skeleton(
                      height: 208.w,
                      width: 208.w,
                      radius: 208,
                      color: _onDark,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 26.h),
              Skeleton(height: 48.h, radius: 24, color: _onDark),
            ],
          ),
        ),
        SizedBox(height: 20.h),
        PagePadding(
          child: Column(
            spacing: 14.h,
            children: [
              Row(
                spacing: 12.w,
                children: const [
                  Expanded(child: Skeleton(height: 132)),
                  Expanded(child: Skeleton(height: 132)),
                ],
              ),
              const ListSkeleton(count: 3),
            ],
          ),
        ),
      ],
    ),
  );
}
