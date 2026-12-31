import 'package:rebs_hrms/core/config/app_config.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The one source of "now" and "today", in the company's timezone. A phone set
/// to another timezone still gets the right working day.
class CompanyClock {
  CompanyClock({
    DateTime Function()? now,
    String timezone = AppConfig.defaultTimezone,
  }) : _now = now ?? DateTime.now {
    tzdata.initializeTimeZones();
    _location = tz.getLocation(timezone);
  }

  final DateTime Function() _now;
  late tz.Location _location;

  /// An unknown name keeps the current timezone.
  void useTimezone(String name) =>
      _location = tz.timeZoneDatabase.locations[name] ?? _location;

  DateTime now() => at(_now());

  /// [instant] with company wall-clock fields.
  DateTime at(DateTime instant) => tz.TZDateTime.from(instant, _location);

  DateTime today() => dateOnly(now());

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Dates travel and are stored as YYYY-MM-DD, without a time or timezone.
  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String monthKey(DateTime d) => dateKey(d).substring(0, 7);

  static DateTime parseDate(String key) => dateOnly(DateTime.parse(key));
}
