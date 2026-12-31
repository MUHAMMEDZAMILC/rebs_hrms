import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebs_hrms/core/error/api_exception.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/attendance/domain/attendance_problem.dart';
import 'package:rebs_hrms/features/attendance/domain/attendance_rules.dart';
import 'package:rebs_hrms/features/attendance/domain/geofence.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';
import 'package:rebs_mock_server/rebs_mock_server.dart';

import 'support/app_harness.dart';

void main() {
  late DateTime now;
  late TestApp app;

  Future<void> loadAll() async {
    await app.services.employees.me(Source.network);
    await app.services.attendance.overview(Source.network, 5);
  }

  setUp(() async {
    now = testNow;
    app = TestApp(now: () => now);
    await app.open();
    await loadAll();
  });
  tearDown(() async {
    await app.services.dispose();
    await app.services.database.close();
  });

  Future<AttendanceRecord> today() async =>
      (await app.services.attendance.overview(Source.cache, 5)).value.today;
  Future<void> record(EventType type) => app.services.attendance.record(type);
  Future<int> sync() => app.services.attendance.syncNow();
  Future<List<Map<String, Object?>>> rows() =>
      app.services.database.db.query('attendance_events', orderBy: 'seq');

  Map<String, dynamic>? serverDay(String date) =>
      (app.server.store.attendance(date.substring(0, 7))['records'] as List)
          .cast<Map<String, dynamic>>()
          .where((r) => r['date'] == date)
          .firstOrNull;

  group('rules', () {
    test('check-out without check-in is refused', () async {
      await expectLater(
        record(EventType.checkOut),
        throwsA(
          isA<AttendanceProblem>().having(
            (p) => p.title,
            'title',
            'Check in first',
          ),
        ),
      );
      expect(await rows(), isEmpty);
      expect(app.gps.calls, 0);
    });

    test('each action is allowed once, in order', () {
      bool allowed(EventType t, DayStatus s) =>
          AttendanceRules.check(t, s) == null;
      expect(allowed(EventType.checkIn, DayStatus.notCheckedIn), isTrue);
      expect(allowed(EventType.checkIn, DayStatus.checkedIn), isFalse);
      expect(allowed(EventType.checkIn, DayStatus.checkedOut), isFalse);
      expect(allowed(EventType.checkOut, DayStatus.checkedIn), isTrue);
      expect(allowed(EventType.checkOut, DayStatus.checkedOut), isFalse);
    });

    test('simultaneous taps save one event', () async {
      app.adapter.offline = true;
      final results = await Future.wait([
        for (var i = 0; i < 5; i++)
          record(EventType.checkIn).then((_) => true, onError: (_) => false),
      ]);
      expect(results.where((saved) => saved), hasLength(1));
      expect(await rows(), hasLength(1));
    });

    test('200 m is measured from the office', () {
      const office = OfficeConfig(
        name: 'Office',
        latitude: 11.2588,
        longitude: 75.7804,
        radiusMetres: 200,
        timezone: 'Asia/Kolkata',
        standardWork: Duration(hours: 8),
      );
      GeoPoint north(double metres, {double accuracy = 5}) =>
          GeoPoint(11.2588 + metres / 111195, 75.7804, accuracy: accuracy);
      expect(Geofence.check(north(195), office), isNull);
      expect(Geofence.check(north(205), office)!.message, contains('205 m'));
      expect(
        Geofence.check(north(0, accuracy: 2000), office)!.title,
        'Location is not precise enough',
      );
    });

    test('every location failure says what to do, and saves nothing', () async {
      const expected = {
        LocationFailureKind.denied: ProblemAction.retry,
        LocationFailureKind.deniedForever: ProblemAction.openAppSettings,
        LocationFailureKind.serviceOff: ProblemAction.openLocationSettings,
        LocationFailureKind.unavailable: ProblemAction.retry,
      };
      for (final MapEntry(key: kind, value: action) in expected.entries) {
        app.gps.failure = kind;
        await expectLater(
          record(EventType.checkIn),
          throwsA(
            isA<AttendanceProblem>().having((p) => p.action, 'action', action),
          ),
        );
      }
      expect(await rows(), isEmpty);
    });

    test('the working day follows the company timezone', () {
      final clock = CompanyClock(now: () => DateTime.utc(2026, 1, 2, 20));
      expect(clock.today(), DateTime(2026, 1, 3));
      clock.useTimezone('America/New_York');
      expect(clock.today(), DateTime(2026, 1, 2));
    });
  });

  group('sync', () {
    test('pending events survive a restart and sync in order', () async {
      final folder = await Directory.systemTemp.createTemp('rebs');
      addTearDown(() => folder.delete(recursive: true));
      final path = '${folder.path}/test.db';
      await app.services.dispose();
      await app.services.database.close();
      await app.open(path: path);
      await loadAll();

      app.adapter.offline = true;
      await record(EventType.checkIn);
      now = now.add(const Duration(hours: 2));
      await record(EventType.checkOut);
      await app.services.dispose();
      await app.services.database.close();

      await app.open(path: path);
      final restored = await today();
      expect(restored.sync, SyncState.pending);
      expect(restored.status, DayStatus.checkedOut);

      app.adapter
        ..offline = false
        ..requests.clear();
      expect(await sync(), 0);
      expect(app.adapter.requests, hasLength(2));
      final day = serverDay('2026-01-02')!;
      expect(day['checkIn']['occurredAt'], testNow.toIso8601String());
      expect(day['checkOut']['occurredAt'], now.toIso8601String());
      expect((await today()).sync, SyncState.synced);
    });

    test('saved but unanswered: the retry makes no duplicate', () async {
      // Shorter waits, because this test runs in real time.
      app.server = MockServer(
        now: () => now,
        holdDelay: const Duration(milliseconds: 300),
      )..scenario = Scenario.timeoutAfterSave;
      app.adapter = ServerAdapter(app.server);
      await app.services.dispose();
      await app.services.database.close();
      await app.open();
      await loadAll();

      await record(EventType.checkIn);
      expect(await sync(), 0);
      final posts = app.adapter.requests.where((r) => r.startsWith('POST'));
      expect(posts, hasLength(greaterThan(1)));
      final id = (await rows()).single['event_id'];
      expect(serverDay('2026-01-02')!['checkIn']['eventId'], id);
      expect((await today()).sync, SyncState.synced);
    });

    test('a failed check-in holds the check-out back', () async {
      app.server.scenario = Scenario.serverError;
      await record(EventType.checkIn);
      now = now.add(const Duration(hours: 1));
      await record(EventType.checkOut);
      app.adapter.requests.clear();
      expect(await sync(), 2);
      expect(app.adapter.requests.toSet(), {'POST /attendance/events'});
      final saved = await rows();
      expect(saved.first['attempts'], greaterThan(0));
      expect(saved.last['attempts'], 0);
      app.server.scenario = Scenario.success;
      expect(await sync(), 0);
    });

    test('409 is rejected, and the check-out can still follow', () async {
      app.server.scenario = Scenario.duplicateAttendance;
      final refusal = app.services.attendance.rejections.first;
      await record(EventType.checkIn);
      expect((await refusal).reason, contains('already exists'));
      expect(await sync(), 0);
      final record1 = await today();
      expect(record1.sync, SyncState.rejected);
      expect(record1.status, DayStatus.checkedIn);

      app.server.scenario = Scenario.success;
      now = now.add(const Duration(hours: 1));
      await record(EventType.checkOut);
      expect(await sync(), 0);
      expect((await today()).status, DayStatus.checkedOut);
    });

    test('a refused check-in takes its check-out with it, then a new one '
        'can be made', () async {
      app.adapter.offline = true;
      await record(EventType.checkIn);
      await record(EventType.checkOut);
      // Too old for the server by the time it is sent.
      now = now.add(const Duration(days: 8));
      app.adapter
        ..offline = false
        ..requests.clear();
      expect(await sync(), 0);
      expect(app.adapter.requests, hasLength(1));
      expect((await rows()).map((r) => r['status']), ['rejected', 'rejected']);

      await record(EventType.checkIn);
      expect(await sync(), 0);
      expect((await today()).sync, SyncState.synced);
    });

    test('a later success replaces an earlier refusal', () async {
      // The phone clock was an hour fast, and was then corrected.
      now = now.add(const Duration(hours: 1));
      app.adapter.offline = true;
      await record(EventType.checkIn);
      now = testNow;
      app.adapter.offline = false;
      await sync();
      expect((await today()).sync, SyncState.rejected);
      await record(EventType.checkIn);
      await sync();
      expect((await today()).sync, SyncState.synced);
    });

    test('a refresh from the server keeps pending events', () async {
      app.server.scenario = Scenario.serverError;
      await record(EventType.checkIn);
      await sync();
      app.server.scenario = Scenario.success;
      final fresh = await app.services.attendance.overview(Source.network, 5);
      expect(fresh.value.today.sync, SyncState.pending);
      expect(fresh.value.recent, hasLength(5));
    });
  });

  group('leave', () {
    final draft = LeaveDraft(
      type: LeaveType.casual,
      start: DateTime(2026, 1, 5),
      end: DateTime(2026, 1, 6),
      reason: 'Family function',
    );

    test('balance and requests stay readable offline', () async {
      await app.services.leave.load(Source.network);
      app.adapter.offline = true;
      final saved = (await app.services.leave.load(Source.cache)).value;
      expect(saved.requests, hasLength(3));
      expect(saved.balance.available[LeaveType.casual], 9);
      await expectLater(
        app.services.leave.submit(draft),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.network,
          ),
        ),
      );
    });

    test('server field errors reach the form', () async {
      app.server.scenario = Scenario.leaveRejected;
      await expectLater(
        app.services.leave.submit(draft),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldErrors.keys,
            'fields',
            contains('startDate'),
          ),
        ),
      );
    });
  });

  group('over a real socket', () {
    late HttpServer http;
    late MockServer server;
    late ApiService api;

    setUp(() async {
      server = MockServer(
        slowDelay: const Duration(milliseconds: 100),
        holdDelay: const Duration(seconds: 2),
      );
      http = await server.serve(port: 0);
      api = ApiService(
        baseUrl: 'http://127.0.0.1:${http.port}',
        responseTimeout: const Duration(milliseconds: 400),
      );
    });
    tearDown(() => http.close(force: true));

    Future<ApiErrorKind?> kindOf(Future<Object?> call) =>
        call.then((_) => null, onError: (Object e) => (e as ApiException).kind);

    test('each failure is told apart', () async {
      Future<Object?> get() => api.get('/employee/me');
      expect(await kindOf(get()), isNull);
      server.scenario = Scenario.slow;
      expect(await kindOf(get()), isNull);
      server.scenario = Scenario.timeoutBeforeSave;
      expect(await kindOf(get()), ApiErrorKind.timeout);
      server.scenario = Scenario.serverError;
      expect(await kindOf(get()), ApiErrorKind.server);
      server.scenario = Scenario.success;
      expect(
        await kindOf(api.post('/attendance/events', {'x': 1})),
        ApiErrorKind.refused,
      );
      expect(await kindOf(api.get('/nowhere')), ApiErrorKind.server);
      await http.close(force: true);
      expect(await kindOf(get()), ApiErrorKind.network);
    });
  });
}
