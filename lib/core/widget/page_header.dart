import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/constants/app_dimensions.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';

class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.trailing, this.onBack});

  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: AppDimensions.page,
      vertical: 10.h,
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          if (onBack != null) ...[
            IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.card,
                fixedSize: const Size.square(48),
              ),
              icon: Icon(
                LucideIcons.chevronLeft,
                size: 20.r,
                color: AppColors.text,
              ),
            ),
            SizedBox(width: 12.w),
          ],
          Expanded(
            child: AppText(
              title,
              size: onBack == null ? 24 : 18,
              weight: FontWeight.w600,
              maxLines: 1,
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}
