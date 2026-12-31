import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/page_body.dart';
import 'package:rebs_hrms/features/shell/controller/shell_controller.dart';

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ShellTab selected;
  final ValueChanged<ShellTab> onSelected;

  static const Map<ShellTab, (IconData, String)> _items = {
    ShellTab.home: (LucideIcons.house, 'Home'),
    ShellTab.attendance: (LucideIcons.calendarCheck, 'Attendance'),
    ShellTab.leave: (LucideIcons.palmtree, 'Leave'),
    ShellTab.profile: (LucideIcons.user, 'Profile'),
  };

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: EdgeInsets.only(bottom: 12.h),
    child: ContentWidth(
      child: Container(
        margin: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0),
        padding: EdgeInsets.all(5.r),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(36.r),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F1F3983),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            for (final e in _items.entries)
              Expanded(child: _item(e.key, e.value.$1, e.value.$2)),
          ],
        ),
      ),
    ),
  );

  Widget _item(ShellTab tab, IconData icon, String label) {
    final active = tab == selected;
    final color = active ? Colors.white : AppColors.textMuted;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        key: ValueKey('nav_${tab.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelected(tab),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 52),
          padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 2.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30.r),
            gradient: active ? AppColors.action : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20.r, color: color),
              SizedBox(height: 3.h),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(
                  label,
                  size: 11,
                  weight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
