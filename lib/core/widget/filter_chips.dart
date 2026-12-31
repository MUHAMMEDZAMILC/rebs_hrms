import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rebs_hrms/core/constants/app_dimensions.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';

class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.wrap = false,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  /// Wrap onto several lines instead of scrolling sideways.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final chips = [for (final v in values) _chip(v)];
    if (wrap) return Wrap(spacing: 8.w, children: chips);
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: AppDimensions.page),
        child: Row(spacing: 8.w, children: chips),
      ),
    );
  }

  Widget _chip(T value) {
    final active = value == selected;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelected(value),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 5.h),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: active ? AppColors.navy : AppColors.card,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: active ? AppColors.navy : AppColors.border,
              ),
            ),
            child: AppText(
              label(value),
              size: 13,
              weight: FontWeight.w600,
              color: active ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
