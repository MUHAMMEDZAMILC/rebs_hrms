import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/constants/app_dimensions.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/theme/app_theme.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/page_body.dart';
import 'package:rebs_hrms/core/widget/page_header.dart';
import 'package:rebs_hrms/core/widget/pill_button.dart';
import 'package:rebs_hrms/features/leave/controller/apply_leave_controller.dart';
import 'package:rebs_hrms/features/leave/domain/leave_rules.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';
import 'package:rebs_hrms/features/leave/widget/leave_style.dart';

class ApplyLeaveView extends GetView<ApplyLeaveController> {
  const ApplyLeaveView({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            child: Column(
              children: [
                PageHeader('Apply for leave', onBack: Get.back<void>),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppDimensions.page,
                      8.h,
                      AppDimensions.page,
                      24.h,
                    ),
                    child: Obx(() => _form(context)),
                  ),
                ),
                _submitBar(),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _form(BuildContext context) {
    final c = controller;
    final draft = c.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.offline)
          const _Notice(
            icon: LucideIcons.wifiOff,
            text: 'You are offline. Fill in the form now and send it when you are connected.',
            color: AppColors.pending,
            background: AppColors.pendingBg,
          )
        else if (c.formError.value.isNotEmpty)
          _Notice(
            icon: LucideIcons.circleAlert,
            text: c.formError.value,
            color: AppColors.danger,
            background: AppColors.dangerBg,
          ),
        const _Label('Leave type'),
        Row(
          spacing: 12.w,
          children: [
            for (final t in LeaveType.values)
              Expanded(
                child: _TypeOption(
                  type: t,
                  selected: t == c.type.value,
                  left: c.balance?.availableFor(t),
                  onTap: () => c.setType(t),
                ),
              ),
          ],
        ),
        SizedBox(height: 20.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12.w,
          children: [
            Expanded(
              child: _DateField(
                key: const ValueKey('start_date'),
                label: 'Start date',
                value: c.start.value,
                error: c.errors[LeaveField.start],
                onTap: () => _pick(context, c.start.value, c.today, c.setStart),
              ),
            ),
            Expanded(
              child: _DateField(
                key: const ValueKey('end_date'),
                label: 'End date',
                value: c.end.value,
                error: c.errors[LeaveField.end],
                onTap: () => _pick(
                  context,
                  c.end.value,
                  c.start.value ?? c.today,
                  c.setEnd,
                ),
              ),
            ),
          ],
        ),
        if (draft.days > 0) ...[
          SizedBox(height: 12.h),
          _Notice(
            icon: LucideIcons.calendarDays,
            text:
                '${Fmt.days(draft.days)} of ${draft.type.label.toLowerCase()} leave. Weekends and holidays count.',
            color: AppColors.primaryDeep,
            background: AppColors.infoBg,
          ),
        ],
        SizedBox(height: 8.h),
        const _Label('Reason'),
        TextField(
          key: const ValueKey('reason'),
          controller: c.reasonInput,
          minLines: 4,
          maxLines: 6,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          style: AppTheme.style(size: 15),
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => null,
          decoration: InputDecoration(
            hintText: 'Tell your manager why you need this leave',
            errorText: c.errors[LeaveField.reason],
          ),
        ),
        if (c.reasonLength < LeaveRules.minReasonLength &&
            !c.errors.containsKey(LeaveField.reason)) ...[
          SizedBox(height: 6.h),
          AppText.muted(
            '${c.reasonLength} of ${LeaveRules.minReasonLength} characters needed, not counting spaces',
          ),
        ],
      ],
    );
  }

  Widget _submitBar() => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.card,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: 14.h),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 0),
        child: Obx(
          () => PillButton(
            key: const ValueKey('submit_leave'),
            label: controller.offline ? 'Connect to submit' : 'Submit request',
            expand: true,
            busy: controller.submitting.value,
            onPressed: controller.offline
                ? null
                : () async {
                    if (await controller.submit()) Get.back<void>();
                  },
          ),
        ),
      ),
    ),
  );

  Future<void> _pick(
    BuildContext context,
    DateTime? current,
    DateTime first,
    ValueChanged<DateTime> onPicked,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final initial = current == null || current.isBefore(first)
        ? first
        : current;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(first.year + 1, 12, 31),
    );
    if (picked != null) onPicked(picked);
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 8.h, top: 4.h),
    child: AppText(text, weight: FontWeight.w600),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.only(bottom: 14.h),
    padding: EdgeInsets.all(12.w),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(16.r),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18.r, color: color),
        SizedBox(width: 10.w),
        Expanded(
          child: AppText(text, size: 13, weight: FontWeight.w600, color: color),
        ),
      ],
    ),
  );
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.type,
    required this.selected,
    required this.left,
    required this.onTap,
  });

  final LeaveType type;
  final bool selected;
  final int? left;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: selected ? AppColors.infoBg : AppColors.card,
          borderRadius: BorderRadius.circular(AppDimensions.fieldRadius),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              type.icon,
              size: 22.r,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(type.label, size: 15, weight: FontWeight.w600),
                  if (left != null) AppText.muted('${Fmt.days(left!)} left'),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    super.key,
    required this.label,
    required this.value,
    required this.error,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Label(label),
      Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.fieldRadius),
          child: InputDecorator(
            decoration: InputDecoration(errorText: error),
            child: Row(
              children: [
                Icon(
                  LucideIcons.calendarDays,
                  size: 18.r,
                  color: AppColors.primary,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: AppText(
                    value == null ? 'Choose' : Fmt.fullDay(value!),
                    weight: FontWeight.w600,
                    color: value == null ? AppColors.textMuted : AppColors.text,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
