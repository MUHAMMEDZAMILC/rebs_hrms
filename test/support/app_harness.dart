import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:rebs_hrms/app.dart';
import 'package:rebs_hrms/core/database/app_database.dart';
import 'package:rebs_hrms/core/helper/app_binding.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';
import 'package:rebs_mock_server/rebs_mock_server.dart';
import 'package:shelf/shelf.dart' as shelf;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 15:00 on 2 Jan 2026 in the company timezone, so "latest five" has to cross
/// into December.
final DateTime testNow = DateTime.utc(2026, 1, 2, 9, 30);

/// Runs the mock server's own code without a socket, which widget tests need.
class ServerAdapter implements HttpClientAdapter {
  ServerAdapter(this.server);

  final MockServer server;

  /// Nothing can be reached.
  bool offline = false;
  final List<String> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add('${options.method} ${options.uri.path}');
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final body = <int>[
      if (requestStream != null)
        ...await requestStream.expand((b) => b).toList(),
    ];
    final timeout = options.receiveTimeout!;
    final response =
        await Future.sync(
          () => server.handler(
            shelf.Request(options.method, options.uri, body: body),
          ),
        ).timeout(
          timeout,
          onTimeout: () => throw DioException.receiveTimeout(
            timeout: timeout,
            requestOptions: options,
          ),
        );
    return ResponseBody.fromBytes(
      utf8.encode(await response.readAsString()),
      response.statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeGps implements LocationSource {
  LocationFailureKind? failure;
  GeoPoint? point;
  int calls = 0;

  @override
  Future<GeoPoint> current(OfficeConfig office) async {
    calls++;
    if (failure != null) throw LocationFailure(failure!);
    return point ?? GeoPoint(office.latitude, office.longitude, accuracy: 5);
  }
}

class TestApp {
  TestApp({DateTime Function()? now}) : now = now ?? (() => testNow) {
    server = MockServer(now: this.now);
    adapter = ServerAdapter(server);
  }

  final DateTime Function() now;
  final FakeGps gps = FakeGps();
  late MockServer server;
  late ServerAdapter adapter;
  late AppServices services;

  Future<AppServices> open({String path = inMemoryDatabasePath}) async =>
      services = await AppServices.create(
        database: await AppDatabase.open(databaseFactoryFfiNoIsolate, path),
        api: ApiService(baseUrl: 'http://mock', adapter: adapter),
        device: gps,
        clock: CompanyClock(now: now),
      );
}

/// Starts the real app against the real mock server code.
Future<TestApp> startApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  DateTime Function()? now,
  void Function(TestApp app)? before,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  final app = TestApp(now: now);
  addTearDown(() async {
    // An open in-memory database would be shared with the next test.
    await app.services.database.close();
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    Get.reset();
  });
  before?.call(app);
  await tester.pumpWidget(RebsApp(services: await app.open()));
  await settle(tester);
  return app;
}

/// Skeletons animate forever, so pump a fixed time instead of settling.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> openTab(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(ValueKey('nav_$name')));
  await settle(tester);
}
