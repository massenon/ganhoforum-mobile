/// Configuration de l'application (valeurs de compilation).
///
/// Surcharger l'adresse de l'API :
/// `flutter run --dart-define=API_BASE=http://10.0.2.2:8001/api/mobile/v1`
class AppConfig {
  const AppConfig._();

  static const String apiBase = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'https://forum.ganho.app/api/mobile/v1',
  );

  /// Version affichée et envoyée à l'API (doit rester alignée sur pubspec.yaml).
  static const String appVersion = '1.1.0';

  static const String siteBase = 'https://forum.ganho.app';
  static const String signUpUrl = '$siteBase/guest';
  static const String forgotPasswordUrl = '$siteBase/guest';

  /// À confirmer avec le client : page où le compte peut être supprimé.
  static const String deleteAccountUrl = '$siteBase/supprimer-mon-compte';

  /// Origine du serveur (schéma + hôte + port), pour résoudre les URL relatives de l'API.
  static String get origin {
    final u = Uri.parse(apiBase);
    return '${u.scheme}://${u.host}${u.hasPort ? ':${u.port}' : ''}';
  }

  /// Transforme une URL éventuellement relative en URL absolue.
  static String resolveUrl(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('//')) return '${Uri.parse(apiBase).scheme}:$raw';
    return raw.startsWith('/') ? '$origin$raw' : '$origin/$raw';
  }
}
