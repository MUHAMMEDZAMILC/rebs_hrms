import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class NetworkStatus {
  final RxBool offline = false.obs;

  final StreamController<void> _online = StreamController<void>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Stream<void> get online => _online.stream;

  Future<void> start() async {
    final connectivity = Connectivity();
    _subscription = connectivity.onConnectivityChanged.listen(_apply);
    _apply(await connectivity.checkConnectivity());
  }

  void _apply(List<ConnectivityResult> results) =>
      setOffline(results.every((r) => r == ConnectivityResult.none));

  void setOffline(bool value) {
    if (value == offline.value) return;
    offline.value = value;
    if (!value) _online.add(null);
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _online.close();
  }
}
