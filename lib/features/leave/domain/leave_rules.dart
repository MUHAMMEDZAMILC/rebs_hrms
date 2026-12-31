import 'package:rebs_hrms/features/leave/model/leave_models.dart';

/// Field names shared with the server's error body.
class LeaveField {
  LeaveField._();

  static const String type = 'type';
  static const String start = 'startDate';
  static const String end = 'endDate';
  static const String reason = 'reason';
}

class LeaveRules {
  LeaveRules._();

  static const int minReasonLength = 10;

  static int reasonLength(String reason) =>
      reason.replaceAll(RegExp(r'\s'), '').length;

  /// Errors by field. Empty when the draft may be submitted.
  static Map<String, String> validate(
    LeaveDraft draft, {
    required DateTime today,
    required LeaveBalance? balance,
    required List<LeaveRequest> existing,
  }) {
    final errors = <String, String>{};
    final start = draft.start, end = draft.end;

    if (start == null) {
      errors[LeaveField.start] = 'Choose a start date';
    } else if (start.isBefore(today)) {
      errors[LeaveField.start] = 'Start date cannot be in the past';
    }

    if (end == null) {
      errors[LeaveField.end] = 'Choose an end date';
    } else if (start != null && end.isBefore(start)) {
      errors[LeaveField.end] = 'End date cannot be before the start date';
    } else if (start != null) {
      final clash = existing.where((r) => overlaps(start, end, r)).firstOrNull;
      final available = balance?.availableFor(draft.type);
      if (clash != null) {
        errors[LeaveField.end] =
            'These dates overlap a ${clash.status.label.toLowerCase()} request';
      } else if (available != null && draft.days > available) {
        errors[LeaveField.end] =
            'You asked for ${draft.days} days but have $available left';
      }
    }

    if (reasonLength(draft.reason) < minReasonLength) {
      errors[LeaveField.reason] =
          'Give a reason of at least $minReasonLength characters, not counting spaces';
    }
    return errors;
  }

  static bool overlaps(DateTime start, DateTime end, LeaveRequest r) =>
      r.status != LeaveStatus.rejected &&
      !start.isAfter(r.end) &&
      !end.isBefore(r.start);
}
