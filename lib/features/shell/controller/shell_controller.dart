import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:rebs_hrms/core/error/toast.dart';
import 'package:rebs_hrms/core/network/network_status.dart';
import 'package:rebs_hrms/core/state/app_reload.dart';
import 'package:rebs_hrms/features/attendance/data/attendance_repository.dart';

enum ShellTab { home, attendance, leave, profile }

/// Holds the open tab, and decides when to sync: at start, when the app comes
/// back to the front, and when a connection returns.
class ShellController extends GetxController with WidgetsBindingObserver {
  ShellController({
    required this._attendance,
    required this._network,
    required this._reload,
  });

  final AttendanceRepository _attendance;
  final NetworkStatus _network;
  final AppReload _reload;

  final Rx<ShellTab> tab = ShellTab.home.obs;

  final List<StreamSubscription<void>> _subscriptions = [];

  void select(ShellTab value) => tab.value = value;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _subscriptions
      ..add(_network.online.listen((_) => _syncAndRefresh()))
      ..add(
        _attendance.rejections.listen(
          (e) => Toast.show('${e.type.label} rejected. ${e.reason}'),
        ),
      );
    unawaited(_attendance.syncNow());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_syncAndRefresh());
  }

  Future<void> _syncAndRefresh() async {
    await _attendance.syncNow();
    if (!isClosed) _reload.refresh();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.onClose();
  }
}
