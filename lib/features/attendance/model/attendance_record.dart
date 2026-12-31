enum SyncState { synced, pending, rejected }

enum EventType {
  checkIn('check_in', 'Check-in'),
  checkOut('check_out', 'Check-out');

  const EventType(this.wire, this.label);

  /// The name used by the API and the database.
  final String wire;
  final String label;

  static EventType parse(String wire) =>
      values.firstWhere((t) => t.wire == wire);
}

enum DayStatus { notCheckedIn, checkedIn, checkedOut }

class AttendanceEvent {
  const AttendanceEvent({
    required this.type,
    required this.at,
    this.sync = SyncState.synced,
    this.reason = '',
  });

  final EventType type;
  final DateTime at;
  final SyncState sync;

  /// Why the event was refused. Empty unless rejected.
  final String reason;
}

/// One employee's attendance for one company date: what the server has, plus
/// what this phone still has to send.
class AttendanceRecord {
  const AttendanceRecord({
    required this.date,
    this.checkIn,
    this.checkOut,
    this.rejected = const [],
  });

  final DateTime date;

  /// Synced or pending, never rejected.
  final AttendanceEvent? checkIn;
  final AttendanceEvent? checkOut;

  /// Refused events. They do not count towards the day.
  final List<AttendanceEvent> rejected;

  List<AttendanceEvent> get events => [?checkIn, ?checkOut, ...rejected];

  DayStatus get status {
    if (checkIn == null) return DayStatus.notCheckedIn;
    return checkOut == null ? DayStatus.checkedIn : DayStatus.checkedOut;
  }

  /// The state that most needs attention.
  SyncState get sync {
    if (rejected.isNotEmpty) return SyncState.rejected;
    return events.any((e) => e.sync == SyncState.pending)
        ? SyncState.pending
        : SyncState.synced;
  }

  String get rejection => rejected.map((e) => e.reason).join('\n');

  /// Worked time. A day still open counts up to [now] only when it is today.
  Duration? worked(DateTime now) {
    switch (status) {
      case DayStatus.notCheckedIn:
        return null;
      case DayStatus.checkedOut:
        return checkOut!.at.difference(checkIn!.at);
      case DayStatus.checkedIn:
        final today = DateTime(now.year, now.month, now.day) == date;
        if (!today || now.isBefore(checkIn!.at)) return null;
        return now.difference(checkIn!.at);
    }
  }
}
