import 'package:dio/dio.dart';

import '../storage/session_store.dart';
import 'api_exception.dart';

/// Clés utilisées dans `Options.extra`.
const kExtraAuth = 'gn_auth';
const kExtraIdempotency = 'gn_idem';
const kExtraSentToken = 'gn_sent_token';

typedef AsyncCallback0 = Future<void> Function();

/// Ajoute les en-têtes de l'API et normalise les erreurs en [ApiException].
class GanhoInterceptor extends Interceptor {
  GanhoInterceptor({
    required this.session,
    this.onUnauthorized,
    this.onDeviceRevoked,
  });

  final SessionStore session;

  /// Appelé sur un 401 `unauthenticated` alors qu'un jeton avait été envoyé.
  final AsyncCallback0? onUnauthorized;

  /// Appelé sur un 403 `device_revoked` (effacement local complet).
  final AsyncCallback0? onDeviceRevoked;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final device = await session.deviceId();
    options.headers['X-Device-Id'] = device;
    options.headers['Accept'] = 'application/json';
    options.headers['Accept-Language'] = 'fr';
    final wantsAuth = options.extra[kExtraAuth] != false;
    final token = session.token;
    if (wantsAuth && token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
      options.extra[kExtraSentToken] = true;
    }
    final idem = options.extra[kExtraIdempotency];
    if (idem is String && idem.isNotEmpty) {
      options.headers['Idempotency-Key'] = idem;
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final ex = toApiException(err);
    if (ex.isUnauthenticated &&
        err.requestOptions.extra[kExtraSentToken] == true) {
      await onUnauthorized?.call();
    } else if (ex.isDeviceRevoked) {
      await onDeviceRevoked?.call();
    }
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: ex,
      ),
    );
  }
}

/// Convertit une erreur Dio en [ApiException] (texte français).
ApiException toApiException(DioException err) {
  if (err.error is ApiException) return err.error as ApiException;
  final res = err.response;
  if (res == null) {
    final timeout =
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout;
    return ApiException(
      code: timeout ? 'timeout' : 'network',
      message: timeout
          ? 'Le serveur met trop de temps à répondre. Réessayez dans un instant.'
          : 'Pas de connexion. Vérifiez votre réseau puis réessayez.',
    );
  }
  final status = res.statusCode ?? 0;
  final data = res.data;
  var code = 'http_$status';
  String? message;
  final fields = <String, List<String>>{};
  if (data is Map) {
    if (data['error'] is String) code = data['error'] as String;
    if (data['message'] is String) message = data['message'] as String;
    final errs = data['errors'];
    if (errs is Map) {
      errs.forEach((k, v) {
        if (v is List) {
          fields['$k'] = v.map((e) => '$e').toList();
        } else if (v != null) {
          fields['$k'] = ['$v'];
        }
      });
    }
  }
  message ??= _defaultMessage(status);
  return ApiException(
    status: status,
    code: code,
    message: message,
    fieldErrors: fields,
    retryAfter: (status == 429 || status == 503)
        ? (parseRetryAfter(res.headers.value('retry-after')) ??
              (status == 429 ? const Duration(seconds: 60) : null))
        : null,
  );
}

String _defaultMessage(int status) {
  switch (status) {
    case 401:
      return 'Votre session a expiré. Reconnectez-vous.';
    case 403:
      return 'Accès refusé.';
    case 404:
      return 'Contenu introuvable.';
    case 429:
      return 'Trop de demandes. Patientez un instant.';
    case 503:
      return 'Le service est en maintenance. Réessayez dans un instant.';
  }
  if (status >= 500) {
    return 'Le serveur rencontre un problème. Réessayez plus tard.';
  }
  return 'La requête a échoué.';
}

/// `Retry-After` : nombre de secondes ou date HTTP.
Duration? parseRetryAfter(String? raw, {DateTime? now}) {
  if (raw == null) return null;
  final v = raw.trim();
  if (v.isEmpty) return null;
  final secs = int.tryParse(v);
  if (secs != null) return Duration(seconds: secs < 0 ? 0 : secs);
  final date = _parseHttpDate(v);
  if (date == null) return null;
  final diff = date.difference((now ?? DateTime.now()).toUtc());
  return diff.isNegative ? Duration.zero : diff;
}

const _months = {
  'Jan': 1,
  'Feb': 2,
  'Mar': 3,
  'Apr': 4,
  'May': 5,
  'Jun': 6,
  'Jul': 7,
  'Aug': 8,
  'Sep': 9,
  'Oct': 10,
  'Nov': 11,
  'Dec': 12,
};

/// Format IMF-fixdate : `Wed, 21 Oct 2026 07:28:00 GMT`.
DateTime? _parseHttpDate(String v) {
  final m = RegExp(
    r'^\w{3}, (\d{1,2}) (\w{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$',
  ).firstMatch(v);
  if (m == null) return null;
  final mon = _months[m.group(2)];
  if (mon == null) return null;
  return DateTime.utc(
    int.parse(m.group(3)!),
    mon,
    int.parse(m.group(1)!),
    int.parse(m.group(4)!),
    int.parse(m.group(5)!),
    int.parse(m.group(6)!),
  );
}
