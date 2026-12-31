import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_card.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/icon_tile.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';
import 'package:rebs_hrms/features/leave/widget/leave_style.dart';

class LeaveRequestCard extends StatelessWidget {
  const LeaveRequestCard(this.request, {super.key});

  final LeaveRequest request;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(request.type.icon),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      '${request.type.label} leave',
                      size: 16,
                      weight: FontWeight.w600,
                    ),
                  ),
                  LeaveStatusChip(request.status),
                ],
              ),
              SizedBox(height: 4.h),
              AppText(
                '${Fmt.range(request.start, request.end)}  ·  ${Fmt.days(request.days)}',
                size: 13,
                weight: FontWeight.w600,
              ),
              SizedBox(height: 4.h),
              AppText.muted(request.reason, size: 13, maxLines: 3),
              if (request.note.isNotEmpty) ...[
                SizedBox(height: 6.h),
                AppText(request.note, size: 13, color: AppColors.danger),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
