enum ApiErrorKind { network, timeout, server, refused, notCached }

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
