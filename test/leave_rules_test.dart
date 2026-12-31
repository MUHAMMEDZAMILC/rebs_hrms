import 'package:flutter_test/flutter_test.dart';
import 'package:rebs_hrms/features/leave/domain/leave_rules.dart';
import 'package:rebs_hrms/features/leave/model/leave_models.dart';

void main() {
  final today = DateTime(2026, 1, 2);
  LeaveRequest existing(LeaveStatus status) => LeaveRequest(
    id: '1',
    type: LeaveType.sick,
    start: DateTime(2026, 1, 10),
    end: DateTime(2026, 1, 12),
    reason: 'x',
    status: status,
    submittedAt: today,
  );
  Map<String, String> check(
    int from,
    int to, {
    String reason = 'Family function',
    LeaveStatus status = LeaveStatus.pending,
  }) => LeaveRules.validate(
    LeaveDraft(
      type: LeaveType.casual,
      start: DateTime(2026, 1, from),
      end: DateTime(2026, 1, to),
      reason: reason,
    ),
    today: today,
    balance: const LeaveBalance(available: {LeaveType.casual: 3}, total: {}),
    existing: [existing(status)],
  );

  test('overlap with pending or approved is refused, rejected is not', () {
    expect(check(12, 13), contains(LeaveField.end));
    expect(check(12, 13, status: LeaveStatus.approved), isNotEmpty);
    expect(check(12, 13, status: LeaveStatus.rejected), isEmpty);
    expect(check(13, 14), isEmpty);
  });

  test('past start, reversed dates and balance', () {
    expect(check(1, 2), contains(LeaveField.start));
    expect(check(2, 2), isEmpty);
    expect(check(6, 5), contains(LeaveField.end));
    expect(check(4, 6), isEmpty);
    expect(check(4, 7), contains(LeaveField.end));
  });

  test('reason counts only non-whitespace characters', () {
    expect(check(4, 4, reason: 'a b c d e f g h i'), isNotEmpty);
    expect(check(4, 4, reason: 'abcde  fghij'), isEmpty);
  });
}
