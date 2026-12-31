import 'package:rebs_hrms/core/time/company_clock.dart';

enum LeaveType {
  casual('Casual'),
  sick('Sick');

  const LeaveType(this.label);

  final String label;
}

enum LeaveStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  const LeaveStatus(this.label);

  final String label;
}

class LeaveBalance {
  const LeaveBalance({required this.available, required this.total});

  factory LeaveBalance.fromJson(Map<String, dynamic> j) {
    final rows = (j['balances'] as List).cast<Map<String, dynamic>>();
    Map<LeaveType, int> column(String name) => {
      for (final r in rows)
        LeaveType.values.byName(r['type'] as String): (r[name] as num).toInt(),
    };
    return LeaveBalance(available: column('available'), total: column('total'));
  }

  final Map<LeaveType, int> available;
  final Map<LeaveType, int> total;

  int availableFor(LeaveType type) => available[type] ?? 0;
  int totalFor(LeaveType type) => total[type] ?? 0;
}

/// What the employee fills in. Dates carry no time.
class LeaveDraft {
  const LeaveDraft({
    required this.type,
    this.start,
    this.end,
    this.reason = '',
  });

  final LeaveType type;
  final DateTime? start;
  final DateTime? end;
  final String reason;

  /// Every calendar day counts, both ends included.
  int get days {
    final s = start, e = end;
    if (s == null || e == null || e.isBefore(s)) return 0;
    return DateTime.utc(
          e.year,
          e.month,
          e.day,
        ).difference(DateTime.utc(s.year, s.month, s.day)).inDays +
        1;
  }
}

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.type,
    required this.start,
    required this.end,
    required this.reason,
    required this.status,
    required this.submittedAt,
    this.note = '',
  });

  /// [at] turns an instant into company time.
  factory LeaveRequest.fromJson(
    Map<String, dynamic> j,
    DateTime Function(DateTime) at,
  ) => LeaveRequest(
    id: j['id'] as String,
    type: LeaveType.values.byName(j['type'] as String),
    start: CompanyClock.parseDate(j['startDate'] as String),
    end: CompanyClock.parseDate(j['endDate'] as String),
    reason: j['reason'] as String,
    status: LeaveStatus.values.byName(j['status'] as String),
    submittedAt: at(DateTime.parse(j['submittedAt'] as String)),
    note: (j['note'] as String?) ?? '',
  );

  final String id;
  final LeaveType type;
  final DateTime start;
  final DateTime end;
  final String reason;
  final LeaveStatus status;
  final DateTime submittedAt;

  /// The reviewer's remark, if any.
  final String note;

  int get days => LeaveDraft(type: type, start: start, end: end).days;
}
