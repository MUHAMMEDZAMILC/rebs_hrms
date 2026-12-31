import 'package:rebs_hrms/core/network/api_service.dart';

typedef MockScenario = ({String id, String label, String description});
typedef MockState = ({String current, List<MockScenario> available});

/// The mock server's own test endpoints. A real server has none of these.
abstract class MockControls {
  Future<MockState> load();

  Future<MockState> select(String id);

  Future<MockState> reset();
}

class ApiMockControls implements MockControls {
  ApiMockControls(this._api);

  final ApiService _api;

  @override
  Future<MockState> load() async => _parse(await _api.get('/__mock/scenario'));

  @override
  Future<MockState> select(String id) async =>
      _parse(await _api.post('/__mock/scenario', {'id': id}));

  @override
  Future<MockState> reset() async => _parse(await _api.post('/__mock/reset'));

  static MockState _parse(Json json) => (
    current: '${json['current']}',
    available: [
      for (final s in (json['available'] as List? ?? const []))
        (
          id: '${(s as Json)['id']}',
          label: '${s['label']}',
          description: '${s['description']}',
        ),
    ],
  );
}
