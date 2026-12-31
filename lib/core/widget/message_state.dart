import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/widget/app_card.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';
import 'package:rebs_hrms/core/widget/icon_tile.dart';
import 'package:rebs_hrms/core/widget/pill_button.dart';

/// One look for the empty, error and offline-without-cache states.
class MessageState extends StatelessWidget {
  const MessageState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  /// For a controller whose load failed.
  factory MessageState.failure(LoadController<dynamic> c) {
    final offline = c.status.value == LoadStatus.offline;
    return MessageState(
      icon: offline ? LucideIcons.wifiOff : LucideIcons.triangleAlert,
      title: offline ? 'Cannot reach the server' : 'Could not load this page',
      message: c.message.value,
      actionLabel: 'Try again',
      onAction: c.load,
    );
  }

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 28.h),
    child: SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          IconTile(icon),
          SizedBox(height: 14.h),
          AppText(
            title,
            size: 16,
            weight: FontWeight.w600,
            align: TextAlign.center,
          ),
          SizedBox(height: 6.h),
          AppText.muted(message, size: 13, align: TextAlign.center),
          if (onAction != null) ...[
            SizedBox(height: 18.h),
            PillButton(
              label: actionLabel ?? 'Try again',
              icon: LucideIcons.refreshCw,
              style: PillStyle.soft,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    ),
  );
}
