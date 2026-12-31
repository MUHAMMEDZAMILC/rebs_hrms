import 'dart:async';

/// Asks every open screen to load again.
class AppReload {
  final StreamController<bool> _requests = StreamController<bool>.broadcast();

  /// True when what is on screen no longer applies and must be dropped.
  Stream<bool> get requests => _requests.stream;

  void refresh() => _requests.add(false);

  void reset() => _requests.add(true);
}
