enum ApiErrorKind {
  /// The server could not be reached.
  network,

  /// It was reached but did not answer in time: the request may have worked.
  timeout,

  /// It failed, or sent something unreadable.
  server,

  /// It understood the request and refused it. Sending it again cannot help.
  refused,

  /// Nothing is saved on this phone yet.
  notCached,
}

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.kind = ApiErrorKind.server,
    this.code = '',
    this.fieldErrors = const {},
  });

  static const String attendanceExists = 'ATTENDANCE_EXISTS';

  final String message;
  final ApiErrorKind kind;
  final String code;
  final Map<String, String> fieldErrors;

  bool get isRefusal => kind == ApiErrorKind.refused;

  @override
  String toString() => 'ApiException(${kind.name} $code): $message';
}
