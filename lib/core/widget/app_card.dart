import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rebs_hrms/core/constants/app_dimensions.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.gradient,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Gradient? gradient;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppDimensions.cardRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1F3983),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: gradient == null ? AppColors.card : null,
            gradient: gradient,
            borderRadius: radius,
            // Same width on both, so plain and gradient cards line up.
            border: Border.all(
              color: gradient == null ? AppColors.border : Colors.transparent,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: padding ?? EdgeInsets.all(16.w),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
