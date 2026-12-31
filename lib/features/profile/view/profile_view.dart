import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/config/app_config.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_card.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/icon_tile.dart';
import 'package:rebs_hrms/core/widget/message_state.dart';
import 'package:rebs_hrms/core/widget/page_body.dart';
import 'package:rebs_hrms/core/widget/page_header.dart';
import 'package:rebs_hrms/core/widget/section_header.dart';
import 'package:rebs_hrms/core/widget/skeleton.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';
import 'package:rebs_hrms/features/profile/controller/profile_controller.dart';
import 'package:rebs_hrms/features/profile/widget/reviewer_tools.dart';
import 'package:rebs_hrms/features/sync/widget/offline_notice.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: SafeArea(
      bottom: false,
      child: Obx(
        () => PageBody(
          onRefresh: controller.load,
          children: [
            const ContentWidth(child: PageHeader('Profile')),
            PagePadding(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...switch (controller.status.value) {
                    LoadStatus.loading => [const ListSkeleton(count: 3)],
                    LoadStatus.ready => _content(controller.result.value!),
                    LoadStatus.error ||
                    LoadStatus.offline => [MessageState.failure(controller)],
                  },
                  if (AppConfig.reviewerTools) ...[
                    SizedBox(height: 14.h),
                    const SectionHeader('Reviewer tools'),
                    const ReviewerTools(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _content(Fetched<Employee> result) {
    final e = result.value;
    final rows = [
      (LucideIcons.idCard, 'Employee ID', e.id),
      (LucideIcons.building2, 'Office', e.office.name),
      (
        LucideIcons.mapPin,
        'Attendance area',
        'Within ${e.office.radiusMetres} m of the office',
      ),
      (LucideIcons.globe, 'Company timezone', e.office.timezone),
      (LucideIcons.refreshCw, 'Last updated', Fmt.stamp(result.updatedAt)),
    ];
    return [
      OfflineNotice(controller),
      AppCard(
        gradient: AppColors.tile,
        child: Row(
          children: [
            CircleAvatar(
              radius: 28.r,
              backgroundColor: const Color(0x33FFFFFF),
              child: AppText(
                e.initials,
                size: 18,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    e.name,
                    size: 19,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  SizedBox(height: 2.h),
                  AppText(e.department, size: 13, color: AppColors.onDarkMuted),
                ],
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: 14.h),
      AppCard(
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        child: Column(
          children: [
            for (final (i, (icon, label, value)) in rows.indexed) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.border),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                child: Row(
                  children: [
                    IconTile(icon),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText.muted(label),
                          SizedBox(height: 2.h),
                          AppText(value, size: 15, weight: FontWeight.w600),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
