import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/features/attendance/widget/attendance_list.dart';
import 'package:rebs_hrms/features/leave/controller/apply_leave_controller.dart';
import 'package:rebs_mock_server/rebs_mock_server.dart';

import 'support/app_harness.dart';

void main() {
  final action = find.byKey(const ValueKey('attendance_action'));

  testWidgets('home shows the employee, status, balance and five days', (
    tester,
  ) async {
    await startApp(tester);
    expect(find.text('Aisha Rahman'), findsOneWidget);
    expect(find.textContaining('REBS-1042'), findsOneWidget);
    expect(find.text('Not Checked In'), findsOneWidget);
    expect(find.text('9 days left'), findsOneWidget);
    expect(find.text('Thu, 1 Jan'), findsOneWidget);
    expect(find.text('Sat, 27 Dec'), findsOneWidget);
    expect(find.text('Fri, 26 Dec'), findsNothing);
  });

  testWidgets('a double tap checks in once, and the day is synced', (
    tester,
  ) async {
    final app = await startApp(tester);
    await tester.tap(action);
    await tester.tap(action);
    await settle(tester);
    expect(find.text('Checked In'), findsOneWidget);
    expect(find.text('Check out'), findsOneWidget);
    expect(find.text('Pending Sync'), findsNothing);
    expect(
      app.adapter.requests.where((r) => r == 'POST /attendance/events'),
      hasLength(1),
    );
  });

  testWidgets('offline check-in is Pending Sync, then Sync Now sends it', (
    tester,
  ) async {
    final app = await startApp(tester);
    app.adapter.offline = true;
    app.services.network.setOffline(true);
    await tester.tap(action);
    await settle(tester);
    expect(find.text('Checked In'), findsOneWidget);
    expect(find.text('Pending Sync'), findsWidgets);
    expect(find.textContaining('You are offline'), findsWidgets);

    await openTab(tester, 'attendance');
    expect(find.text('1 event waiting to sync'), findsOneWidget);
    app.adapter.offline = false;
    await tester.tap(find.byKey(const ValueKey('sync_now')));
    await settle(tester);
    expect(find.textContaining('waiting to sync'), findsNothing);
  });

  testWidgets('a returning connection syncs without a tap', (tester) async {
    final app = await startApp(tester);
    app.adapter.offline = true;
    app.services.network.setOffline(true);
    await tester.tap(action);
    await settle(tester);
    app.adapter.offline = false;
    app.services.network.setOffline(false);
    await settle(tester);
    expect(find.text('Pending Sync'), findsNothing);
    expect(await app.services.attendance.pendingCount(), 0);
  });

  testWidgets('a conflict shows Rejected with the reason', (tester) async {
    final app = await startApp(tester);
    app.server.scenario = Scenario.duplicateAttendance;
    await tester.tap(action);
    await settle(tester);
    expect(find.text('Rejected'), findsWidgets);
    expect(find.textContaining('already exists for this date'), findsWidgets);
    expect(find.text('Checked In'), findsOneWidget);
  });

  testWidgets('a blocked location explains itself and records nothing', (
    tester,
  ) async {
    final app = await startApp(tester);
    app.gps.failure = LocationFailureKind.deniedForever;
    await tester.tap(action);
    await settle(tester);
    expect(find.text('Location is blocked'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await settle(tester);
    expect(find.text('Not Checked In'), findsOneWidget);
    expect(await app.services.attendance.pendingCount(), 0);
  });

  testWidgets('loading, then an error with a retry', (tester) async {
    final app = await startApp(
      tester,
      before: (app) => app.server.scenario = Scenario.slow,
    );
    expect(find.text('Aisha Rahman'), findsNothing);
    expect(find.text('Could not load this page'), findsNothing);
    app.server.scenario = Scenario.serverError;
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(find.text('Could not load this page'), findsOneWidget);
    app.server.scenario = Scenario.success;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Aisha Rahman'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('leave form shows an error on every missing field', (
    tester,
  ) async {
    await startApp(tester);
    await openTab(tester, 'leave');
    await tester.tap(find.byKey(const ValueKey('apply_leave')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('submit_leave')));
    await settle(tester);
    expect(find.text('Choose a start date'), findsOneWidget);
    expect(find.text('Choose an end date'), findsOneWidget);
    expect(find.textContaining('Give a reason'), findsOneWidget);
  });

  testWidgets('a server refusal appears on the field, then leave is sent', (
    tester,
  ) async {
    final app = await startApp(tester);
    app.server.scenario = Scenario.leaveRejected;
    await openTab(tester, 'leave');
    await tester.tap(find.byKey(const ValueKey('apply_leave')));
    await settle(tester);
    Get.find<ApplyLeaveController>().setStart(DateTime(2026, 1, 5));
    await tester.enterText(
      find.byKey(const ValueKey('reason')),
      'Family function',
    );
    await tester.tap(find.byKey(const ValueKey('submit_leave')));
    await settle(tester);
    expect(
      find.text('Your team already has leave on this date'),
      findsOneWidget,
    );
    app.server.scenario = Scenario.success;
    await tester.tap(find.byKey(const ValueKey('submit_leave')));
    await settle(tester);
    expect(find.text('Family function'), findsOneWidget);
    expect(find.byKey(const ValueKey('submit_leave')), findsNothing);
  });

  testWidgets('home scrolled to the end clears the nav and status bars', (
    tester,
  ) async {
    await startApp(tester);
    double strip() => tester
        .widget<AnimatedOpacity>(find.byKey(const ValueKey('status_bar_strip')))
        .opacity;
    expect(strip(), 0);
    await tester.drag(find.text('Leave balance'), const Offset(0, -3000));
    await settle(tester);
    expect(strip(), 1);
    final list = tester.getRect(find.byType(AttendanceList).first);
    final nav = tester.getRect(find.byKey(const ValueKey('nav_home')));
    expect(list.bottom, lessThan(nav.top));
  });

  testWidgets("the gauge and today's row count up together", (tester) async {
    var now = testNow;
    await startApp(tester, now: () => now);
    await tester.tap(action);
    await settle(tester);
    now = now.add(const Duration(hours: 1, minutes: 10));
    await tester.pump(const Duration(seconds: 16));
    expect(find.text('1h 10m'), findsNWidgets(2));
  });
}
