import 'dart:math' as math;

import 'package:rebs_mock_server/src/api_error.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

typedef Json = Map<String, dynamic>;

class AttendanceEvent {
  const AttendanceEvent({
    required this.eventId,
    required this.type,
    required this.workDate,
    required this.occurredAt,
    required this.latitude,
    required this.longitude,
    required this.receivedAt,
  });

  final String eventId;
  final String type;
  final String workDate;
  final DateTime occurredAt;
  final double latitude;
  final double longitude;
  final DateTime receivedAt;

  Json toJson() => {
    'eventId': eventId,
    'type': type,
    'workDate': workDate,
    'occurredAt': occurredAt.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'receivedAt': receivedAt.toIso8601String(),
  };
}

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.requestId,
    required this.type,
    required this.start,
    required this.end,
    required this.reason,
    required this.status,
    required this.submittedAt,
    this.note = '',
  });

  final String id;
  final String requestId;
  final String type;
  final String start;
  final String end;
  final String reason;
  final String status;
  final DateTime submittedAt;
  final String note;

  int get days =>
      DateTime.parse('${end}T00:00:00Z')
          .difference(DateTime.parse('${start}T00:00:00Z'))
          .inDays +
      1;

  bool get reservesDays => status != 'rejected';

  Json toJson() => {
    'id': id,
    'requestId': requestId,
    'type': type,
    'startDate': start,
    'endDate': end,
    'days': days,
    'reason': reason,
    'status': status,
    'submittedAt': submittedAt.toIso8601String(),
    'note': note,
  };
}

/// The result of a submission. [created] is false when it was a repeat.
typedef Saved = ({Json body, bool created});

/// In-memory data with the rules a production server would have to enforce.
/// Every write is synchronous, so a check and its insert cannot interleave.
class Store {
  Store({DateTime Function()? now}) : _now = now ?? DateTime.now {
    tzdata.initializeTimeZones();
    _location = tz.getLocation(timezone);
    reset();
  }

  static const String timezone = 'Asia/Kolkata';
  static const double officeLatitude = 11.2588;
  static const double officeLongitude = 75.7804;
  static const int radiusMetres = 200;
  static const Map<String, int> yearlyLeave = {'casual': 12, 'sick': 7};
  static const int minReasonLength = 10;

  /// Allows a slightly fast phone clock, and events kept offline for a week.
  static const Duration maxAhead = Duration(minutes: 5);
  static const Duration maxAge = Duration(days: 7);

  final DateTime Function() _now;
  late final tz.Location _location;

  final Map<String, AttendanceEvent> _events = {};
  final List<LeaveRequest> _leave = [];
  int _nextLeave = 0;

  DateTime get _utcNow => _now().toUtc();

  String get today => _dateOf(_utcNow);

  String _dateOf(DateTime instant) {
    final t = tz.TZDateTime.from(instant, _location);
    return _date(t.year, t.month, t.day);
  }

  static String _date(int y, int m, int d) =>
      DateTime.utc(y, m, d).toIso8601String().substring(0, 10);

  Json employee() => {
    'id': 'REBS-1042',
    'name': 'Aisha Rahman',
    'department': 'Product Engineering',
    'office': {
      'name': 'REBS Head Office',
      'latitude': officeLatitude,
      'longitude': officeLongitude,
      'radiusMetres': radiusMetres,
      'timezone': timezone,
      'standardWorkMinutes': 480,
    },
  };

  // Attendance

  Json attendance(String? month) {
    if (month == null || !RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(month)) {
      throw const ApiError(
        400,
        'INVALID_MONTH',
        'Use month=YYYY-MM, for example 2026-01.',
      );
    }
    final days = <String, Json>{};
    for (final e in _events.values) {
      if (!e.workDate.startsWith(month)) continue;
      final day = days.putIfAbsent(
        e.workDate,
        () => {'date': e.workDate, 'checkIn': null, 'checkOut': null},
      );
      day[e.type == 'check_in' ? 'checkIn' : 'checkOut'] = e.toJson();
    }
    final dates = days.keys.toList()..sort((a, b) => b.compareTo(a));
    return {
      'month': month,
      'records': [for (final d in dates) days[d]],
    };
  }

  AttendanceEvent? _find(String date, String type) => _events.values
      .where((e) => e.workDate == date && e.type == type)
      .firstOrNull;

  bool hasEvent(Object? eventId) => _events.containsKey(eventId);

