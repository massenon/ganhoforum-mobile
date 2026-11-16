import 'package:dio/dio.dart';

import '../config.dart';
import '../storage/session_store.dart';
import 'interceptors.dart';

typedef Json = Map<String, dynamic>;

/// Réponse de l'API : `{ data, meta }`.
class ApiResponse {
  const ApiResponse(this.data, [this.meta = const {}]);
  final dynamic data;
  final Json meta;

  Json get map => data is Map
      ? Map<String, dynamic>.from(data as Map)
      : <String, dynamic>{};
  List<dynamic> get list => data is List ? data as List : const [];
}

/// Client HTTP de l'API mobile v1 du forum.
class ApiClient {
  ApiClient({
    required this.session,
    Dio? dio,
    String? baseUrl,
    AsyncCallback0? onUnauthorized,
    AsyncCallback0? onDeviceRevoked,
  }) : dio = dio ?? Dio() {
    this.dio.options
      ..baseUrl = _slash(baseUrl ?? AppConfig.apiBase)
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(seconds: 25)
      ..sendTimeout = const Duration(seconds: 25)
      ..responseType = ResponseType.json
      ..contentType = Headers.jsonContentType;
    this.dio.interceptors.add(
      GanhoInterceptor(
        session: session,
        onUnauthorized: onUnauthorized,
        onDeviceRevoked: onDeviceRevoked,
      ),
    );
  }

  final Dio dio;
  final SessionStore session;

  static String _slash(String s) => s.endsWith('/') ? s : '$s/';

  Future<ApiResponse> get(
    String path, {
    Map<String, dynamic>? query,
    bool auth = true,
  }) => _send('GET', path, query: query, auth: auth);

  Future<ApiResponse> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool auth = true,
  }) => _send(
    'POST',
    path,
    body: body ?? <String, dynamic>{},
    idem: idempotencyKey,
    auth: auth,
  );

  Future<ApiResponse> delete(String path, {Object? body, bool auth = true}) =>
      _send('DELETE', path, body: body, auth: auth);

  Future<ApiResponse> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    String? idem,
    bool auth = true,
  }) async {
    try {
      final res = await dio.request<dynamic>(
        path.startsWith('/') ? path.substring(1) : path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          extra: {kExtraAuth: auth, kExtraIdempotency: idem},
        ),
      );
      final d = res.data;
      if (d is Map) {
        return ApiResponse(
          d['data'],
          d['meta'] is Map
              ? Map<String, dynamic>.from(d['meta'] as Map)
              : const {},
        );
      }
      return const ApiResponse(null);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
