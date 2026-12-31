import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:rebs_hrms/core/error/api_exception.dart';
import 'package:rebs_hrms/core/error/toast.dart';
import 'package:rebs_hrms/core/network/network_status.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/leave/controller/leave_controller.dart';
import 'package:rebs_hrms/features/leave/data/leave_repository.dart';
import 'package:rebs_hrms/features/leave/domain/leave_rules.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';

class ApplyLeaveController extends GetxController {
  ApplyLeaveController({
    required this._repository,
    required this._leave,
    required this._clock,
    required this._network,
  });

  final LeaveRepository _repository;
  final LeaveController _leave;
  final CompanyClock _clock;
  final NetworkStatus _network;

  final TextEditingController reasonInput = TextEditingController();

  final Rx<LeaveType> type = LeaveType.casual.obs;
  final Rxn<DateTime> start = Rxn<DateTime>();
  final Rxn<DateTime> end = Rxn<DateTime>();
  final RxString reason = ''.obs;

  final RxMap<String, String> errors = <String, String>{}.obs;
  final RxString formError = ''.obs;
  final RxBool submitting = false.obs;

  /// After the first attempt, errors update as the employee edits.
  bool _attempted = false;

  /// The server may have saved a request the list does not show yet.
  bool _unconfirmed = false;

  bool get offline => _network.offline.value;

  LeaveBalance? get balance => _leave.data?.balance;

  DateTime get today => _clock.today();

  int get reasonLength => LeaveRules.reasonLength(reason.value);

  LeaveDraft get draft => LeaveDraft(
    type: type.value,
    start: start.value,
    end: end.value,
    reason: reason.value,
  );

  @override
  void onInit() {
    super.onInit();
    reasonInput.addListener(() {
      if (reason.value == reasonInput.text) return;
      reason.value = reasonInput.text;
      _edited();
    });
  }

  void setType(LeaveType value) {
    type.value = value;
    _edited();
  }

  void setStart(DateTime value) {
    start.value = value;
    final e = end.value;
    if (e == null || e.isBefore(value)) end.value = value;
    _edited();
  }

  void setEnd(DateTime value) {
    end.value = value;
    _edited();
  }

  void _edited() {
    formError.value = '';
    if (_attempted) _validate();
  }

  bool _validate() {
    errors.assignAll(
      LeaveRules.validate(
        draft,
        today: today,
        balance: balance,
        existing: _leave.data?.requests ?? const [],
      ),
    );
    return errors.isEmpty;
  }

  /// True when the request was accepted.
  Future<bool> submit() async {
    if (submitting.value || offline) return false;
    _attempted = true;
    formError.value = '';
    if (!_validate()) return false;
    submitting.value = true;
    try {
      await _repository.submit(draft);
      _unconfirmed = false;
      Toast.show('Leave request sent for approval');
      return true;
    } on ApiException catch (e) {
      _unconfirmed = e.kind == ApiErrorKind.timeout;
      formError.value = e.message;
      errors.assignAll(e.fieldErrors);
      return false;
    } finally {
      submitting.value = false;
    }
  }

  @override
  void onClose() {
    if (_unconfirmed) _leave.load();
    reasonInput.dispose();
    super.onClose();
  }
}
