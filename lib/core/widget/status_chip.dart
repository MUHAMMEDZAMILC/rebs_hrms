import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';

enum ChipTone {
  info(AppColors.primaryDeep, AppColors.infoBg),
  pending(AppColors.pending, AppColors.pendingBg),
  success(AppColors.success, AppColors.successBg),
  danger(AppColors.danger, AppColors.dangerBg),
  dark(Colors.white, Color(0x33FFFFFF));

  const ChipTone(this.foreground, this.background);

  final Color foreground;
  final Color background;
}

/// Always an icon and a label, so a status never relies on colour alone.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final ChipTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12.r, color: tone.foreground),
          SizedBox(width: 4.w),
        ],
        Flexible(
          child: AppText(
            label,
            size: 11,
            weight: FontWeight.w600,
            color: tone.foreground,
            maxLines: 1,
          ),
        ),
      ],
    ),
  );
}
