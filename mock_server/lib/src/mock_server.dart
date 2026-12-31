import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:rebs_mock_server/src/api_error.dart';
import 'package:rebs_mock_server/src/scenario.dart';
import 'package:rebs_mock_server/src/store.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

class MockServer {
  MockServer({
    DateTime Function()? now,
    this.slowDelay = const Duration(seconds: 3),
    this.holdDelay = const Duration(seconds: 30),
    this.log,
  }) : store = Store(now: now);

  final Store store;

  /// Shorter than the app's timeout.
  final Duration slowDelay;

  /// Longer than the app's timeout.
  final Duration holdDelay;

  final void Function(String line)? log;

  Scenario scenario = Scenario.success;

  Future<HttpServer> serve({Object host = '127.0.0.1', int port = 8080}) =>
      io.serve(handler, host, port);

  late final Handler handler = const Pipeline()
      .addMiddleware(_logging)
      .addMiddleware(_errors)
      .addHandler(
        Cascade().add(_admin.call).add(_withScenario(_api.call)).handler,
      );

  // Test controls. Scenarios never apply to these.
  late final Router _admin =
      Router(notFoundHandler: (_) => Response.notFound(''))
        ..get('/__mock/scenario', (Request _) => _json(200, _scenarioState()))
        ..post('/__mock/scenario', (Request r) async {
          final chosen = Scenario.byId((await _body(r))['id']);
          if (chosen == null) {
            throw const ApiError(400, 'UNKNOWN_SCENARIO', 'Unknown scenario.');
          }
          scenario = chosen;
          return _json(200, _scenarioState());
        })
        ..post('/__mock/reset', (Request _) {
          scenario = Scenario.success;
          store.reset();
          return _json(200, _scenarioState());
        });

  Json _scenarioState() => {
    'current': scenario.id,
    'available': [for (final s in Scenario.values) s.toJson()],
  };

  late final Router _api =
      Router(
          notFoundHandler: (_) => _json(
            404,
            const ApiError(404, 'NOT_FOUND', 'No such endpoint.').toJson(),
          ),
        )
        ..get('/employee/me', (Request _) => _json(200, store.employee()))
        ..get(
          '/attendance',
          (Request r) =>
              _json(200, store.attendance(r.url.queryParameters['month'])),
        )
        ..post('/attendance/events', (Request r) async {
          final body = await _body(r);
          if (scenario == Scenario.duplicateAttendance) {
            store.addCompetingEvent(body);
          }
          return _saved(store.addEvent(body));
        })
        ..get('/leave/balance', (Request _) => _json(200, store.balance()))
        ..get(
          '/leave/requests',
          (Request _) => _json(200, store.leaveRequests()),
        )
        ..post('/leave/requests', (Request r) async {
          final body = await _body(r);
          if (scenario == Scenario.leaveRejected &&
              !store.hasLeaveRequest(body['requestId'])) {
            throw const ApiError(
              422,
              'VALIDATION_FAILED',
              'The server did not accept this request.',
              fieldErrors: {
                'startDate': 'Your team already has leave on this date',
              },
            );
          }
          return _saved(store.addLeave(body));
        });

  /// 201 for a new record, 200 for a repeat. Only a new record can lose its
  /// answer, so a retry with the same ID gets through.
  Future<Response> _saved(Saved saved) async {
    if (saved.created && scenario == Scenario.timeoutAfterSave) {
      return _hold();
    }
    return _json(saved.created ? 201 : 200, saved.body);
  }

  Handler _withScenario(Handler inner) => (request) async {
    switch (scenario) {
      case Scenario.slow:
        await Future<void>.delayed(slowDelay);
      case Scenario.timeoutBeforeSave:
        return _hold();
      case Scenario.serverError:
        throw const ApiError(
          500,
          'SERVER_ERROR',
          'The server had a problem. Please try again.',
        );
      case Scenario.success ||
          Scenario.timeoutAfterSave ||
          Scenario.duplicateAttendance ||
          Scenario.leaveRejected:
        break;
    }
    return inner(request);
  };

  Future<Response> _hold() async {
    await Future<void>.delayed(holdDelay);
    return _json(
      504,
      const ApiError(504, 'TIMEOUT', 'The server took too long.').toJson(),
    );
  }

  Handler _errors(Handler inner) => (request) async {
    try {
      return await inner(request);
    } on ApiError catch (e) {
      return _json(e.status, e.toJson());
    }
  };

  Handler _logging(Handler inner) => (request) async {
    final response = await inner(request);
    log?.call(
      '${response.statusCode} ${request.method} ${request.requestedUri.path}'
      '${request.requestedUri.hasQuery ? '?${request.requestedUri.query}' : ''}'
      '  [${scenario.id}]',
    );
    return response;
  };

  static Future<Json> _body(Request r) async {
    try {
      final decoded = jsonDecode(await r.readAsString());
      if (decoded is Json) return decoded;
    } on FormatException {
      // Reported below.
    }
    throw const ApiError(400, 'INVALID_JSON', 'Send a JSON object.');
  }

  static Response _json(int status, Object body) => Response(
    status,
    body: jsonEncode(body),
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}
