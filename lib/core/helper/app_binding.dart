import 'dart:async';

import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:rebs_hrms/core/config/app_config.dart';
import 'package:rebs_hrms/core/database/app_database.dart';
import 'package:rebs_hrms/core/location/device_location.dart';
import 'package:rebs_hrms/core/location/location_source.dart';
import 'package:rebs_hrms/core/location/simulated_location.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/core/network/network_status.dart';
import 'package:rebs_hrms/core/state/app_reload.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/attendance/data/attendance_repository.dart';
import 'package:rebs_hrms/features/attendance/data/attendance_store.dart';
import 'package:rebs_hrms/features/employee/data/employee_repository.dart';
import 'package:rebs_hrms/features/leave/data/leave_repository.dart';
import 'package:rebs_hrms/features/profile/data/mock_controls.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

/// Everything that lives as long as the app, built before the first frame.
class AppServices {
  const AppServices({
    required this.clock,
    required this.network,
    required this.reload,
    required this.api,
    required this.database,
    required this.location,
    required this.employees,
    required this.attendance,
    required this.leave,
    required this.controls,
  });

  /// The real app: SQLite on disk, HTTP, GPS and the phone's network state.
  static Future<AppServices> start() async {
    final database = await AppDatabase.open(
      sqflite.databaseFactory,
      p.join(await sqflite.getDatabasesPath(), 'rebs_hrms.db'),
    );
    final savedUrl = AppConfig.reviewerTools
        ? (await database.read(CacheKeys.apiUrl))?.value['url'] as String?
        : null;
    final services = await create(
      database: database,
      api: ApiService(baseUrl: savedUrl ?? AppConfig.defaultApiUrl),
      device: const DeviceLocation(),
      clock: CompanyClock(),
    );
    unawaited(services.network.start());
    return services;
  }

  /// Connects the parts. Tests pass their own edges and share the rest.
  static Future<AppServices> create({
    required AppDatabase database,
    required ApiService api,
    required LocationSource device,
    required CompanyClock clock,
  }) async {
    final location = SwitchableLocation(device, database);
    if (AppConfig.reviewerTools) await location.restore();
    final employees = ApiEmployeeRepository(api, database, clock);
    try {
      // Applies the saved company timezone before anything asks for "today".
      await employees.me(Source.cache);
    } on Object {
      // First start: the default applies until the server answers.
    }
    return AppServices(
      clock: clock,
      network: NetworkStatus(),
      reload: AppReload(),
      api: api,
      database: database,
      location: location,
      employees: employees,
      attendance: OfflineAttendanceRepository(
        api: api,
        store: AttendanceStore(database, clock),
        employees: employees,
        location: location,
        clock: clock,
      ),
      leave: ApiLeaveRepository(api, database, clock),
      controls: ApiMockControls(api),
    );
  }

  final CompanyClock clock;
  final NetworkStatus network;
  final AppReload reload;
  final ApiService api;
  final AppDatabase database;
  final SwitchableLocation location;
  final EmployeeRepository employees;
  final AttendanceRepository attendance;
  final LeaveRepository leave;
  final MockControls controls;

  Future<void> dispose() async {
    await attendance.dispose();
    await network.dispose();
  }
}

class AppBinding extends Bindings {
  AppBinding(this.services);

  final AppServices services;

  @override
  void dependencies() {
    Get
      ..put(services, permanent: true)
      ..put(services.clock, permanent: true)
      ..put(services.network, permanent: true)
      ..put<LeaveRepository>(services.leave, permanent: true);
  }
}
