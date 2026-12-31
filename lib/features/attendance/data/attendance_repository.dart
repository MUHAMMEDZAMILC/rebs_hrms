import 'dart:async';

import 'package:rebs_hrms/core/database/app_database.dart';
import 'package:rebs_hrms/core/error/api_exception.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/attendance/data/attendance_store.dart';
import 'package:rebs_hrms/features/attendance/domain/attendance_problem.dart';
import 'package:rebs_hrms/features/attendance/domain/attendance_rules.dart';
import 'package:rebs_hrms/features/attendance/domain/geofence.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';
import 'package:rebs_hrms/features/employee/data/employee_repository.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';
import 'package:rebs_hrms/features/sync/data/event_queue.dart';
import 'package:rebs_hrms/features/sync/model/queued_event.dart';
import 'package:uuid/uuid.dart';

typedef AttendanceOverview = ({
  AttendanceRecord today,
  List<AttendanceRecord> recent,
});

abstract class AttendanceRepository {
  /// Fires after any change to the attendance saved on this phone.
  Stream<void> get changes;

  /// Events the server refused, as it happens.
  Stream<AttendanceEvent> get rejections;

  /// Today, and the newest [count] records across month boundaries.
  Future<Fetched<AttendanceOverview>> overview(Source source, int count);

  /// Newest first.
  Future<Fetched<List<AttendanceRecord>>> month(Source source, DateTime month);

  /// Checks the rules and the location, saves the event on this phone, and
  /// starts sending it. Throws [AttendanceProblem].
  Future<void> record(EventType type);

  Future<int> pendingCount();

  /// Tries to send every pending event now. Returns how many still wait.
  Future<int> syncNow();

  Future<void> dispose();
}

class OfflineAttendanceRepository implements AttendanceRepository {
  OfflineAttendanceRepository({
    required this._api,
    required this._store,
    required this._employees,
    required this._location,
    required this._clock,
    List<Duration> backoff = EventQueue.defaultBackoff,
  }) {
    queue = EventQueue(
      _api,
      _store,
      onConflict: (date) => _refreshMonth(date.substring(0, 7)),
      backoff: backoff,
    );
  }

  final ApiService _api;
  final AttendanceStore _store;
  final EmployeeRepository _employees;
  final LocationSource _location;
  final CompanyClock _clock;
  late final EventQueue queue;

  @override
  Stream<void> get changes => _store.changes;

  @override
  Stream<AttendanceEvent> get rejections => queue.rejections;

  @override
  Future<Fetched<AttendanceOverview>> overview(Source source, int count) async {
    final today = _clock.today();
    if (source == Source.network) {
      await _refreshMonth(CompanyClock.monthKey(today));
      // Early in a month the newest records are still in the previous one.
      if ((await _store.latest(count)).length < count) {
        await _refreshMonth(
          CompanyClock.monthKey(DateTime(today.year, today.month - 1)),
        );
      }
    }
    final updatedAt = await _store.updatedAt();
    if (updatedAt == null) throw AppDatabase.notCached;
    return Fetched((
      today: await _store.day(CompanyClock.dateKey(today)),
      recent: await _store.latest(count),
    ), updatedAt);
  }

  @override
  Future<Fetched<List<AttendanceRecord>>> month(
    Source source,
    DateTime month,
  ) async {
    final key = CompanyClock.monthKey(month);
    if (source == Source.network) await _refreshMonth(key);
    final records = await _store.month(key);
    final updatedAt = await _store.updatedAt(key);
    if (updatedAt != null) return Fetched(records, updatedAt);
    // A new month that began offline still shows this phone's own events.
    final any = await _store.updatedAt();
    if (records.isEmpty || any == null) {
      throw const ApiException(
        'This month is not saved on this phone. Connect to load it.',
        kind: ApiErrorKind.notCached,
      );
    }
    return Fetched(records, any);
  }

  /// If an event was accepted while the month was on its way, the answer may
  /// not include it, so it is requested again.
  Future<void> _refreshMonth(String month) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final before = _store.revision;
      final body = await _api.get('/attendance', query: {'month': month});
      if (before != _store.revision) continue;
      try {
        return await _store.saveMonth(month, body);
      } on TypeError {
        throw const ApiException(
          'The server sent an answer the app cannot read.',
        );
      }
    }
  }

  @override
  Future<void> record(EventType type) async {
    final OfficeConfig office;
    final AttendanceRecord today;
    try {
      office = (await _employees.me(Source.cache)).value.office;
      today = (await overview(Source.cache, 1)).value.today;
    } on ApiException {
      throw _notLoaded;
    }
    // Before asking for a location: no point if the day does not allow it.
    final early = AttendanceRules.check(type, today.status);
    if (early != null) throw early;

    final GeoPoint point;
    try {
      point = await _location.current(office);
    } on LocationFailure catch (e) {
      throw _locationProblem(e.kind);
    }
    final outside = Geofence.check(point, office);
    if (outside != null) throw outside;

    final now = _clock.now();
    await _store.add(
      QueuedEvent(
        id: const Uuid().v4(),
        type: type,
        workDate: CompanyClock.dateKey(now),
        occurredAt: now,
        point: point,
      ),
    );
    unawaited(queue.sync(force: true));
  }

  static const AttendanceProblem _notLoaded = AttendanceProblem(
    'Connect once first',
    'The app needs to load your office settings before you can record attendance offline.',
  );

  static AttendanceProblem _locationProblem(LocationFailureKind kind) =>
      switch (kind) {
        LocationFailureKind.denied => const AttendanceProblem(
          'Location permission needed',
          'Allow location so the app can confirm you are at the office.',
          action: ProblemAction.retry,
        ),
        LocationFailureKind.deniedForever => const AttendanceProblem(
          'Location is blocked',
          'Location is turned off for this app. Allow it in Settings, then try again.',
          action: ProblemAction.openAppSettings,
        ),
        LocationFailureKind.serviceOff => const AttendanceProblem(
          'Location is turned off',
          'Turn on location on your phone, then try again.',
          action: ProblemAction.openLocationSettings,
        ),
        LocationFailureKind.unavailable => const AttendanceProblem(
          'Could not find your location',
          'Move near a window or outdoors and try again.',
          action: ProblemAction.retry,
        ),
      };

  @override
  Future<int> pendingCount() => _store.pendingCount();

  @override
  Future<int> syncNow() async {
    await queue.sync(force: true);
    return pendingCount();
  }

  @override
  Future<void> dispose() => queue.dispose();
}
