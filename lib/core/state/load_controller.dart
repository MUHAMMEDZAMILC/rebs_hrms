import 'dart:async';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:rebs_hrms/core/error/api_exception.dart';

/// Where a repository should read from.
enum Source { cache, network }

/// A value with the time the server last confirmed it.
class Fetched<T> {
  const Fetched(this.value, this.updatedAt);

  final T value;
  final DateTime updatedAt;
}

enum LoadStatus { loading, ready, error, offline }

/// Shared behaviour for every data screen: show what is saved on the phone at
/// once, then refresh it from the server. A failed refresh keeps the saved
/// data and marks it stale.
abstract class LoadController<T> extends GetxController {
  final Rx<LoadStatus> status = LoadStatus.loading.obs;
  final Rxn<Fetched<T>> result = Rxn<Fetched<T>>();
  final RxString message = ''.obs;

  /// The data on screen is saved data that could not be refreshed.
  final RxBool stale = false.obs;

  final List<StreamSubscription<void>> _subscriptions = [];
  int _run = 0;

  T? get data => result.value?.value;

  Future<Fetched<T>> fetch(Source source);

  /// Local data changed, so only the saved data is read again.
  void refreshOn(Stream<void> changes) =>
      _subscriptions.add(changes.listen((_) => refreshLocal()));

  void reloadOn(Stream<bool> requests) =>
      _subscriptions.add(requests.listen((reset) => load(reset: reset)));

  @override
  void onInit() {
    super.onInit();
    unawaited(load());
  }

  Future<void> load({bool reset = false}) async {
    final run = ++_run;
    bool outdated() => run != _run || isClosed;

    if (reset) {
      result.value = null;
      stale.value = false;
    }
    if (result.value == null) status.value = LoadStatus.loading;
    await refreshLocal();
    if (outdated()) return;
    try {
      final fetched = await fetch(Source.network);
      if (outdated()) return;
      stale.value = false;
      _show(fetched);
    } on Object catch (error, trace) {
      if (error is! ApiException) {
        log('Loading failed', error: error, stackTrace: trace);
      }
      final e = error is ApiException
          ? error
          : const ApiException(
              'The server sent an answer the app cannot read.',
            );
      if (outdated()) return;
      if (result.value != null) {
        stale.value = true;
        return;
      }
      message.value = e.message;
      status.value = e.kind == ApiErrorKind.network
          ? LoadStatus.offline
          : LoadStatus.error;
    }
  }

  Future<void> refreshLocal() async {
    final run = _run;
    try {
      final saved = await fetch(Source.cache);
      if (run == _run && !isClosed) _show(saved);
    } on ApiException catch (_) {
      // Nothing saved yet: the network decides what to show.
    } on Object catch (e, s) {
      log('Saved data is unreadable', error: e, stackTrace: s);
    }
  }

  void _show(Fetched<T> fetched) {
    result.value = fetched;
    status.value = LoadStatus.ready;
  }

  @override
  void onClose() {
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.onClose();
  }
}
