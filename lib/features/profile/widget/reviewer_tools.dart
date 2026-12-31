import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/location/simulated_location.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_theme.dart';
import 'package:rebs_hrms/core/widget/app_card.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/filter_chips.dart';
import 'package:rebs_hrms/core/widget/pill_button.dart';
import 'package:rebs_hrms/features/profile/controller/reviewer_controller.dart';

/// Test controls for whoever reviews the app. Hidden in release builds.
class ReviewerTools extends GetView<ReviewerController> {
  const ReviewerTools({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
    child: Obx(() {
      final server = controller.server.value;
      final busy = controller.busy.value;
      final active = server?.available
          .where((s) => s.id == server.current)
          .firstOrNull;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppText('Location', weight: FontWeight.w600),
          SizedBox(height: 4.h),
          FilterChips<LocationMode>(
            wrap: true,
            values: LocationMode.values,
            selected: controller.location.mode.value,
            label: (m) => m.label,
            onSelected: controller.location.select,
          ),
          SizedBox(height: 16.h),
          const AppText('Server address', weight: FontWeight.w600),
          SizedBox(height: 8.h),
          TextField(
            key: const ValueKey('api_address'),
            controller: controller.address,
            keyboardType: TextInputType.url,
            autocorrect: false,
            style: AppTheme.style(size: 14),
            onSubmitted: (_) => controller.saveAddress(),
            decoration: InputDecoration(
              errorText: controller.addressError.value.isEmpty
                  ? null
                  : controller.addressError.value,
            ),
          ),
          SizedBox(height: 10.h),
          Align(
            alignment: Alignment.centerLeft,
            child: PillButton(
              label: 'Connect',
              icon: LucideIcons.plug,
              style: PillStyle.soft,
              busy: busy,
              onPressed: controller.saveAddress,
            ),
          ),
          SizedBox(height: 16.h),
          const AppText('Server behaviour', weight: FontWeight.w600),
          SizedBox(height: 4.h),
          if (server == null)
            const AppText.muted(
              'The mock server is not reachable. Start it, check the address, then tap Connect.',
              size: 13,
            )
          else ...[
            FilterChips<String>(
              wrap: true,
              values: [for (final s in server.available) s.id],
              selected: server.current,
              label: (id) =>
                  server.available.firstWhere((s) => s.id == id).label,
              onSelected: controller.selectScenario,
            ),
            if (active != null) AppText.muted(active.description, size: 13),
            SizedBox(height: 14.h),
            Align(
              alignment: Alignment.centerLeft,
              child: PillButton(
                label: 'Reset all data',
                icon: LucideIcons.rotateCcw,
                style: PillStyle.soft,
                onPressed: busy ? null : controller.resetAll,
              ),
            ),
          ],
        ],
      );
    }),
  );
}
