/// Erreur normalisée renvoyée par [ApiClient] pour toute réponse non 2xx
/// ou tout échec réseau.
class ApiException implements Exception {
  ApiException({
    this.status,
    required this.code,
    required this.message,
    this.fieldErrors = const {},
    this.retryAfter,
  });

  /// Statut HTTP, `null` si la requête n'a pas atteint le serveur.
  final int? status;

  /// Code machine de l'API (`unauthenticated`, `device_revoked`, `network`...).
  final String code;

  /// Texte français destiné à la personne.
  final String message;
  final Map<String, List<String>> fieldErrors;

  /// Délai à respecter avant de réessayer (429 / 503).
  final Duration? retryAfter;

  bool get isNetwork => code == 'network' || code == 'timeout';
  bool get isUnauthenticated => status == 401 && code == 'unauthenticated';
  bool get isDeviceRevoked => status == 403 && code == 'device_revoked';
  bool get isRateLimited => status == 429;
  bool get isMaintenance => status == 503;

  /// Erreur que l'on peut retenter plus tard sans risque (file d'attente).
  bool get isRetryable =>
      isNetwork ||
      isRateLimited ||
      (status != null && status! >= 500) ||
      isUnauthenticated;

  /// Message prêt à afficher, avec le délai d'attente pour un 429.
  String get displayMessage {
    if (isRateLimited) {
      final s = retryAfter?.inSeconds;
      if (s != null && s > 0) {
        return 'Trop de demandes. Réessayez dans ${_waitText(s)}.';
      }
      return 'Trop de demandes. Patientez un instant avant de réessayer.';
    }
    return message;
  }

  /// Premier message d'erreur d'un champ, s'il existe.
  String? fieldError(String field) {
    final l = fieldErrors[field];
    return (l == null || l.isEmpty) ? null : l.first;
  }

  static String _waitText(int s) {
    if (s < 90) return '$s s';
    final m = (s / 60).ceil();
    return '$m min';
  }

  @override
  String toString() => 'ApiException($status, $code, $message)';
}
