import 'package:uuid/uuid.dart';

import 'key_value_store.dart';

/// Jeton Bearer + identifiant d'appareil.
///
/// Le jeton et l'identifiant sont conservés dans le stockage chiffré
/// (flutter_secure_storage). Une copie mémoire évite les lectures asynchrones
/// à chaque requête.
class SessionStore {
  SessionStore(this._kv);
  final KeyValueStore _kv;

  static const _kToken = 'gn_token';
  static const _kExpires = 'gn_token_exp';
  static const _kDevice = 'gn_device_id';

  String? _token;
  String? _device;
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _token = await _kv.read(_kToken);
    _device = await _kv.read(_kDevice);
    _loaded = true;
  }

  /// Jeton courant (après [load]).
  String? get token => _token;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  Future<void> saveToken(String token, {int? expiresAt}) async {
    _token = token;
    await _kv.write(_kToken, token);
    if (expiresAt != null) await _kv.write(_kExpires, '$expiresAt');
  }

  Future<void> clearToken() async {
    _token = null;
    await _kv.delete(_kToken);
    await _kv.delete(_kExpires);
  }

  /// Identifiant d'appareil : UUID généré une seule fois.
  Future<String> deviceId() async {
    await load();
    var d = _device;
    if (d == null || d.isEmpty) {
      d = const Uuid().v4();
      _device = d;
      await _kv.write(_kDevice, d);
    }
    return d;
  }

  /// Effacement complet (appareil révoqué) : un nouvel UUID sera créé.
  Future<void> wipeAll() async {
    await clearToken();
    _device = null;
    await _kv.delete(_kDevice);
  }

  /// Suppression de compte : plus rien ne reste dans le stockage chiffré
  /// (jeton, appareil, file d'attente, brouillons).
  Future<void> wipeEverything() async {
    _token = null;
    _device = null;
    await _kv.clear();
  }
}
