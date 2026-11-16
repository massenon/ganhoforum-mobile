import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/moderation/moderation_state.dart';
import 'models/forum.dart';
import 'network/api_client.dart';
import 'network/api_exception.dart';
import 'network/idempotency.dart';
import 'repository.dart';
import 'storage/app_prefs.dart';
import 'storage/key_value_store.dart';
import 'storage/session_store.dart';

final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => SecureKeyValueStore(),
);

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => SessionStore(ref.watch(keyValueStoreProvider)),
);

/// Surchargé dans `main()` avec les préférences ouvertes.
final prefsProvider = Provider<AppPrefs>((ref) => AppPrefs(null));

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    session: ref.watch(sessionStoreProvider),
    onUnauthorized: () => ref.read(authProvider.notifier).sessionExpired(),
    onDeviceRevoked: () => ref.read(authProvider.notifier).deviceRevoked(),
  );
});

final repositoryProvider = Provider<ForumRepository>(
  (ref) => ForumRepository(ref.watch(apiClientProvider)),
);

final idempotencyKeysProvider = Provider<IdempotencyKeys>(
  (ref) => IdempotencyKeys(),
);

final pendingQueueProvider = Provider<PendingQueue>(
  (ref) => PendingQueue(ref.watch(keyValueStoreProvider)),
);

/// Disponibilité du service au démarrage (maintenance, version minimale).
final serverStatusProvider = FutureProvider<ServerStatus?>((ref) async {
  try {
    return await ref.watch(repositoryProvider).status();
  } on ApiException catch (e) {
    if (e.isMaintenance) return const ServerStatus(maintenance: true);
    return null;
  }
});

/// Choix « continuer sans compte » (mémorisé).
class GuestChoice extends Notifier<bool> {
  @override
  bool build() => ref.read(prefsProvider).guestMode;

  void choose() {
    ref.read(prefsProvider).guestMode = true;
    state = true;
  }

  void reset() {
    ref.read(prefsProvider).guestMode = false;
    state = false;
  }
}

final guestChoiceProvider = NotifierProvider<GuestChoice, bool>(
  GuestChoice.new,
);

enum AuthStatus { loading, guest, authenticated }

class AuthState {
  const AuthState({this.status = AuthStatus.loading, this.user, this.notice});
  final AuthStatus status;
  final ForumUser? user;

  /// Message à montrer sur l'écran de connexion (session expirée...).
  final String? notice;

  bool get isAuthenticated => status == AuthStatus.authenticated;
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  SessionStore get _session => ref.read(sessionStoreProvider);
  ForumRepository get _repo => ref.read(repositoryProvider);

  /// Au démarrage : charge le jeton, vérifie le profil, enregistre l'appareil.
  Future<void> bootstrap() async {
    await _session.load();
    final prefs = ref.read(prefsProvider);
    if (!prefs.deviceRegistered) {
      try {
        await _repo.registerDevice(await _session.deviceId());
        prefs.deviceRegistered = true;
      } catch (_) {
        // Réessayé au prochain démarrage ; le X-Device-Id suffit pour l'attente.
      }
    }
    if (!_session.hasToken) {
      state = const AuthState(status: AuthStatus.guest);
      return;
    }
    try {
      final u = await _repo.me();
      state = AuthState(status: AuthStatus.authenticated, user: u);
    } on ApiException catch (e) {
      if (state.status == AuthStatus.loading) {
        // 401 déjà traité par sessionExpired ; réseau coupé : on garde la session.
        state = e.isNetwork || e.isMaintenance || (e.status ?? 0) >= 500
            ? const AuthState(status: AuthStatus.authenticated)
            : const AuthState(status: AuthStatus.guest);
      }
    }
  }

  /// Connexion. Lève [ApiException] (identifiants, validation, 429...).
  Future<void> login(String identifier, String password) async {
    final device = await _session.deviceId();
    final r = await _repo.login(
      identifier: identifier.trim(),
      password: password,
      deviceId: device,
    );
    await _session.saveToken(r.token, expiresAt: r.expiresAt);
    ref.read(prefsProvider).deviceRegistered = true;
    ref.read(guestChoiceProvider.notifier).reset();
    state = AuthState(status: AuthStatus.authenticated, user: r.user);
  }

  Future<void> refreshProfile() async {
    if (!state.isAuthenticated) return;
    try {
      final u = await _repo.me();
      state = AuthState(status: AuthStatus.authenticated, user: u);
    } on ApiException {
      // Ignoré : le profil affiché reste celui en mémoire.
    }
  }

  /// POST auth/logout puis purge locale (même si le serveur ne répond pas).
  Future<void> logout() async {
    try {
      await _repo.logout();
    } on ApiException {
      // La purge locale a lieu quoi qu'il arrive.
    }
    await _session.clearToken();
    ref.read(guestChoiceProvider.notifier).reset();
    ref.read(moderationProvider.notifier).reset();
    state = const AuthState(status: AuthStatus.guest);
  }

  /// 401 : jeton expiré ou révoqué.
  Future<void> sessionExpired() async {
    await _session.clearToken();
    state = const AuthState(
      status: AuthStatus.guest,
      notice: 'Votre session a expiré. Reconnectez-vous.',
    );
  }

  /// 403 `device_revoked` : effacement local complet.
  Future<void> deviceRevoked() async {
    await _session.wipeAll();
    await ref.read(pendingQueueProvider).all().then((l) async {
      for (final a in l) {
        await ref.read(pendingQueueProvider).remove(a.id);
      }
    });
    await ref.read(prefsProvider).wipe();
    ref.read(guestChoiceProvider.notifier).reset();
    state = const AuthState(
      status: AuthStatus.guest,
      notice: 'Cet appareil a été déconnecté. Les données locales ont été effacées.',
    );
  }

  /// Suppression de compte (`DELETE me`) puis purge locale complète.
  /// Lève [ApiException] (422 mot de passe, 403 administrateur, 429).
  Future<void> deleteAccount(String password) async {
    await _repo.deleteAccount(password);
    await purgeLocal();
  }

  /// Jeton, appareil, file d'attente, préférences, cache d'images : tout est effacé.
  Future<void> purgeLocal() async {
    // L'effacement des préférences vient en dernier : rien ne doit être réécrit après.
    ref.read(guestChoiceProvider.notifier).reset();
    ref.read(moderationProvider.notifier).reset();
    await _session.wipeEverything();
    await ref.read(prefsProvider).wipe();
    try {
      PaintingBinding.instance.imageCache
        ..clear()
        ..clearLiveImages();
    } catch (_) {}
    state = const AuthState(status: AuthStatus.guest);
  }

  void clearNotice() {
    if (state.notice != null) {
      state = AuthState(status: state.status, user: state.user);
    }
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
