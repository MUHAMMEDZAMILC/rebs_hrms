import 'package:dio/dio.dart';
import 'package:rebs_hrms/core/config/app_config.dart';
import 'package:rebs_hrms/core/error/api_exception.dart';

typedef Json = Map<String, dynamic>;

/// The only class that talks HTTP. Every failure leaves as an [ApiException].
/// It never retries: callers decide, because only they know what is safe.
class ApiService {
  ApiService({
    required String baseUrl,
    Duration connectTimeout = AppConfig.connectTimeout,
    Duration responseTimeout = AppConfig.responseTimeout,
    HttpClientAdapter? adapter,
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: connectTimeout,
           sendTimeout: responseTimeout,
           receiveTimeout: responseTimeout,
           contentType: Headers.jsonContentType,
         ),
       ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final Dio _dio;

  String get baseUrl => _dio.options.baseUrl;
  set baseUrl(String value) => _dio.options.baseUrl = value;

  Future<Json> get(String path, {Map<String, String>? query}) =>
      _send(() => _dio.get<dynamic>(path, queryParameters: query));

  Future<Json> post(String path, [Json body = const {}]) =>
      _send(() => _dio.post<dynamic>(path, data: body));

  Future<Json> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final data = (await call()).data;
      if (data is Json) return data;
      throw const ApiException(
        'The server sent an answer the app cannot read.',
      );
    } on DioException catch (e) {
      throw _translate(e);
    }
  }

  static ApiException _translate(DioException e) {
    switch (e.type) {
      case DioExceptionType.sendTimeout || DioExceptionType.receiveTimeout:
        return const ApiException(
          'The server took too long to answer.',
          kind: ApiErrorKind.timeout,
        );
      case DioExceptionType.badResponse:
        return _fromResponse(e.response!);
      default:
        return const ApiException(
          'Could not reach the server. Check your connection and try again.',
          kind: ApiErrorKind.network,
        );
    }
  }

  static ApiException _fromResponse(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    final body = response.data;
    // Only our API's own error body counts as a refusal. A bare 404 from a
    // proxy or a stopped tunnel must not discard saved attendance.
    if (body is Json && body['code'] is String && _refusals.contains(status)) {
      final fields = body['fieldErrors'];
      return ApiException(
        '${body['message'] ?? 'The server refused this request.'}',
        kind: ApiErrorKind.refused,
        code: body['code'] as String,
        fieldErrors: {
          if (fields is Map)
            for (final e in fields.entries) '${e.key}': '${e.value}',
        },
      );
    }
    return const ApiException('The server had a problem. Please try again.');
  }

  static const Set<int> _refusals = {400, 409, 422};
}
