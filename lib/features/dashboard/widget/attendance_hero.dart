import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/constants/app_dimensions.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/page_body.dart';
import 'package:rebs_hrms/core/widget/pill_button.dart';
import 'package:rebs_hrms/core/widget/status_chip.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';
import 'package:rebs_hrms/features/attendance/widget/problem_sheet.dart';
import 'package:rebs_hrms/features/dashboard/controller/dashboard_controller.dart';
import 'package:rebs_hrms/features/dashboard/widget/duration_gauge.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';
import 'package:rebs_hrms/features/sync/widget/sync_chip.dart';

/// The dark, rounded panel that opens the dashboard.
class HeroPanel extends StatelessWidget {
  const HeroPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: AppColors.hero,
      borderRadius: BorderRadius.vertical(
        bottom: Radius.circular(AppDimensions.heroRadius),
      ),
    ),
    child: SafeArea(
      bottom: false,
      child: PagePadding(
        child: Padding(
          padding: EdgeInsets.only(top: 12.h, bottom: 20.h),
          child: child,
        ),
      ),
    ),
  );
}

class AttendanceHero extends GetView<DashboardController> {
  const AttendanceHero({super.key, required this.data});

  final DashboardData data;

  Future<void> _submit(BuildContext context) async {
    final problem = await controller.submitNext();
    if (problem != null && context.mounted) {
      await showAttendanceProblem(context, problem, onRetry: _submit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = data.today;
    final (status, headline) = switch (today.status) {
      DayStatus.notCheckedIn => ('Not Checked In', 'Ready to start your day?'),
      DayStatus.checkedIn => ('Checked In', 'You are on the clock'),
      DayStatus.checkedOut => ('Checked Out', 'That is a wrap for today'),
    };
    return HeroPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EmployeeRow(data.employee),
          SizedBox(height: 22.h),
          Row(
            children: [
              Expanded(
                child: AppText(
                  Fmt.day(today.date),
                  size: 13,
                  color: AppColors.onDarkMuted,
                ),
              ),
              StatusChip(label: status, tone: ChipTone.dark),
            ],
          ),
          SizedBox(height: 4.h),
          AppText(
            headline,
            size: 24,
            weight: FontWeight.w600,
            color: Colors.white,
            height: 1.2,
          ),
          SizedBox(height: 10.h),
          Obx(
            () => DurationGauge(
              worked: today.worked(controller.now.value),
              full: data.employee.office.standardWork,
            ),
          ),
          SizedBox(height: 20.h),
          Row(
            children: [
              Expanded(child: _Time('Check-in', today.checkIn)),
              Expanded(child: _Time('Check-out', today.checkOut)),
              if (today.status != DayStatus.checkedOut)
                Obx(
                  () => PillButton(
                    key: const ValueKey('attendance_action'),
                    label: today.status == DayStatus.notCheckedIn
                        ? 'Check in'
                        : 'Check out',
                    icon: today.status == DayStatus.notCheckedIn
                        ? LucideIcons.logIn
                        : LucideIcons.logOut,
                    style: PillStyle.light,
                    busy: controller.submitting.value,
                    onPressed: () => _submit(context),
                  ),
                ),
            ],
          ),
          if (today.sync != SyncState.synced) ...[
            SizedBox(height: 14.h),
            Align(alignment: Alignment.centerLeft, child: SyncChip(today.sync)),
          ],
          if (today.rejection.isNotEmpty) ...[
            SizedBox(height: 6.h),
            AppText(today.rejection, size: 13, color: Colors.white),
          ],
        ],
      ),
    );
  }
}

class _EmployeeRow extends StatelessWidget {
  const _EmployeeRow(this.employee);

  final Employee employee;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 46.r,
        height: 46.r,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF334D98),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF5A75C4)),
        ),
        child: AppText(
          employee.initials,
          size: 15,
          weight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      SizedBox(width: 12.w),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              employee.name,
              size: 17,
              weight: FontWeight.w600,
              color: Colors.white,
              maxLines: 1,
            ),
            SizedBox(height: 2.h),
            AppText(
              '${employee.id}  ·  ${employee.department}',
              size: 12,
              color: AppColors.onDarkMuted,
              maxLines: 2,
            ),
          ],
        ),
      ),
    ],
  );
}

class _Time extends StatelessWidget {
  const _Time(this.label, this.event);

  final String label;
  final AttendanceEvent? event;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, size: 12, color: AppColors.onDarkMuted),
      SizedBox(height: 2.h),
      AppText(
        Fmt.time(event?.at),
        size: 16,
        weight: FontWeight.w600,
        color: Colors.white,
        maxLines: 1,
      ),
    ],
  );
}