  Saved addEvent(Json body) {
    final id = _text(body, 'eventId');
    final type = _text(body, 'type');
    final at = DateTime.tryParse(_text(body, 'occurredAt'));
    final lat = body['latitude'], lng = body['longitude'];
    if (id.isEmpty ||
        !const {'check_in', 'check_out'}.contains(type) ||
        at == null ||
        !at.isUtc ||
        lat is! num ||
        lng is! num ||
        lat.abs() > 90 ||
        lng.abs() > 180) {
      throw const ApiError(
        400,
        'INVALID_EVENT',
        'eventId, type, a UTC occurredAt, latitude and longitude are required.',
      );
    }

    // Identity first: a repeat gets the original answer, whatever has
    // happened since.
    final known = _events[id];
    if (known != null) {
      if (known.type != type || known.occurredAt != at) {
        throw const ApiError(
          409,
          'EVENT_ID_REUSED',
          'This eventId was already used for a different event.',
        );
      }
      return (body: known.toJson(), created: false);
    }

    final now = _utcNow;
    if (at.isAfter(now.add(maxAhead)) || at.isBefore(now.subtract(maxAge))) {
      throw const ApiError(
        422,
        'INVALID_TIMESTAMP',
        'The attendance time is not acceptable. Check the date and time on your phone.',
      );
    }
    final metres = distanceMetres(
      lat.toDouble(),
      lng.toDouble(),
      officeLatitude,
      officeLongitude,
    );
    if (metres > radiusMetres) {
      throw ApiError(
        422,
        'OUTSIDE_OFFICE_AREA',
        'You are ${metres.round()} m from the office. Attendance works within $radiusMetres m.',
      );
    }

    final date = _dateOf(at);
    final label = type == 'check_in' ? 'Check-in' : 'Check-out';
    if (type == 'check_out') {
      final checkIn = _find(date, 'check_in');
      if (checkIn == null) {
        throw const ApiError(
          422,
          'CHECK_IN_REQUIRED',
          'Check in before you check out.',
        );
      }
      if (at.isBefore(checkIn.occurredAt)) {
        throw const ApiError(
          422,
          'CHECK_OUT_BEFORE_CHECK_IN',
          'Check-out cannot be earlier than check-in.',
        );
      }
    }
    if (_find(date, type) != null) {
      throw ApiError(
        409,
        'ATTENDANCE_EXISTS',
        '$label already exists for this date.',
      );
    }

    final event = AttendanceEvent(
      eventId: id,
      type: type,
      workDate: date,
      occurredAt: at,
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      receivedAt: now,
    );
    _events[id] = event;
    return (body: event.toJson(), created: true);
  }

  /// Records the same attendance as if another device had sent it first.
  void addCompetingEvent(Json body) {
    final id = _text(body, 'eventId');
    if (hasEvent(id)) return;
    try {
      addEvent({...body, 'eventId': 'other-device-$id'});
    } on ApiError {
      // Not a valid event: the caller's own submission reports why.
    }
  }

  // Leave

  Json balance() => {
    'balances': [
      for (final MapEntry(key: type, value: total) in yearlyLeave.entries)
        {'type': type, 'available': _available(type), 'total': total},
    ],
  };

  int _available(String type) =>
      yearlyLeave[type]! -
      _leave
          .where((r) => r.type == type && r.reservesDays)
          .fold(0, (sum, r) => sum + r.days);

  Json leaveRequests() {
    final sorted = [..._leave]
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return {
      'requests': [for (final r in sorted) r.toJson()],
    };
  }

  bool hasLeaveRequest(Object? requestId) =>
      _leave.any((r) => r.requestId == requestId);

  Saved addLeave(Json body) {
    final requestId = _text(body, 'requestId');
    if (requestId.isEmpty) {
      throw const ApiError(400, 'INVALID_REQUEST', 'requestId is required.');
    }
    final type = _text(body, 'type');
    final start = _text(body, 'startDate');
    final end = _text(body, 'endDate');
    final reason = _text(body, 'reason').trim();

    final known = _leave.where((r) => r.requestId == requestId).firstOrNull;
    if (known != null) {
      if (known.type != type ||
          known.start != start ||
          known.end != end ||
          known.reason != reason) {
        throw const ApiError(
          409,
          'REQUEST_ID_REUSED',
          'This requestId was already used for a different request.',
        );
      }
      return (body: known.toJson(), created: false);
    }

    final request = LeaveRequest(
      id: 'LV-${++_nextLeave}',
      requestId: requestId,
      type: type,
      start: start,
      end: end,
      reason: reason,
      status: 'pending',
      submittedAt: _utcNow,
    );
    final errors = _leaveErrors(request);
    if (errors.isNotEmpty) {
      throw ApiError(
        422,
        'VALIDATION_FAILED',
        'Please correct the highlighted fields.',
        fieldErrors: errors,
      );
    }
    _leave.add(request);
    return (body: request.toJson(), created: true);
  }

