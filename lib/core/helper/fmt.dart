import 'package:intl/intl.dart';

class Fmt {
  Fmt._();

  static String time(DateTime? d) =>
      d == null ? '--:--' : DateFormat('h:mm a').format(d);
  static String day(DateTime d) => DateFormat('EEE, d MMM').format(d);
  static String fullDay(DateTime d) => DateFormat('d MMM yyyy').format(d);
  static String month(DateTime d) => DateFormat('MMMM yyyy').format(d);
  static String stamp(DateTime d) => DateFormat('d MMM, h:mm a').format(d);

  static String duration(Duration d) =>
      '${d.inHours}h ${d.inMinutes.remainder(60).toString().padLeft(2, '0')}m';

  static String days(int n) => n == 1 ? '1 day' : '$n days';

  static String range(DateTime start, DateTime end) => start == end
      ? fullDay(start)
      : '${DateFormat('d MMM').format(start)} - ${fullDay(end)}';
}
