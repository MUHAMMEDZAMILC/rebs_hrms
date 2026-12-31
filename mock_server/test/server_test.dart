import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:rebs_mock_server/rebs_mock_server.dart';
import 'package:test/test.dart';

void main() {
  late MockServer mock;
  late HttpServer server;

  // 14:30 on 2 Jan 2026 in the company timezone.
  final now = DateTime.utc(2026, 1, 2, 9);

  setUp(() async {
    mock = MockServer(
      now: () => now,
      slowDelay: const Duration(milliseconds: 150),
      holdDelay: const Duration(milliseconds: 600),
    );
    server = await mock.serve(port: 0);
  });
  tearDown(() => server.close(force: true));

  Uri url(String path) => Uri.parse('http://127.0.0.1:${server.port}$path');

  Future<(int, Map<String, dynamic>)> get(String path) async {
    final r = await http.get(url(path));
    return (r.statusCode, jsonDecode(r.body) as Map<String, dynamic>);
  }

  Future<(int, Map<String, dynamic>)> post(String path, Object body) async {
    final r = await http.post(url(path), body: jsonEncode(body));
    return (r.statusCode, jsonDecode(r.body) as Map<String, dynamic>);
  }

  Map<String, Object> event(
    String id,
    String type, {
    DateTime? at,
    double latitude = 11.2588,
  }) => {
    'eventId': id,
    'type': type,
    'occurredAt': (at ?? now).toIso8601String(),
    'latitude': latitude,
    'longitude': 75.7804,
  };

  Map<String, Object> leave(
    String id, {
    String type = 'casual',
    String start = '2026-01-05',
    String end = '2026-01-06',
    String reason = 'Family function',
  }) => {
    'requestId': id,
    'type': type,
    'startDate': start,
    'endDate': end,
    'reason': reason,
  };

  Future<List<dynamic>> records([String month = '2026-01']) async =>
      (await get('/attendance?month=$month')).$2['records'] as List;

  group('attendance', () {
    test('check-in, then check-out, then both are listed', () async {
      expect(
        (await post('/attendance/events', event('a', 'check_in'))).$1,
        201,
      );
      expect(
        (await post('/attendance/events', event('b', 'check_out'))).$1,
        201,
      );
      final today = (await records()).first as Map;
      expect(today['date'], '2026-01-02');
      expect(today['checkIn']['eventId'], 'a');
      expect(today['checkOut']['eventId'], 'b');
    });

    test('check-out without check-in is refused', () async {
      final (status, body) = await post(
        '/attendance/events',
        event('a', 'check_out'),
      );
      expect((status, body['code']), (422, 'CHECK_IN_REQUIRED'));
    });

    test('repeating an eventId returns the original, not a second', () async {
      final results = await Future.wait([
        for (var i = 0; i < 5; i++)
          post('/attendance/events', event('a', 'check_in')),
      ]);
      expect(results.map((r) => r.$1).toList()..sort(), [
        200,
        200,
        200,
        200,
        201,
      ]);
      expect(
        (await records()).where((r) => r['date'] == '2026-01-02'),
        hasLength(1),
      );
    });

    test('a different event for the same day is a conflict', () async {
      await post('/attendance/events', event('a', 'check_in'));
      final (status, body) = await post(
        '/attendance/events',
        event('b', 'check_in'),
      );
      expect((status, body['code']), (409, 'ATTENDANCE_EXISTS'));
    });

    test('an eventId cannot be reused for something else', () async {
      await post('/attendance/events', event('a', 'check_in'));
      final (status, body) = await post(
        '/attendance/events',
        event('a', 'check_out'),
      );
      expect((status, body['code']), (409, 'EVENT_ID_REUSED'));
    });

    test('distance is checked again on the server', () async {
      // 0.0017 degrees of latitude is about 189 m, 0.0019 about 211 m.
      final far = await post(
        '/attendance/events',
        event('a', 'check_in', latitude: 11.2588 + 0.0019),
      );
      expect((far.$1, far.$2['code']), (422, 'OUTSIDE_OFFICE_AREA'));
      final near = await post(
        '/attendance/events',
        event('b', 'check_in', latitude: 11.2588 + 0.0017),
      );
      expect(near.$1, 201);
    });

    test('future and very old times are refused', () async {
      for (final at in [
        now.add(const Duration(hours: 1)),
        now.subtract(const Duration(days: 8)),
      ]) {
        final (status, body) = await post(
          '/attendance/events',
          event('a', 'check_in', at: at),
        );
        expect((status, body['code']), (422, 'INVALID_TIMESTAMP'));
      }
    });

    test('the work date follows the company timezone', () async {
      // 20:00 UTC on 31 Dec is already 1 Jan in India; that day is taken.
      final (status, body) = await post(
        '/attendance/events',
        event('a', 'check_in', at: DateTime.utc(2025, 12, 31, 20)),
      );
      expect((status, body['code']), (409, 'ATTENDANCE_EXISTS'));
    });

    test('bad input is a 400', () async {
      expect((await get('/attendance?month=2026-13')).$1, 400);
      expect((await post('/attendance/events', {'eventId': 'a'})).$1, 400);
      expect((await post('/attendance/events', [1])).$1, 400);
    });
  });

  group('leave', () {
    test('a request is saved once and reserves balance', () async {
      expect((await post('/leave/requests', leave('a'))).$1, 201);
      expect((await post('/leave/requests', leave('a'))).$1, 200);
      final (_, balance) = await get('/leave/balance');
      expect(balance['balances'][0], {
        'type': 'casual',
        'available': 7,
        'total': 12,
      });
      expect((await get('/leave/requests')).$2['requests'], hasLength(4));
    });

    test('every rule is checked', () async {
      Future<Object?> errors(Map<String, Object> body) async {
        final (status, result) = await post('/leave/requests', body);
        expect(status, 422);
        return (result['fieldErrors'] as Map).keys.single;
      }

      expect(await errors(leave('a', start: '2026-01-01')), 'startDate');
      expect(await errors(leave('a', end: '2026-01-04')), 'endDate');
      expect(await errors(leave('a', end: '2026-02-30')), 'endDate');
      expect(await errors(leave('a', reason: 'a b c d e')), 'reason');
      expect(await errors(leave('a', type: 'other')), 'type');
      // 14 to 16 Jan is taken by the seeded pending request.
      expect(
        await errors(leave('a', start: '2026-01-16', end: '2026-01-17')),
        'endDate',
      );
      // Six sick days with five left.
      expect(
        await errors(
          leave('a', type: 'sick', start: '2026-01-05', end: '2026-01-10'),
        ),
        'endDate',
      );
    });
  });

  group('scenarios', () {
    Future<void> use(Scenario s) async =>
        expect((await post('/__mock/scenario', {'id': s.id})).$1, 200);

    Future<void> expectNoAnswer(Future<Object> call) => expectLater(
      call.timeout(const Duration(milliseconds: 300)),
      throwsA(isA<TimeoutException>()),
    );

    test('slow answers late but correctly', () async {
      await use(Scenario.slow);
      final watch = Stopwatch()..start();
      expect((await get('/employee/me')).$1, 200);
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(140));
    });

    test('server error fails everything except the controls', () async {
      await use(Scenario.serverError);
      expect((await get('/employee/me')).$1, 500);
      await use(Scenario.success);
      expect((await get('/employee/me')).$1, 200);
    });

    test('timeout before save leaves nothing behind', () async {
      await use(Scenario.timeoutBeforeSave);
      await expectNoAnswer(post('/attendance/events', event('a', 'check_in')));
      expect(mock.store.hasEvent('a'), isFalse);
    });

    test('timeout after save: the retry succeeds, with one record', () async {
      await use(Scenario.timeoutAfterSave);
      await expectNoAnswer(post('/attendance/events', event('a', 'check_in')));
      expect(
        (await post('/attendance/events', event('a', 'check_in'))).$1,
        200,
      );
      expect(
        (await records()).where((r) => r['date'] == '2026-01-02'),
        hasLength(1),
      );
    });

    test('duplicate attendance is a 409, and the day then exists', () async {
      await use(Scenario.duplicateAttendance);
      for (final type in ['check_in', 'check_out']) {
        final (status, body) = await post(
          '/attendance/events',
          event(type, type),
        );
        expect((status, body['code']), (409, 'ATTENDANCE_EXISTS'));
      }
    });

    test('leave rejection returns field errors', () async {
      await use(Scenario.leaveRejected);
      final (status, body) = await post('/leave/requests', leave('a'));
      expect(status, 422);
      expect(body['fieldErrors'], contains('startDate'));
    });

    test('reset restores the data and the normal scenario', () async {
      await post('/attendance/events', event('a', 'check_in'));
      await use(Scenario.serverError);
      expect((await post('/__mock/reset', {})).$2['current'], 'success');
      expect((await records()).first['date'], '2026-01-01');
    });
  });
}
