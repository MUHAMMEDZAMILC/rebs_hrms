import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onViewAll});

  final String title;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 44),
    child: Row(
      children: [
        Expanded(child: AppText(title, size: 17, weight: FontWeight.w600)),
        if (onViewAll != null)
          InkWell(
            onTap: onViewAll,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 4.w),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppText(
                    'View all',
                    size: 13,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 15.r,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
