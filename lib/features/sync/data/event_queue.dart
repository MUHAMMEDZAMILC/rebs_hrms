import 'dart:async';

import 'package:rebs_hrms/core/error/api_exception.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/features/attendance/data/attendance_store.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';
import 'package:rebs_hrms/features/sync/model/queued_event.dart';

/// Sends saved attendance events one at a time, oldest first.
///
/// An event leaves the queue only when the server has accepted or refused it.
/// After a timeout nobody knows whether it was saved, so it stays pending and
/// is sent again with the same ID, which the server recognises.
class EventQueue {
  EventQueue(
    this._api,
    this._store, {
    this.onConflict,
    this.backoff = defaultBackoff,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const List<Duration> defaultBackoff = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 45),
    Duration(minutes: 2),
    Duration(minutes: 5),
  ];

  final ApiService _api;
  final AttendanceStore _store;

  /// Called when the server already has attendance for this date, to load it.
  final Future<void> Function(String workDate)? onConflict;
  final List<Duration> backoff;
  final DateTime Function() _now;

  final StreamController<AttendanceEvent> _rejections =
      StreamController<AttendanceEvent>.broadcast();

  Stream<AttendanceEvent> get rejections => _rejections.stream;

  Future<void>? _running;
  bool _again = false;
  bool _force = false;
  bool _closed = false;
  Timer? _timer;

  /// Runs at most once at a time. A call during a run makes it go round once
  /// more. [force] ignores the waiting time after a failure.
  Future<void> sync({bool force = false}) {
    if (_closed) return Future.value();
    _force = _force || force;
    _again = true;
    return _running ??= _run().whenComplete(() {
      _running = null;
      // A call that arrived just as the run ended.
      if (_again) unawaited(sync());
    });
  }

  Future<void> _run() async {
    _timer?.cancel();
    while (_again && !_closed) {
      _again = false;
      final force = _force;
      _force = false;
      await _drain(force);
    }
  }

  Future<void> _drain(bool force) async {
    while (!_closed) {
      final event = await _store.oldestPending();
      if (event == null) return;
      final wait = event.nextAttemptAt - _now().millisecondsSinceEpoch;
      if (!force && wait > 0) return _wakeIn(Duration(milliseconds: wait));
      // Later events wait behind a failed one, which keeps their order.
      if (!await _send(event)) return;
    }
  }

  /// False when the event must be tried again later.
  Future<bool> _send(QueuedEvent event) async {
    try {
      await _api.post('/attendance/events', event.toJson());
      await _store.markSynced(event);
      return true;
    } on ApiException catch (e) {
      if (!e.isRefusal) {
        final wait = backoff[event.attempts.clamp(0, backoff.length - 1)];
        await _store.postpone(event, _now().add(wait));
        _wakeIn(wait);
        return false;
      }
      final exists = e.code == ApiException.attendanceExists;
      if (exists) {
        try {
          await onConflict?.call(event.workDate);
        } on ApiException {
          // The next refresh loads it.
        }
      }
      await _store.markRejected(
        event,
        e.code,
        e.message,
        // If a check-in already exists, a check-out can still follow it.
        withCheckOut: event.type == EventType.checkIn && !exists,
      );
      _rejections.add(
        AttendanceEvent(
          type: event.type,
          at: event.occurredAt,
          sync: SyncState.rejected,
          reason: e.message,
        ),
      );
      return true;
    }
  }

  void _wakeIn(Duration wait) {
    _timer?.cancel();
    if (!_closed) _timer = Timer(wait, () => unawaited(sync()));
  }

  Future<void> dispose() async {
    _closed = true;
    _timer?.cancel();
    await _running;
    await _rejections.close();
  }
}
