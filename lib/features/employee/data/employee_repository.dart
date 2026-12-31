import 'package:rebs_hrms/core/database/app_database.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/employee/model/employee.dart';

abstract class EmployeeRepository {
  Future<Fetched<Employee>> me(Source source);
}

class ApiEmployeeRepository implements EmployeeRepository {
  ApiEmployeeRepository(this._api, this._database, this._clock);

  final ApiService _api;
  final AppDatabase _database;
  final CompanyClock _clock;

  @override
  Future<Fetched<Employee>> me(Source source) async {
    if (source == Source.network) {
      final json = await _api.get('/employee/me');
      Employee.fromJson(json); // Never replace good data with unreadable data.
      await _database.write(CacheKeys.employee, json, _clock.now());
    }
    final saved = await _database.require(CacheKeys.employee);
    final employee = Employee.fromJson(saved.value);
    _clock.useTimezone(employee.office.timezone);
    return Fetched(employee, _clock.at(saved.updatedAt));
  }
}
