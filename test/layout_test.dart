import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_mock_server/rebs_mock_server.dart';

import 'support/app_harness.dart';

/// Any overflow throws, so opening each page in each state is the check.
void main() {
  const sizes = {
    'small phone, large text': (Size(320, 568), 1.3),
    'common Android': (Size(360, 800), 1.0),
    'large phone': (Size(430, 932), 1.0),
    'tablet': (Size(800, 1280), 1.0),
  };
  for (final MapEntry(key: name, value: (size, scale)) in sizes.entries) {
    Future<void> visitAll(WidgetTester tester, String state) async {
      for (final tab in ['attendance', 'leave', 'profile', 'home']) {
        await openTab(tester, tab);
        expect(tester.takeException(), isNull, reason: '$tab, $state');
      }
    }

    testWidgets('no overflow: $name', (tester) async {
      final app = await startApp(tester, size: size, textScale: scale);
      await visitAll(tester, 'normal');

      final action = find.byKey(const ValueKey('attendance_action'));
      app.gps.failure = LocationFailureKind.deniedForever;
      await tester.tap(action);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'problem sheet');
      await tester.tap(find.text('Close'));
      await settle(tester);

      app.gps.failure = null;
      app.adapter.offline = true;
      app.services.network.setOffline(true);
      await tester.tap(action);
      await settle(tester);
      await visitAll(tester, 'offline, pending');

      app.adapter.offline = false;
      app.server.scenario = Scenario.duplicateAttendance;
      app.services.network.setOffline(false);
      await settle(tester);
      await visitAll(tester, 'rejected');

      await openTab(tester, 'leave');
      await tester.tap(find.byKey(const ValueKey('apply_leave')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('submit_leave')));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'apply leave');
    });

    testWidgets('no overflow without data: $name', (tester) async {
      await startApp(
        tester,
        size: size,
        textScale: scale,
        before: (app) => app.adapter.offline = true,
      );
      expect(find.text('Cannot reach the server'), findsOneWidget);
      await visitAll(tester, 'nothing saved');
    });
  }
}
