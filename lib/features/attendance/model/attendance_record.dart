enum SyncState { synced, pending, rejected }

enum EventType {
  checkIn('check_in', 'Check-in'),
  checkOut('check_out', 'Check-out');

  const EventType(this.wire, this.label);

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

  final String reason;
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.date,
    this.checkIn,
    this.checkOut,
    this.rejected = const [],
  });

  final DateTime date;

  final AttendanceEvent? checkIn;
  final AttendanceEvent? checkOut;

  final List<AttendanceEvent> rejected;

  List<AttendanceEvent> get events => [?checkIn, ?checkOut, ...rejected];

  DayStatus get status {
    if (checkIn == null) return DayStatus.notCheckedIn;
    return checkOut == null ? DayStatus.checkedIn : DayStatus.checkedOut;
  }

  SyncState get sync {
    if (rejected.isNotEmpty) return SyncState.rejected;
    return events.any((e) => e.sync == SyncState.pending)
        ? SyncState.pending
        : SyncState.synced;
  }

  String get rejection => rejected.map((e) => e.reason).join('\n');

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
