import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_card.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/icon_tile.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';
import 'package:rebs_hrms/features/leave/widget/leave_style.dart';

class BalanceTiles extends StatelessWidget {
  const BalanceTiles({super.key, required this.balance, this.onTap});

  final LeaveBalance balance;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12.w,
      children: [
        Expanded(child: _tile(LeaveType.casual, dark: true)),
        Expanded(child: _tile(LeaveType.sick, dark: false)),
      ],
    ),
  );

  Widget _tile(LeaveType type, {required bool dark}) {
    final text = dark ? Colors.white : AppColors.text;
    final muted = dark ? AppColors.onDarkMuted : AppColors.textMuted;
    return AppCard(
      gradient: dark ? AppColors.tile : null,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(
                type.icon,
                color: dark ? Colors.white : AppColors.primary,
                background: dark ? const Color(0x26FFFFFF) : AppColors.iconTile,
              ),
              const Spacer(),
              if (onTap != null)
                Icon(LucideIcons.arrowUpRight, size: 20.r, color: muted),
            ],
          ),
          SizedBox(height: 18.h),
          AppText(
            '${Fmt.days(balance.availableFor(type))} left',
            size: 20,
            weight: FontWeight.w700,
            color: text,
          ),
          SizedBox(height: 2.h),
          AppText(
            '${type.label} leave, of ${balance.totalFor(type)}',
            size: 12,
            color: muted,
          ),
        ],
      ),
    );
  }
}
