import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ganho_forum/core/models/content.dart';
import 'package:ganho_forum/core/models/forum.dart';
import 'package:ganho_forum/core/network/api_exception.dart';
import 'package:ganho_forum/core/providers.dart';
import 'package:ganho_forum/core/repository.dart';
import 'package:ganho_forum/core/storage/app_prefs.dart';
import 'package:ganho_forum/core/storage/key_value_store.dart';
import 'package:ganho_forum/features/feed/feed_controller.dart';
import 'package:ganho_forum/features/moderation/moderation_state.dart';

import 'support/fake_forum.dart';
import 'support/fakes.dart';

Future<ApiException?> failure(Future<dynamic> f) =>
    f.then((_) => null, onError: (Object e) => e as ApiException);

void main() {
  group('API v1.1 : signalement', () {
    test('POST posts/{id}/report : corps, jeton, appareil, 201 puis 200 déjà signalé',
        () async {
      var n = 0;
      final h = Harness((o) async {
        n++;
        return n == 1
            ? jsonBody(201, {'data': {'reported': true, 'already_reported': false}})
            : jsonBody(200, {'data': {'reported': true, 'already_reported': true}});
      }, token: 'tok');
      final repo = ForumRepository(h.client);

      final first = await repo.reportPost(42, 'harassment', details: ' Messages insistants ');
      final r = h.adapter.requests.last;
      expect(first, isFalse);
      expect(r.method, 'POST');
      expect(r.uri.path, endsWith('/posts/42/report'));
      expect(r.data, {'reason': 'harassment', 'details': 'Messages insistants'});
      expect(r.headers['Authorization'], 'Bearer tok');
      expect(r.headers['X-Device-Id'], matches(RegExp(r'^[0-9a-f-]{36}$')));

      expect(await repo.reportPost(42, 'harassment'), isTrue,
          reason: 'already_reported = true');
      expect(h.adapter.requests.last.data, {'reason': 'harassment'},
          reason: 'details vide : champ omis');
    });

    test('POST users/{id}/report', () async {
      final h = Harness(
        (o) async => jsonBody(201, {'data': {'reported': true, 'already_reported': false}}),
        token: 'tok',
      );
      await ForumRepository(h.client).reportUser(7, 'spam');
      expect(h.adapter.requests.last.uri.path, endsWith('/users/7/report'));
    });

    test('422 motif : message par champ ; 403 cannot_target_self ; 429 Retry-After',
        () async {
      var step = 0;
      final h = Harness((o) async {
        step++;
        if (step == 1) {
          return jsonBody(422, {
            'error': 'validation_failed',
            'message': 'Vérifiez les champs signalés.',
            'errors': {'reason': ['Choisissez un motif : harassment, hate.']},
          });
        }
        if (step == 2) {
          return jsonBody(403, {
            'error': 'cannot_target_self',
            'message': 'Vous ne pouvez pas signaler votre propre publication.',
          });
        }
        return jsonBody(429, {'error': 'too_many_requests', 'message': 'x'},
            headers: {'Retry-After': '3600'});
      }, token: 'tok');
      final repo = ForumRepository(h.client);
      final e1 = await failure(repo.reportPost(1, 'zzz'));
      expect(e1!.status, 422);
      expect(e1.fieldError('reason'), contains('Choisissez un motif'));
      final e2 = await failure(repo.reportPost(1, 'spam'));
      expect(e2!.code, 'cannot_target_self');
      final e3 = await failure(repo.reportPost(1, 'spam'));
      expect(e3!.isRateLimited, isTrue);
      expect(e3.retryAfter, const Duration(hours: 1));
    });
  });

  group('API v1.1 : blocage', () {
    test('POST/DELETE users/{id}/block sans Idempotency-Key (idempotent côté serveur)',
        () async {
      final h = Harness(
        (o) async => jsonBody(200, {'data': {'blocked': o.method == 'POST'}}),
        token: 'tok',
      );
      final repo = ForumRepository(h.client);
      await repo.blockUser(5);
      await repo.blockUser(5); // bloquer deux fois : même réponse, pas d'erreur
      expect(h.adapter.requests.last.method, 'POST');
      expect(h.adapter.requests.last.uri.path, endsWith('/users/5/block'));
      await repo.unblockUser(5);
      expect(h.adapter.requests.last.method, 'DELETE');
      expect(h.adapter.requests.last.uri.path, endsWith('/users/5/block'));
      expect(h.adapter.requests.last.headers.containsKey('Idempotency-Key'), isFalse);
    });

    test('GET me/blocks : liste et curseur before', () async {
      final h = Harness((o) async => jsonBody(200, {
            'data': [
              {'id': 234, 'username': 'mvtestb', 'name': 'Jetable B', 'avatar': '', 'verified': false, 'blocked_at': 1794827068},
            ],
            'meta': {'limit': 30, 'has_more': true, 'next_before': 234},
          }), token: 'tok');
      final repo = ForumRepository(h.client);
      final p = await repo.blocks();
      expect(p.items.single.displayName, 'Jetable B');
      expect(p.items.single.blockedAt, isNotNull);
      expect(p.nextBefore, 234);
      expect(h.adapter.requests.last.uri.queryParameters.containsKey('before'), isFalse);
      await repo.blocks(before: p.nextBefore);
      expect(h.adapter.requests.last.uri.queryParameters['before'], '234');
    });

    test('403 cannot_target_self et 404 not_found', () async {
      var n = 0;
      final h = Harness((o) async {
        n++;
        return n == 1
            ? jsonBody(403, {'error': 'cannot_target_self', 'message': 'Vous ne pouvez pas vous bloquer vous-même.'})
            : jsonBody(404, {'error': 'not_found', 'message': 'Compte introuvable.'});
      }, token: 'tok');
      final repo = ForumRepository(h.client);
      expect((await failure(repo.blockUser(1)))!.code, 'cannot_target_self');
      expect((await failure(repo.blockUser(999)))!.status, 404);
    });
  });

  group('API v1.1 : suppression de compte', () {
    test('DELETE me avec le mot de passe en JSON', () async {
      final h = Harness((o) async => jsonBody(200, {'data': {'deleted': true}}),
          token: 'tok');
      await ForumRepository(h.client).deleteAccount('mdp-jetable');
      final r = h.adapter.requests.last;
      expect(r.method, 'DELETE');
      expect(r.uri.path, endsWith('/me'));
      expect(r.data, {'password': 'mdp-jetable'});
      expect(r.headers['Authorization'], 'Bearer tok');
    });

    test('422 mot de passe incorrect, 403 admin_account, 429', () async {
      var n = 0;
      final h = Harness((o) async {
        n++;
        if (n == 1) {
          return jsonBody(422, {
            'error': 'validation_failed',
            'message': 'Mot de passe incorrect.',
            'errors': {'password': ['Mot de passe incorrect.']},
          });
        }
        if (n == 2) {
          return jsonBody(403, {'error': 'admin_account', 'message': 'Compte administrateur.'});
        }
        return jsonBody(429, {'error': 'too_many_requests', 'message': 'x'},
            headers: {'Retry-After': '3600'});
      }, token: 'tok');
      final repo = ForumRepository(h.client);
      final e1 = await failure(repo.deleteAccount('x'));
      expect(e1!.fieldError('password'), 'Mot de passe incorrect.');
      expect((await failure(repo.deleteAccount('x')))!.code, 'admin_account');
      final e3 = await failure(repo.deleteAccount('x'));
      expect(e3!.displayMessage, contains('Réessayez dans'));
    });

    test('purge locale complète après suppression ; rien n’est purgé si le serveur refuse',
        () async {
      final kv = MemoryKeyValueStore();
      final repo = FakeForumRepo();
      final prefs = AppPrefs(null)
        ..onboardingDone = true
        ..guestMode = true
        ..deviceRegistered = true
        ..themeMode = 'dark';
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          keyValueStoreProvider.overrideWithValue(kv),
          repositoryProvider.overrideWithValue(repo),
          prefsProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(c.dispose);
      final session = c.read(sessionStoreProvider);
      await session.saveToken('a' * 64);
      final device = await session.deviceId();
      await kv.write('gn_pending_actions', '[{"x":1}]');
      await kv.write('gn_brouillon_alerte', 'texte');
      c.read(moderationProvider.notifier).blockUser(3);

      repo.deleteError = ApiException(
        status: 422,
        code: 'validation_failed',
        message: 'Mot de passe incorrect.',
      );
      expect(await failure(c.read(authProvider.notifier).deleteAccount('faux')), isNotNull);
      expect(session.hasToken, isTrue, reason: 'pas de purge si la suppression échoue');
      expect(kv.data, isNotEmpty);

      repo.deleteError = null;
      await c.read(authProvider.notifier).deleteAccount('bon');
      expect(repo.calls.last, startsWith('delete:'));
      expect(session.hasToken, isFalse);
      expect(kv.data, isEmpty, reason: 'jeton, appareil, file d’attente et brouillons effacés');
      expect(prefs.onboardingDone, isFalse);
      expect(prefs.themeMode, 'system');
      expect(prefs.deviceRegistered, isFalse);
      expect(c.read(authProvider).status, AuthStatus.guest);
      expect(c.read(moderationProvider).blockedUsers, isEmpty);
      expect(await session.deviceId(), isNot(device), reason: 'nouvel identifiant d’appareil');
    });
  });

  group('API v1.1 : profil, stories, recherche', () {
    test('users/{id}/posts : tab et curseur opaque renvoyé tel quel', () async {
      final h = Harness((o) async => jsonBody(200, {
            'data': [postJson(847, type: 'image')],
            'meta': {'tab': 'media', 'limit': 20, 'has_more': true, 'next_before': 328},
          }), token: 'tok');
      final repo = ForumRepository(h.client);
      final p = await repo.userPosts(9, tab: 'media');
      expect(h.adapter.requests.last.uri.queryParameters['tab'], 'media');
      expect(p.items.single.type, 'image');
      expect(p.nextBefore, 328);
      await repo.userPosts(9, tab: 'media', before: p.nextBefore);
      expect(h.adapter.requests.last.uri.queryParameters['before'], '328');
    });

    test('users/{id} : 404 identique (inconnu, privé, bloqué)', () async {
      final h = Harness(
        (o) async => jsonBody(404, {'error': 'not_found', 'message': 'Compte introuvable.'}),
        token: 'tok',
      );
      expect((await failure(ForumRepository(h.client).user(3)))!.status, 404);
    });

    test('profil public : relations, onglets, couverture', () {
      final u = ForumUser.fromJson({
        'id': 234, 'username': 'mvtestb', 'name': 'Jetable B', 'avatar': '', 'verified': false,
        'about': '', 'cover': '/cover-1.png',
        'counts': {'posts': 1, 'followers': 0, 'following': 0}, 'joined_at': 1794826966,
        'is_me': false, 'is_following': true, 'follows_me': false, 'tabs': ['posts', 'media', 'likes'],
      });
      expect(u.isFollowing, isTrue);
      expect(u.tabs, ['posts', 'media', 'likes']);
      expect(u.joinedAt, isNotNull);
      expect(u.cover, endsWith('/cover-1.png'));
    });

    test('stories : lecture, et enabled=false', () async {
      final h = Harness((o) async => jsonBody(200, {
            'data': [
              {
                'user': {'id': 234, 'username': 'm', 'name': 'Jetable B', 'avatar': '', 'verified': false},
                'is_me': false, 'has_unseen': true,
                'items': [
                  {'id': 'abc', 'type': 'image', 'media_url': 'http://x/c.png', 'text': 'Coucou', 'expires_at': 1794834292, 'seen': false},
                  {'id': 'sans-media', 'type': 'image', 'media_url': ''},
                ],
              },
            ],
            'meta': {'enabled': true, 'total': 1},
          }), token: 'tok');
      final r = await ForumRepository(h.client).stories();
      expect(r.enabled, isTrue);
      expect(r.groups.single.items, hasLength(1));
      expect(r.groups.single.hasUnseen, isTrue);

      final off = StoriesResult.parse([], {'enabled': false});
      expect(off.enabled, isFalse);
      expect(off.groups, isEmpty);
    });

    test('search : type, q et limite', () async {
      final h = Harness((o) async => jsonBody(200, {
            'data': [
              {'id': 1, 'username': 'a', 'name': 'Ana', 'avatar': '', 'verified': false, 'about': 'Salut'},
            ],
            'meta': {'type': 'people', 'limit': 15, 'has_more': false, 'next_before': null},
          }), token: 'tok');
      final p = await ForumRepository(h.client).searchPeople('an');
      final q = h.adapter.requests.last.uri.queryParameters;
      expect(q['type'], 'people');
      expect(q['q'], 'an');
      expect(p.items.single.about, 'Salut');
      expect(p.hasMore, isFalse);
    });
  });

  group('modèles v1.1', () {
    test('publication : type, url nul, sondage, lien, poster', () {
      final p = Post.fromJson({
        ...postJson(1, type: 'poll', url: null, poll: {
          'total': 3, 'has_voted': false,
          'options': [
            {'option': 'Oui', 'votes': 2, 'percentage': 67},
            {'option': 'Non', 'votes': 1, 'percentage': 33},
          ],
        }, link: {'url': 'https://exemple.org', 'title': 'T', 'description': 'D', 'image_url': ''},
            media: [
              {'type': 'video', 'url': 'http://x/v.mp4', 'poster_url': 'http://x/p.jpg'},
            ]),
      });
      expect(p.type, 'poll');
      expect(p.url, isNull);
      expect(p.canShare, isFalse);
      expect(p.poll!.options.first.percentage, 67);
      expect(p.poll!.total, 3);
      expect(p.link!.title, 'T');
      expect(p.media.single.isVideo, isTrue);
      expect(p.media.single.posterUrl, 'http://x/p.jpg');
      expect(p.threadId, isNull);
      expect(post(2).canShare, isTrue);
    });

    test('ancienne réponse sans type : texte par défaut', () {
      final p = Post.fromJson({'id': 3, 'text': 'x', 'author': {'id': 1}});
      expect(p.type, 'text');
      expect(p.url, isNull);
    });

    test('éducation et BD : featured, featured_count', () async {
      final h = Harness((o) async => jsonBody(200, {
            'data': [
              {'slug': 'a', 'title': 'A', 'summary': '', 'category': 'c', 'category_label': 'C', 'image_url': '', 'minutes': 3, 'pinned': true, 'featured': true},
              {'slug': 'b', 'title': 'B', 'summary': '', 'category': 'c', 'category_label': 'C', 'image_url': '', 'minutes': 3, 'pinned': false, 'featured': false},
            ],
            'meta': {'total': 2, 'featured_count': 1, 'categories': {'c': 'C'}},
          }));
      final l = await ForumRepository(h.client).education();
      expect(l.items.first.featured, isTrue);
      expect(l.items.last.featured, isFalse);
      expect(l.featuredCount, 1);
      expect(ComicSummary.fromJson({'slug': 's', 'featured': true}).featured, isTrue);
      expect(ComicSummary.fromJson({'slug': 's'}).featured, isFalse);
    });

    test('notifications : created_at et seen renvoyés', () {
      final n = NotificationItem.fromJson({
        'id': 1, 'subject': 'like', 'entry_id': 5, 'created_at': 1716459519, 'seen': false,
        'actor': {'id': 3, 'username': 'a', 'name': 'Ana', 'avatar': ''},
      });
      expect(n.createdAt, isNotNull);
      expect(n.seen, isFalse);
      final old = NotificationItem.fromJson({'id': 2, 'subject': 'like', 'created_at': null, 'seen': null});
      expect(old.createdAt, isNull);
      expect(old.seen, isNull);
    });
  });

  group('retrait immédiat des contenus bloqués ou signalés', () {
    test('le fil en mémoire perd les publications de la personne bloquée', () async {
      final repo = FakeForumRepo()
        ..feedPosts = [post(1, authorId: 10), post(2, authorId: 11), post(3, authorId: 10)];
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: baseOverrides(repo),
      );
      addTearDown(c.dispose);
      await c.read(feedProvider.future);
      expect(c.read(feedProvider).value!.posts, hasLength(3));

      c.read(feedProvider.notifier).removeByAuthor(10);
      expect(c.read(feedProvider).value!.posts.map((p) => p.id), [2]);

      c.read(feedProvider.notifier).removePost(2);
      expect(c.read(feedProvider).value!.posts, isEmpty);
    });

    test('ModerationState filtre aussi les autres listes (profil, recherche, réponses)', () {
      final m = ProviderContainer();
      addTearDown(m.dispose);
      final posts = [post(1, authorId: 10), post(2, authorId: 11), post(3, authorId: 12)];
      m.read(moderationProvider.notifier).blockUser(10);
      m.read(moderationProvider.notifier).hidePost(3);
      expect(m.read(moderationProvider).filter(posts).map((p) => p.id), [2]);
      m.read(moderationProvider.notifier).unblockUser(10);
      expect(m.read(moderationProvider).filter(posts).map((p) => p.id), [1, 2]);
    });
  });
}
