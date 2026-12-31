import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/constants/app_dimensions.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/icon_tile.dart';
import 'package:rebs_hrms/core/widget/pill_button.dart';
import 'package:rebs_hrms/features/attendance/domain/attendance_problem.dart';

/// Explains why nothing was recorded and offers the way forward.
Future<void> showAttendanceProblem(
  BuildContext context,
  AttendanceProblem problem, {
  required Future<void> Function(BuildContext) onRetry,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColors.card,
  constraints: const BoxConstraints(maxWidth: AppDimensions.maxContentWidth),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
  ),
  builder: (sheet) => SafeArea(
    minimum: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 20.h),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: IconTile(
            LucideIcons.mapPinOff,
            color: AppColors.danger,
            background: AppColors.dangerBg,
          ),
        ),
        SizedBox(height: 14.h),
        AppText(
          problem.title,
          size: 19,
          weight: FontWeight.w600,
          align: TextAlign.center,
        ),
        SizedBox(height: 6.h),
        AppText.muted(problem.message, size: 14, align: TextAlign.center),
        SizedBox(height: 22.h),
        if (problem.action != ProblemAction.none) ...[
          PillButton(
            expand: true,
            label: switch (problem.action) {
              ProblemAction.openAppSettings => 'Open Settings',
              ProblemAction.openLocationSettings => 'Turn on location',
              _ => 'Try again',
            },
            onPressed: () async {
              Navigator.pop(sheet);
              switch (problem.action) {
                case ProblemAction.openAppSettings:
                  await Geolocator.openAppSettings();
                case ProblemAction.openLocationSettings:
                  await Geolocator.openLocationSettings();
                case ProblemAction.retry || ProblemAction.none:
                  if (context.mounted) await onRetry(context);
              }
            },
          ),
          SizedBox(height: 10.h),
        ],
        PillButton(
          expand: true,
          style: PillStyle.soft,
          label: 'Close',
          onPressed: () => Navigator.pop(sheet),
        ),
      ],
    ),
  ),
);
