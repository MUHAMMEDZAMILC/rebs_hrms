import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/core/widget/app_card.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/icon_tile.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';
import 'package:rebs_hrms/features/sync/widget/sync_chip.dart';

class AttendanceList extends StatelessWidget {
  const AttendanceList({super.key, required this.records, this.now});

  final List<AttendanceRecord> records;

  /// Pass a ticking time to keep today's duration live.
  final DateTime? now;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.symmetric(horizontal: 14.w),
    child: Column(
      children: [
        for (final (i, r) in records.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          _AttendanceRow(r, now ?? Get.find<CompanyClock>().now()),
        ],
      ],
    ),
  );
}

class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow(this.record, this.now);

  final AttendanceRecord record;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final isToday = record.date == CompanyClock.dateOnly(now);
    final worked = record.worked(now);
    final (icon, color, background) = switch (record.sync) {
      SyncState.synced => (
        LucideIcons.calendarCheck,
        AppColors.primary,
        AppColors.iconTile,
      ),
      SyncState.pending => (
        LucideIcons.cloudUpload,
        AppColors.pending,
        AppColors.pendingBg,
      ),
      SyncState.rejected => (
        LucideIcons.circleAlert,
        AppColors.danger,
        AppColors.dangerBg,
      ),
    };
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 13.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon, color: color, background: background),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  isToday ? 'Today' : Fmt.day(record.date),
                  size: 15,
                  weight: FontWeight.w600,
                ),
                SizedBox(height: 3.h),
                AppText.muted(
                  record.checkIn == null
                      ? 'Not recorded'
                      : record.checkOut == null
                      ? 'In at ${Fmt.time(record.checkIn?.at)}'
                      : '${Fmt.time(record.checkIn?.at)} - ${Fmt.time(record.checkOut?.at)}',
                  size: 13,
                ),
                if (record.rejection.isNotEmpty) ...[
                  SizedBox(height: 4.h),
                  AppText(record.rejection, size: 12, color: AppColors.danger),
                ],
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppText(
                worked == null ? '-' : Fmt.duration(worked),
                weight: FontWeight.w600,
              ),
              SizedBox(height: 5.h),
              SyncChip(record.sync),
            ],
          ),
        ],
      ),
    );
  }
}
