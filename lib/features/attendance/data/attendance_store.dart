import 'dart:async';

import 'package:rebs_hrms/core/database/app_database.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/attendance/domain/attendance_rules.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';
import 'package:rebs_hrms/features/sync/model/queued_event.dart';
import 'package:sqflite/sqflite.dart';

/// Attendance in SQLite: `attendance_days` mirrors the server, and
/// `attendance_events` is this phone's own events with their sync state.
class AttendanceStore {
  AttendanceStore(this._database, this._clock);

  final AppDatabase _database;
  final CompanyClock _clock;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;

  /// Goes up with every synced event, so a month requested before the event
  /// was accepted is not written over it.
  int revision = 0;

  Database get _db => _database.db;

  void notify() => _changes.add(null);

  // Events

  /// Saves the event if the day allows it. The check and the insert share one
  /// transaction, so two taps cannot both pass.
  Future<void> add(QueuedEvent event) async {
    await _db.transaction((tx) async {
      final record = await _day(tx, event.workDate);
      final problem = AttendanceRules.check(event.type, record.status);
      if (problem != null) throw problem;
      await tx.insert('attendance_events', event.toRow());
    });
    notify();
  }

  Future<QueuedEvent?> oldestPending() async {
    final rows = await _db.query(
      'attendance_events',
      where: "status = 'pending'",
      orderBy: 'seq',
      limit: 1,
    );
    return rows.isEmpty ? null : QueuedEvent.fromRow(rows.first);
  }

  Future<int> pendingCount() async =>
      Sqflite.firstIntValue(
        await _db.rawQuery(
          "SELECT COUNT(*) FROM attendance_events WHERE status = 'pending'",
        ),
      ) ??
      0;

  /// The server has the event: it now counts as server data.
  Future<void> markSynced(QueuedEvent event) async {
    revision++;
    await _db.transaction((tx) async {
      await tx.update(
        'attendance_events',
        {'status': SyncState.synced.name},
        where: 'event_id = ?',
        whereArgs: [event.id],
      );
      final column = event.type == EventType.checkIn
          ? 'check_in_at'
          : 'check_out_at';
      // Two steps, because Android 10 and older lack SQLite's upsert.
      await tx.insert('attendance_days', {
        'work_date': event.workDate,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await tx.update(
        'attendance_days',
        {column: event.occurredAt.toUtc().toIso8601String()},
        where: 'work_date = ?',
        whereArgs: [event.workDate],
      );
    });
    notify();
  }

  /// [withCheckOut] also refuses the day's pending check-out, which has
  /// nothing to follow any more.
  Future<void> markRejected(
    QueuedEvent event,
    String code,
    String message, {
    required bool withCheckOut,
  }) async {
    await _db.transaction((tx) async {
      await tx.update(
        'attendance_events',
        {
          'status': SyncState.rejected.name,
          'error_code': code,
          'error_message': message,
        },
        where: 'event_id = ?',
        whereArgs: [event.id],
      );
      if (withCheckOut) {
        await tx.update(
          'attendance_events',
          {
            'status': SyncState.rejected.name,
            'error_code': 'CHECK_IN_REJECTED',
            'error_message': 'Not sent, because the check-in was rejected.',
          },
          where: "status = 'pending' AND type = ? AND work_date = ?",
          whereArgs: [EventType.checkOut.wire, event.workDate],
        );
      }
    });
    notify();
  }

  Future<void> postpone(QueuedEvent event, DateTime until) => _db.update(
    'attendance_events',
    {
      'attempts': event.attempts + 1,
      'next_attempt_at': until.millisecondsSinceEpoch,
    },
    where: 'event_id = ?',
    whereArgs: [event.id],
  );

  // Server data

  Future<void> saveMonth(String month, Json body) async {
    final records = (body['records'] as List).cast<Json>();
    String? time(Object? event) =>
        event == null ? null : (event as Json)['occurredAt'] as String;
    await _db.transaction((tx) async {
      await tx.delete(
        'attendance_days',
        where: 'work_date LIKE ?',
        whereArgs: ['$month-%'],
      );
      for (final r in records) {
        await tx.insert('attendance_days', {
          'work_date': r['date'] as String,
          'check_in_at': time(r['checkIn']),
          'check_out_at': time(r['checkOut']),
        });
      }
      await _database.write(CacheKeys.month(month), const {}, _clock.now(), tx);
    });
  }

  /// When [month], or any month if null, was last loaded.
  Future<DateTime?> updatedAt([String? month]) async {
    final rows = await _db.query(
      'cache_entries',
      columns: ['MAX(updated_at) AS at'],
      where: 'key LIKE ?',
      whereArgs: ['${CacheKeys.month(month ?? '')}%'],
    );
    final at = rows.first['at'] as int?;
    return at == null
        ? null
        : _clock.at(DateTime.fromMillisecondsSinceEpoch(at, isUtc: true));
  }

  // Combined view

  Future<AttendanceRecord> day(String date) => _day(_db, date);

  Future<AttendanceRecord> _day(DatabaseExecutor db, String date) async =>
      (await _records(db, 'work_date = ?', [date])).firstOrNull ??
      AttendanceRecord(date: CompanyClock.parseDate(date));

  /// Newest first.
  Future<List<AttendanceRecord>> month(String month) =>
      _records(_db, 'work_date LIKE ?', ['$month-%']);

  /// Newest first.
  Future<List<AttendanceRecord>> latest(int count) =>
      _records(_db, '1 = 1', const [], limit: count);

  Future<List<AttendanceRecord>> _records(
    DatabaseExecutor db,
    String where,
    List<Object?> args, {
    int? limit,
  }) async {
    final days = {
      for (final d in await db.query(
        'attendance_days',
        where: where,
        whereArgs: args,
        orderBy: 'work_date DESC',
        limit: limit,
      ))
        d['work_date']! as String: d,
    };
    final events = await db.query(
      'attendance_events',
      where: where,
      whereArgs: args,
      orderBy: 'seq',
    );
    final dates = {
      ...days.keys,
      for (final e in events)
        if (e['status'] != SyncState.synced.name) e['work_date']! as String,
    }.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final date in dates.take(limit ?? dates.length))
        _compose(
          date,
          days[date],
          events.where((e) => e['work_date'] == date).toList(),
        ),
    ];
  }

  AttendanceRecord _compose(
    String date,
    Map<String, Object?>? day,
    List<Map<String, Object?>> events,
  ) {
    AttendanceEvent? resolve(EventType type, String column) {
      final onServer = day?[column] as String?;
      if (onServer != null) {
        return AttendanceEvent(
          type: type,
          at: _clock.at(DateTime.parse(onServer)),
        );
      }
      return events
          .where((e) => e['type'] == type.wire && e['status'] == 'pending')
          .map(_event)
          .firstOrNull;
    }

    // Only the latest event of a type matters: an earlier refusal is history
    // once a new attempt is waiting or accepted.
    final latest = {for (final e in events) e['type']: e};
    return AttendanceRecord(
      date: CompanyClock.parseDate(date),
      checkIn: resolve(EventType.checkIn, 'check_in_at'),
      checkOut: resolve(EventType.checkOut, 'check_out_at'),
      rejected: [
        for (final e in latest.values)
          if (e['status'] == SyncState.rejected.name) _event(e),
      ],
    );
  }

  AttendanceEvent _event(Map<String, Object?> row) => AttendanceEvent(
    type: EventType.parse(row['type']! as String),
    at: _clock.at(DateTime.parse(row['occurred_at']! as String)),
    sync: SyncState.values.byName(row['status']! as String),
    reason: row['error_message']! as String,
  );
}
