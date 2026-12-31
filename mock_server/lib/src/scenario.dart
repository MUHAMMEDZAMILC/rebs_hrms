/// Server behaviours a reviewer can switch on. Each stays on until changed.
enum Scenario {
  success('success', 'Normal', 'Every request is answered normally.'),
  slow('slow', 'Slow', 'Every answer is delayed, but arrives in time.'),
  timeoutBeforeSave(
    'timeout_before_save',
    'No answer',
    'No request is answered in time and nothing is saved.',
  ),
  timeoutAfterSave(
    'timeout_after_save',
    'Saved, no answer',
    'A submission is saved but its answer never arrives. Sending it again with the same ID is answered.',
  ),
  serverError('server_error', 'Server error', 'Every request fails with 500.'),
  duplicateAttendance(
    'duplicate_attendance',
    'Already recorded',
    'Another device records the attendance first, so the app gets a 409.',
  ),
  leaveRejected(
    'leave_rejected',
    'Reject leave',
    'Leave that passes the app checks is refused with field errors.',
  );

  const Scenario(this.id, this.label, this.description);

  final String id;
  final String label;
  final String description;

  static Scenario? byId(Object? id) =>
      values.where((s) => s.id == id).firstOrNull;

  Map<String, String> toJson() => {
    'id': id,
    'label': label,
    'description': description,
  };
}
