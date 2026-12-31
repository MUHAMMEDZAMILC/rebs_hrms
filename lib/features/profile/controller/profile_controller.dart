import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/features/employee/data/employee_repository.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';

class ProfileController extends LoadController<Employee> {
  ProfileController({required this._repository});

  final EmployeeRepository _repository;

  @override
  Future<Fetched<Employee>> fetch(Source source) => _repository.me(source);
}