  Map<String, String> _leaveErrors(LeaveRequest r) {
    final errors = <String, String>{};
    final knownType = yearlyLeave.containsKey(r.type);
    if (!knownType) errors['type'] = 'Choose Casual or Sick leave';
    final startOk = _isDate(r.start), endOk = _isDate(r.end);
    if (!startOk) {
      errors['startDate'] = 'Choose a start date';
    } else if (r.start.compareTo(today) < 0) {
      errors['startDate'] = 'Start date cannot be in the past';
    }
    if (!endOk) {
      errors['endDate'] = 'Choose an end date';
    } else if (startOk && r.end.compareTo(r.start) < 0) {
      errors['endDate'] = 'End date cannot be before the start date';
    } else if (startOk) {
      final overlap = _leave.any(
        (o) =>
            o.reservesDays &&
            r.start.compareTo(o.end) <= 0 &&
            r.end.compareTo(o.start) >= 0,
      );
      if (overlap) {
        errors['endDate'] = 'These dates overlap an existing request';
      } else if (knownType && r.days > _available(r.type)) {
        errors['endDate'] =
            'You asked for ${r.days} days but have ${_available(r.type)} left';
      }
    }
    if (r.reason.replaceAll(RegExp(r'\s'), '').length < minReasonLength) {
      errors['reason'] =
          'Give a reason of at least $minReasonLength characters, not counting spaces';
    }
    return errors;
  }

  static bool _isDate(String s) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return false;
    // Rejects dates that roll over, such as 2026-02-30.
    return DateTime.tryParse('${s}T00:00:00Z')
            ?.toIso8601String()
            .startsWith(s) ??
        false;
  }

  static String _text(Json body, String key) {
    final v = body[key];
    return v is String ? v : '';
  }

  static double distanceMetres(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    double rad(double d) => d * math.pi / 180;
    final a =
        math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(rad(lng2 - lng1) / 2), 2);
    return 2 * 6371000 * math.asin(math.min(1, math.sqrt(a)));
  }

  // Seed

  /// Back to the starting data: past attendance, nothing for today.
  void reset() {
    _events.clear();
    _leave.clear();
    _nextLeave = 208;
    final now = tz.TZDateTime.from(_utcNow, _location);
    DateTime at(int offset, int minutes) => tz.TZDateTime(
      _location,
      now.year,
      now.month,
      now.day + offset,
      0,
      minutes,
    ).toUtc();
    String day(int offset) => _date(now.year, now.month, now.day + offset);

    void event(int offset, String type, int minutes) {
      final id = 'seed-${day(offset)}-$type';
      final t = at(offset, minutes);
      _events[id] = AttendanceEvent(
        eventId: id,
        type: type,
        workDate: day(offset),
        occurredAt: t,
        latitude: officeLatitude,
        longitude: officeLongitude,
        receivedAt: t,
      );
    }

    for (var i = 1; i <= 75; i++) {
      final weekday = DateTime.utc(now.year, now.month, now.day - i).weekday;
      if (weekday == DateTime.sunday) continue;
      event(-i, 'check_in', 540 + (i * 7) % 23);
      event(-i, 'check_out', 1065 + (i * 11) % 38);
    }

    void leave(
      String id,
      String type,
      int start,
      int end,
      String reason,
      String status,
      DateTime submitted, [
      String note = '',
    ]) => _leave.add(
      LeaveRequest(
        id: id,
        requestId: 'seed-$id',
        type: type,
        start: day(start),
        end: day(end),
        reason: reason,
        status: status,
        submittedAt: submitted,
        note: note,
      ),
    );

    leave(
      'LV-208',
      'casual',
      12,
      14,
      'Family wedding out of town',
      'pending',
      at(-1, 690),
    );
    leave(
      'LV-197',
      'sick',
      -18,
      -17,
      'Fever, advised to rest by the doctor',
      'approved',
      at(-18, 480),
    );
    leave(
      'LV-183',
      'casual',
      -40,
      -36,
      'Personal travel with friends',
      'rejected',
      at(-52, 900),
      'Overlaps the release week. Please choose other dates.',
    );
  }
}
