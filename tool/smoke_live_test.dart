// Test de bout en bout contre un serveur du forum réellement démarré (local).
// Hors suite `flutter test` (dossier tool/). Lancer :
//   flutter test tool/smoke_live_test.dart --dart-define=API_BASE=http://127.0.0.1:8001/api/mobile/v1 \
//     --dart-define=GN_USER=usertest --dart-define=GN_PASS=...
// Crée une publication et une alerte de TEST : à supprimer ensuite (voir README).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ganho_forum/core/config.dart';
import 'package:ganho_forum/core/network/api_client.dart';
import 'package:ganho_forum/core/network/api_exception.dart';
import 'package:ganho_forum/core/repository.dart';
import 'package:ganho_forum/core/storage/key_value_store.dart';
import 'package:ganho_forum/core/storage/session_store.dart';

const user = String.fromEnvironment('GN_USER');
const pass = String.fromEnvironment('GN_PASS');

Future<ApiException?> fail_(Future<dynamic> f) =>
    f.then<ApiException?>((_) => null, onError: (Object e) => e as ApiException);

void main() {
  setUpAll(() => HttpOverrides.global = null);

  test('parcours complet de l’API v1', () async {
    final session = SessionStore(MemoryKeyValueStore());
    var expired = 0;
    final api = ApiClient(session: session, onUnauthorized: () async => expired++);
    final repo = ForumRepository(api);
    final device = await session.deviceId();
    // ignore: avoid_print
    void log(String s) => print('LIVE> $s');
    log('API ${AppConfig.apiBase}');

    final st = await repo.status();
    expect(st.maintenance, isFalse);
    await repo.registerDevice(device);
    log('status + appareil OK');

    // Public
    final edu = await repo.education();
    expect(edu.items, isNotEmpty);
    final d = await repo.educationDetail(edu.items.first.slug);
    expect(d.bodySource, isNotEmpty);
    log('éducation ${edu.items.length} fiches, détail "${d.title}" (${d.bodySource.length} car.)');
    final comics = await repo.comics();
    final c = await repo.comicDetail(comics.first.slug);
    expect(c.panels, isNotEmpty);
    final nb = c.panels.fold<int>(0, (a, p) => a + p.bubbles.length);
    log('BD ${comics.length}, "${c.title}" ${c.panels.length} cases, $nb bulles, 1re image ${c.panels.first.imageUrl}');
    expect(nb, greaterThan(0));
    final cfg = await repo.alertConfig();
    expect(cfg.categories, isNotEmpty);
    log('alertes : ${cfg.categories.length} catégories, desc ${cfg.descMin}-${cfg.descMax}');

    // 401 sans connexion
    final e401 = await fail_(repo.me());
    expect(e401!.status, 401);
    expect(expired, 0); // aucun jeton envoyé : pas de purge
    // mauvais mot de passe
    final bad = await fail_(repo
        .login(identifier: user, password: 'mauvais-mot-de-passe', deviceId: device)
        );
    expect(bad!.code, 'invalid_credentials');
    log('connexion refusée : "${bad.message}"');

    // Connexion
    final r = await repo.login(identifier: user, password: pass, deviceId: device);
    await session.saveToken(r.token, expiresAt: r.expiresAt);
    expect(r.token.length, 64);
    log('connecté : @${r.user.username} (${r.user.name})');
    final me = await repo.me();
    expect(me.username, r.user.username);

    final feed = await repo.feed(limit: 5);
    log('fil : ${feed.items.length} publications, hasMore=${feed.hasMore}');
    expect(feed.items, isNotEmpty);
    final first = feed.items.first;
    final one = await repo.post(first.id);
    expect(one.id, first.id);
    await repo.replies(first.id);
    final nt = await repo.notifications();
    log('notifications : ${nt.items.length}');

    // J'aime : bascule deux fois (compteur revenu à sa valeur)
    final l1 = await repo.toggleLike(first.id);
    final l2 = await repo.toggleLike(first.id);
    expect(l1.liked, isNot(l2.liked));
    expect(l2.likes, one.likes);
    log('j’aime : ${l1.likes} puis ${l2.likes}');

    // Publication avec clé d'idempotence rejouée
    const key = 'smoke-live-key-0001';
    final p1 = await repo.publish('Test application mobile (à supprimer).', idempotencyKey: key);
    final p2 = await repo.publish('Test application mobile (à supprimer).', idempotencyKey: key);
    expect(p2.id, p1.id);
    log('PUBLICATION_TEST_ID=${p1.id} (rejeu idempotent OK)');

    // Alerte avec compte + réponse
    final ticket = await repo.createAlert(
      {'category': cfg.categories.first.id, 'message': 'Alerte de test de l’application mobile (à supprimer).'},
      idempotencyKey: 'smoke-live-alert-0001',
    );
    expect(ticket, isNotEmpty);
    log('ALERTE_TEST_TICKET=$ticket');
    final list = await repo.alerts();
    expect(list.any((a) => a.ticket == ticket), isTrue);
    final th = await repo.alertThread(ticket);
    expect(th.messages, isNotEmpty);
    await repo.replyAlert(ticket, 'Message de test.', idempotencyKey: 'smoke-live-reply-0001');
    final th2 = await repo.alertThread(ticket);
    expect(th2.messages.length, th.messages.length + 1);
    log('alerte suivie : ${th2.messages.length} messages, statut ${th2.status}');

    // Déconnexion puis 401 avec l'ancien jeton
    final old = session.token!;
    await repo.logout();
    final after = await fail_(repo.me());
    expect(after!.isUnauthenticated, isTrue);
    expect(expired, 1);
    log('déconnexion OK, ancien jeton ${old.substring(0, 6)}… refusé (401)');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
