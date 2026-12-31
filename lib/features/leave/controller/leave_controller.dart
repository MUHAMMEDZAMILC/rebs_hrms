import 'package:get/get.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/features/leave/data/leave_repository.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';

class LeaveController extends LoadController<LeaveData> {
  LeaveController({required this._repository});

  final LeaveRepository _repository;

  /// Null shows every request.
  final Rxn<LeaveStatus> filter = Rxn<LeaveStatus>();

  List<LeaveRequest> get visible => (data?.requests ?? const [])
      .where((r) => filter.value == null || r.status == filter.value)
      .toList();

  @override
  void onInit() {
    super.onInit();
    refreshOn(_repository.changes);
  }

  @override
  Future<Fetched<LeaveData>> fetch(Source source) => _repository.load(source);
}
