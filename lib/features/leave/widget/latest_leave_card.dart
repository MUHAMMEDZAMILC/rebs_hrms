import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_card.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';
import 'package:rebs_hrms/features/leave/widget/leave_style.dart';

class LatestLeaveCard extends StatelessWidget {
  const LatestLeaveCard({super.key, required this.request, this.onTap});

  final LeaveRequest request;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final decided = request.status != LeaveStatus.pending;
    final steps = [
      'Submitted',
      'In review',
      decided ? request.status.label : 'Decision',
    ];
    final active = decided ? 2 : 1;
    final color = request.status == LeaveStatus.rejected
        ? AppColors.danger
        : AppColors.primary;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: AppText.muted('Latest leave request')),
              LeaveStatusChip(request.status),
            ],
          ),
          SizedBox(height: 8.h),
          AppText(
            '${request.type.label} leave, ${Fmt.days(request.days)}',
            size: 17,
            weight: FontWeight.w600,
          ),
          SizedBox(height: 2.h),
          AppText.muted(Fmt.range(request.start, request.end), size: 13),
          SizedBox(height: 14.h),
          Row(
            spacing: 6.w,
            children: [
              for (final (i, label) in steps.indexed)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: i <= active ? color : AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      SizedBox(height: 6.h),
                      AppText(
                        label,
                        size: 11,
                        weight: i == active ? FontWeight.w700 : FontWeight.w500,
                        color: i == active ? color : AppColors.textMuted,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
