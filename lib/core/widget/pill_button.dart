import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';

enum PillStyle { primary, light, soft, glass }

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = PillStyle.primary,
    this.busy = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final PillStyle style;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final faded = onPressed == null;
    final foreground = switch (style) {
      PillStyle.primary || PillStyle.glass => Colors.white,
      PillStyle.light => AppColors.navy,
      PillStyle.soft => AppColors.primary,
    };
    final radius = BorderRadius.circular(999);
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: faded ? 0.5 : 1,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: style == PillStyle.primary ? AppColors.action : null,
              color: switch (style) {
                PillStyle.primary => null,
                PillStyle.light => AppColors.pillLight,
                PillStyle.soft => AppColors.infoBg,
                PillStyle.glass => const Color(0xFF334D98),
              },
              border: style == PillStyle.glass
                  ? Border.all(color: const Color(0xFF5A75C4))
                  : null,
            ),
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: radius,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: expand ? 54 : 48),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 18.w,
                    vertical: 8.h,
                  ),
                  child: Row(
                    mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (busy)
                        SizedBox.square(
                          dimension: 16.r,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: foreground,
                          ),
                        )
                      else if (icon != null)
                        Icon(icon, size: 17.r, color: foreground),
                      if (busy || icon != null) SizedBox(width: 8.w),
                      Flexible(
                        child: AppText(
                          label,
                          size: expand ? 16 : 14,
                          weight: FontWeight.w600,
                          color: foreground,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
