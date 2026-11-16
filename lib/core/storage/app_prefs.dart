import 'package:shared_preferences/shared_preferences.dart';

/// Préférences non sensibles (jamais de texte d'alerte ni de jeton ici).
/// Si le stockage est indisponible, les valeurs restent en mémoire pour la session.
class AppPrefs {
  AppPrefs(this._p);
  final SharedPreferences? _p;
  final Map<String, Object> _mem = {};

  static const _kOnboarding = 'onboarding_done';
  static const _kGuest = 'guest_mode';
  static const _kTheme = 'theme_mode';
  static const _kDeviceReg = 'device_registered';

  static Future<AppPrefs> open() async {
    try {
      return AppPrefs(await SharedPreferences.getInstance());
    } catch (_) {
      return AppPrefs(null);
    }
  }

  bool _getBool(String k) => _mem[k] as bool? ?? _p?.getBool(k) ?? false;
  void _setBool(String k, bool v) {
    _mem[k] = v;
    _p?.setBool(k, v);
  }

  bool get onboardingDone => _getBool(_kOnboarding);
  set onboardingDone(bool v) => _setBool(_kOnboarding, v);

  bool get guestMode => _getBool(_kGuest);
  set guestMode(bool v) => _setBool(_kGuest, v);

  /// `system`, `light` ou `dark`.
  String get themeMode =>
      _mem[_kTheme] as String? ?? _p?.getString(_kTheme) ?? 'system';
  set themeMode(String v) {
    _mem[_kTheme] = v;
    _p?.setString(_kTheme, v);
  }

  bool get deviceRegistered => _getBool(_kDeviceReg);
  set deviceRegistered(bool v) => _setBool(_kDeviceReg, v);

  /// Effacement local complet (appareil révoqué).
  Future<void> wipe() async {
    _mem.clear();
    await _p?.clear();
  }
}
