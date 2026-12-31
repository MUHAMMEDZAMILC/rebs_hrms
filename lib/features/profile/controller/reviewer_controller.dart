import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:rebs_hrms/core/database/app_database.dart';
import 'package:rebs_hrms/core/error/api_exception.dart';
import 'package:rebs_hrms/core/error/toast.dart';
import 'package:rebs_hrms/core/location/simulated_location.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/core/state/app_reload.dart';
import 'package:rebs_hrms/features/profile/data/mock_controls.dart';

/// Drives the reviewer tools: server address, scenario and location.
class ReviewerController extends GetxController {
  ReviewerController({
    required this._api,
    required this._database,
    required this._controls,
    required this._reload,
    required this.location,
  });

  final ApiService _api;
  final AppDatabase _database;
  final MockControls _controls;
  final AppReload _reload;
  final SwitchableLocation location;

  late final TextEditingController address = TextEditingController(
    text: _api.baseUrl,
  );
  final RxString addressError = ''.obs;

  /// Null while the server cannot be reached.
  final Rxn<MockState> server = Rxn<MockState>();
  final RxBool busy = false.obs;

  @override
  void onInit() {
    super.onInit();
    unawaited(_run(_controls.load, quiet: true));
  }

  Future<void> refreshServer() => _run(_controls.load);

  Future<void> selectScenario(String id) => _run(() => _controls.select(id));

  /// Starting data on the server, and nothing left on this phone.
  Future<void> resetAll() => _run(() async {
    final state = await _controls.reset();
    await _database.clearData();
    _reload.reset();
    Toast.show('Server and phone data reset');
    return state;
  });

  Future<void> saveAddress() async {
    final value = address.text.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !const {'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty) {
      addressError.value = 'Enter an address such as http://192.168.1.5:8080';
      return;
    }
    addressError.value = '';
    _api.baseUrl = value;
    await _database.write(CacheKeys.apiUrl, {'url': value}, DateTime.now());
    await _run(_controls.load);
    _reload.refresh();
  }

  Future<void> _run(
    Future<MockState> Function() call, {
    bool quiet = false,
  }) async {
    if (busy.value) return;
    busy.value = true;
    try {
      server.value = await call();
    } on ApiException catch (e) {
      server.value = null;
      if (!quiet) Toast.show(e.message);
    } finally {
      busy.value = false;
    }
  }

  @override
  void onClose() {
    address.dispose();
    super.onClose();
  }
}
