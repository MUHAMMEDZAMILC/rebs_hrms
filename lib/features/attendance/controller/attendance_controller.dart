import 'package:get/get.dart';
import 'package:rebs_hrms/core/error/toast.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/attendance/data/attendance_repository.dart';
import 'package:rebs_hrms/features/attendance/model/attendance_record.dart';

class AttendanceController extends LoadController<List<AttendanceRecord>> {
  AttendanceController({required this._repository, required this._clock});

  final AttendanceRepository _repository;
  final CompanyClock _clock;

  late final Rx<DateTime> month = _firstOf(_clock.today()).obs;

  /// Null shows every record.
  final Rxn<SyncState> filter = Rxn<SyncState>();
  final RxInt pending = 0.obs;
  final RxBool syncing = false.obs;

  static DateTime _firstOf(DateTime d) => DateTime(d.year, d.month);

  bool get canGoForward => month.value.isBefore(_firstOf(_clock.today()));

  List<AttendanceRecord> get visible {
    final wanted = filter.value;
    return (data ?? const [])
        .where((r) => wanted == null || r.events.any((e) => e.sync == wanted))
        .toList();
  }

  int get daysPresent => (data ?? const [])
      .where((r) => r.status != DayStatus.notCheckedIn)
      .length;

  Duration get totalWorked {
    final now = _clock.now();
    return (data ?? const []).fold(
      Duration.zero,
      (sum, r) => sum + (r.worked(now) ?? Duration.zero),
    );
  }

  @override
  void onInit() {
    super.onInit();
    refreshOn(_repository.changes);
  }

  @override
  Future<Fetched<List<AttendanceRecord>>> fetch(Source source) async {
    final wanted = month.value;
    pending.value = await _repository.pendingCount();
    return _repository.month(source, wanted);
  }

  void moveMonth(int step) {
    if (step > 0 && !canGoForward) return;
    month.value = DateTime(month.value.year, month.value.month + step);
    load(reset: true);
  }

  Future<void> syncNow() async {
    if (syncing.value) return;
    syncing.value = true;
    try {
      final before = await _repository.pendingCount();
      var refused = 0;
      final listener = _repository.rejections.listen((_) => refused++);
      final int left;
      try {
        left = await _repository.syncNow();
        await Future<void>.delayed(Duration.zero);
      } finally {
        await listener.cancel();
      }
      pending.value = left;
      // The refusal has its own message.
      if (refused > 0) return;
      Toast.show(switch ((before, left)) {
        (0, _) => 'Everything is already synced',
        (_, 0) => 'All attendance is synced',
        _ => 'Could not sync yet. Your attendance is safe on this phone.',
      });
    } finally {
      syncing.value = false;
    }
  }
}
