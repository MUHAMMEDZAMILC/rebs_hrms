import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';

class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.color = AppColors.primary,
    this.background = AppColors.iconTile,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    width: 40.r,
    height: 40.r,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12.r),
    ),
    child: Icon(icon, size: 20.r, color: color),
  );
}
