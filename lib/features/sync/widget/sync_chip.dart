import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/widget/status_chip.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';

extension SyncStateLabel on SyncState {
  String get label => switch (this) {
    SyncState.synced => 'Synced',
    SyncState.pending => 'Pending Sync',
    SyncState.rejected => 'Rejected',
  };
}

class SyncChip extends StatelessWidget {
  const SyncChip(this.state, {super.key});

  final SyncState state;

  @override
  Widget build(BuildContext context) => StatusChip(
    label: state.label,
    tone: switch (state) {
      SyncState.synced => ChipTone.success,
      SyncState.pending => ChipTone.pending,
      SyncState.rejected => ChipTone.danger,
    },
    icon: switch (state) {
      SyncState.synced => LucideIcons.check,
      SyncState.pending => LucideIcons.clock,
      SyncState.rejected => LucideIcons.x,
    },
  );
}
