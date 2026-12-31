import 'dart:convert';

import 'package:rebs_hrms/core/error/api_exception.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:sqflite/sqflite.dart';

typedef CacheEntry = ({Json value, DateTime updatedAt});

/// Opens the SQLite file and stores whole API answers. Attendance has its own
/// tables because events need ordering, constraints and transactions.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static Future<AppDatabase> open(DatabaseFactory factory, String path) async =>
      AppDatabase._(
        await factory.openDatabase(
          path,
          options: OpenDatabaseOptions(version: 1, onCreate: _create),
        ),
      );

  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE attendance_events (
        seq INTEGER PRIMARY KEY AUTOINCREMENT,
        event_id TEXT NOT NULL UNIQUE,
        type TEXT NOT NULL,
        work_date TEXT NOT NULL,
        occurred_at TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        accuracy REAL NOT NULL,
        status TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        next_attempt_at INTEGER NOT NULL DEFAULT 0,
        error_code TEXT NOT NULL DEFAULT '',
        error_message TEXT NOT NULL DEFAULT ''
      )
    ''');
    // The last line of defence against a double tap.
    await db.execute('''
      CREATE UNIQUE INDEX one_pending_event
      ON attendance_events (work_date, type) WHERE status = 'pending'
    ''');
    await db.execute('''
      CREATE TABLE attendance_days (
        work_date TEXT PRIMARY KEY,
        check_in_at TEXT,
        check_out_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE cache_entries (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<CacheEntry?> read(String key) async {
    final rows = await db.query(
      'cache_entries',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return null;
    return (
      value: jsonDecode(rows.first['value']! as String) as Json,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        rows.first['updated_at']! as int,
        isUtc: true,
      ),
    );
  }

  /// Like [read], for screens that cannot show anything without it.
  Future<CacheEntry> require(String key) async =>
      await read(key) ?? (throw notCached);

  static const ApiException notCached = ApiException(
    'Connect once to load your data. After that it is available offline.',
    kind: ApiErrorKind.notCached,
  );

  Future<void> write(
    String key,
    Json value,
    DateTime updatedAt, [
    DatabaseExecutor? executor,
  ]) => (executor ?? db).insert('cache_entries', {
    'key': key,
    'value': jsonEncode(value),
    'updated_at': updatedAt.millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  /// Removes cached data and events, and keeps the reviewer's settings.
  Future<void> clearData() => db.transaction((tx) async {
    await tx.delete('attendance_events');
    await tx.delete('attendance_days');
    await tx.delete('cache_entries', where: "key NOT LIKE 'setting:%'");
  });

  Future<void> close() => db.close();
}

class CacheKeys {
  CacheKeys._();

  static const String employee = 'employee';
  static const String leaveBalance = 'leave_balance';
  static const String leaveRequests = 'leave_requests';
  static const String monthPrefix = 'month:';
  static const String apiUrl = 'setting:api_url';
  static const String location = 'setting:location';

  static String month(String month) => '$monthPrefix$month';
}
