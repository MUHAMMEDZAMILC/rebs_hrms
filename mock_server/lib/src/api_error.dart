/// A refusal the client can act on. [code] is stable; [message] is for people.
class ApiError implements Exception {
  const ApiError(
    this.status,
    this.code,
    this.message, {
    this.fieldErrors = const {},
  });

  final int status;
  final String code;
  final String message;
  final Map<String, String> fieldErrors;

  Map<String, Object> toJson() => {
    'code': code,
    'message': message,
    'fieldErrors': fieldErrors,
  };
}
