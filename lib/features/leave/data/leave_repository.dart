import 'dart:async';

import 'package:rebs_hrms/core/database/app_database.dart';
import 'package:rebs_hrms/core/error/api_exception.dart';
import 'package:rebs_hrms/core/network/api_service.dart';
import 'package:rebs_hrms/core/state/load_controller.dart';
import 'package:rebs_hrms/core/time/company_clock.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';
import 'package:uuid/uuid.dart';

typedef LeaveData = ({LeaveBalance balance, List<LeaveRequest> requests});

abstract class LeaveRepository {
  /// Fires after the saved leave data changed.
  Stream<void> get changes;

  /// Balances, and requests newest first.
  Future<Fetched<LeaveData>> load(Source source);

  /// Needs a connection: leave is never queued.
  Future<void> submit(LeaveDraft draft);
}

class ApiLeaveRepository implements LeaveRepository {
  ApiLeaveRepository(this._api, this._database, this._clock);

  final ApiService _api;
  final AppDatabase _database;
  final CompanyClock _clock;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// The last submission without a definite answer. Sending the same request
  /// again reuses its ID, so the server cannot save it twice.
  ({String id, Json body})? _unanswered;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<Fetched<LeaveData>> load(Source source) async {
    if (source == Source.network) await _refresh();
    final balance = await _database.require(CacheKeys.leaveBalance);
    final requests = await _database.require(CacheKeys.leaveRequests);
    return Fetched((
      balance: LeaveBalance.fromJson(balance.value),
      requests: _parse(requests.value),
    ), _clock.at(requests.updatedAt));
  }

  List<LeaveRequest> _parse(Json json) => [
    for (final r in json['requests'] as List)
      LeaveRequest.fromJson(r as Json, _clock.at),
  ];

  /// Both are saved together, so the balance always matches the list.
  Future<void> _refresh() async {
    final [balance, requests] = await Future.wait([
      _api.get('/leave/balance'),
      _api.get('/leave/requests'),
    ]);
    try {
      LeaveBalance.fromJson(balance);
      _parse(requests);
    } on Object {
      throw const ApiException(
        'The server sent an answer the app cannot read.',
      );
    }
    final now = _clock.now();
    await _database.db.transaction((tx) async {
      await _database.write(CacheKeys.leaveBalance, balance, now, tx);
      await _database.write(CacheKeys.leaveRequests, requests, now, tx);
    });
  }

  @override
  Future<void> submit(LeaveDraft draft) async {
    final body = <String, dynamic>{
      'type': draft.type.name,
      'startDate': CompanyClock.dateKey(draft.start!),
      'endDate': CompanyClock.dateKey(draft.end!),
      'reason': draft.reason.trim(),
    };
    final previous = _unanswered;
    final same =
        previous != null &&
        body.entries.every((e) => previous.body[e.key] == e.value);
    final id = same ? previous.id : const Uuid().v4();
    _unanswered = (id: id, body: body);
    try {
      await _api.post('/leave/requests', {'requestId': id, ...body});
      _unanswered = null;
    } on ApiException catch (e) {
      if (e.isRefusal) _unanswered = null;
      if (e.kind == ApiErrorKind.timeout) {
        throw const ApiException(
          'The server did not confirm in time. Submit again: it will not be sent twice.',
          kind: ApiErrorKind.timeout,
        );
      }
      rethrow;
    }
    try {
      await _refresh();
    } on ApiException {
      // The request is accepted. The next load shows it.
    }
    _changes.add(null);
  }
}
