import 'dart:async';

class AppReload {
  final StreamController<bool> _requests = StreamController<bool>.broadcast();

  Stream<bool> get requests => _requests.stream;

  void refresh() => _requests.add(false);

  void reset() => _requests.add(true);
}
