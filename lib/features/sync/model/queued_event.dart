import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';

/// A check-in or check-out as stored on the phone. [id] is created once, saved
/// before the first request, and sent unchanged with every retry.
class QueuedEvent {
  const QueuedEvent({
    required this.id,
    required this.type,
    required this.workDate,
    required this.occurredAt,
    required this.point,
    this.attempts = 0,
    this.nextAttemptAt = 0,
  });

  factory QueuedEvent.fromRow(Map<String, Object?> r) => QueuedEvent(
    id: r['event_id']! as String,
    type: EventType.parse(r['type']! as String),
    workDate: r['work_date']! as String,
    occurredAt: DateTime.parse(r['occurred_at']! as String),
    point: GeoPoint(
      (r['latitude']! as num).toDouble(),
      (r['longitude']! as num).toDouble(),
      accuracy: (r['accuracy']! as num).toDouble(),
    ),
    attempts: r['attempts']! as int,
    nextAttemptAt: r['next_attempt_at']! as int,
  );

  final String id;
  final EventType type;
  final String workDate;
  final DateTime occurredAt;
  final GeoPoint point;
  final int attempts;
  final int nextAttemptAt;

  Map<String, Object?> toRow() => {
    'event_id': id,
    'type': type.wire,
    'work_date': workDate,
    'occurred_at': occurredAt.toUtc().toIso8601String(),
    'latitude': point.latitude,
    'longitude': point.longitude,
    'accuracy': point.accuracy,
    'status': SyncState.pending.name,
  };

  Map<String, dynamic> toJson() => {
    'eventId': id,
    'type': type.wire,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
    'latitude': point.latitude,
    'longitude': point.longitude,
    'accuracy': point.accuracy,
  };
}
