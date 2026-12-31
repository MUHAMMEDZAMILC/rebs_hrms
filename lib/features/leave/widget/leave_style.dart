import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/widget/status_chip.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';

extension LeaveTypeIcon on LeaveType {
  IconData get icon => switch (this) {
    LeaveType.casual => LucideIcons.palmtree,
    LeaveType.sick => LucideIcons.stethoscope,
  };
}

class LeaveStatusChip extends StatelessWidget {
  const LeaveStatusChip(this.status, {super.key});

  final LeaveStatus status;

  @override
  Widget build(BuildContext context) => StatusChip(
    label: status.label,
    tone: switch (status) {
      LeaveStatus.pending => ChipTone.pending,
      LeaveStatus.approved => ChipTone.success,
      LeaveStatus.rejected => ChipTone.danger,
    },
    icon: switch (status) {
      LeaveStatus.pending => LucideIcons.clock,
      LeaveStatus.approved => LucideIcons.check,
      LeaveStatus.rejected => LucideIcons.x,
    },
  );
}
