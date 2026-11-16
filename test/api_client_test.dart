import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ganho_forum/core/network/api_exception.dart';
import 'package:ganho_forum/core/network/interceptors.dart';

import 'support/fakes.dart';

Future<ApiException?> failure(Future<dynamic> f) =>
    f.then((_) => null, onError: (Object e) => e as ApiException);

void main() {
  group('en-têtes', () {
    test('X-Device-Id (UUID) toujours présent, Bearer seulement avec un jeton',
        () async {
      final h = Harness((o) async => jsonBody(200, {'data': {'ok': true}}));
      await h.client.get('status', auth: false);
      final first = h.adapter.requests.last;
      expect(first.headers['X-Device-Id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(first.headers.containsKey('Authorization'), isFalse);
      expect(first.uri.toString(), 'https://example.test/api/mobile/v1/status');

      await h.session.saveToken('a' * 64);
      await h.client.get('me');
      final r = h.adapter.requests.last;
      expect(r.headers['Authorization'], 'Bearer ${'a' * 64}');
      expect(r.headers['X-Device-Id'], first.headers['X-Device-Id']);
    });

    test('un appel public n’envoie pas le jeton, même connecté', () async {
      final h = Harness((o) async => jsonBody(200, {'data': []}), token: 'tok');
      await h.client.get('education', auth: false);
      expect(h.adapter.requests.last.headers.containsKey('Authorization'),
          isFalse);
    });

    test('Idempotency-Key transmis tel quel sur les POST', () async {
      final h = Harness((o) async => jsonBody(201, {'data': {'id': 1}}),
          token: 'tok');
      await h.client
          .post('posts', body: {'text': 'x'}, idempotencyKey: 'key-12345678');
      final r = h.adapter.requests.last;
      expect(r.headers['Idempotency-Key'], 'key-12345678');
      expect(r.method, 'POST');
      expect(r.data, {'text': 'x'});
    });

    test('lit data et meta', () async {
      final h = Harness((o) async => jsonBody(200, {
            'data': [1, 2],
            'meta': {'has_more': true, 'next_before': 5},
          }));
      final r = await h.client.get('feed');
      expect(r.list, [1, 2]);
      expect(r.meta['next_before'], 5);
    });
  });

  group('429 et Retry-After', () {
    test('secondes', () async {
      final h = Harness((o) async => jsonBody(
            429,
            {'error': 'too_many_requests', 'message': 'Trop de demandes.'},
            headers: {'retry-after': '30'},
          ));
      final e = await failure(h.client.get('feed'));
      expect(e!.status, 429);
      expect(e.isRateLimited, isTrue);
      expect(e.retryAfter, const Duration(seconds: 30));
      expect(e.displayMessage, contains('30 s'));
    });

    test('absent : 60 s par défaut', () async {
      final h =
          Harness((o) async => jsonBody(429, {'error': 'too_many_requests'}));
      final e = await failure(h.client.get('feed'));
      expect(e!.retryAfter, const Duration(seconds: 60));
    });

    test('parseRetryAfter : secondes, date HTTP, invalide', () {
      expect(parseRetryAfter('12'), const Duration(seconds: 12));
      expect(
        parseRetryAfter('Wed, 21 Oct 2026 07:28:30 GMT',
            now: DateTime.utc(2026, 10, 21, 7, 28)),
        const Duration(seconds: 30),
      );
      expect(
        parseRetryAfter('Wed, 21 Oct 2026 07:00:00 GMT',
            now: DateTime.utc(2026, 10, 21, 8)),
        Duration.zero,
      );
      expect(parseRetryAfter('bientôt'), isNull);
      expect(parseRetryAfter(null), isNull);
    });

    test('503 : service indisponible avec Retry-After', () async {
      final h = Harness((o) async => jsonBody(
            503,
            {'error': 'alerts_unavailable', 'message': 'Indisponible.'},
            headers: {'retry-after': '15'},
          ));
      final e = await failure(h.client.get('alerts/config'));
      expect(e!.isMaintenance, isTrue);
      expect(e.retryAfter, const Duration(seconds: 15));
    });
  });

  group('401 et appareil révoqué', () {
    test('401 unauthenticated avec jeton : callback une fois, erreur typée',
        () async {
      final h = Harness(
        (o) async => jsonBody(
            401, {'error': 'unauthenticated', 'message': 'Session expirée.'}),
        token: 'old',
      );
      final e = await failure(h.client.get('me'));
      expect(e!.isUnauthenticated, isTrue);
      expect(h.unauthorized, 1);
      expect(h.revoked, 0);
    });

    test('401 sans jeton envoyé : pas de déconnexion', () async {
      final h = Harness((o) async => jsonBody(401, {'error': 'unauthenticated'}));
      await failure(h.client.get('me'));
      expect(h.unauthorized, 0);
    });

    test('invalid_credentials ne déclenche pas la purge', () async {
      final h = Harness(
        (o) async => jsonBody(401, {
          'error': 'invalid_credentials',
          'message': 'Identifiants incorrects.'
        }),
        token: 'tok',
      );
      final e = await failure(h.client.post('auth/login', auth: false, body: {}));
      expect(e!.code, 'invalid_credentials');
      expect(e.isUnauthenticated, isFalse);
      expect(h.unauthorized, 0);
    });

    test('403 device_revoked : effacement local demandé', () async {
      final h = Harness(
        (o) async => jsonBody(
            403, {'error': 'device_revoked', 'message': 'Appareil révoqué.'}),
        token: 't',
      );
      final e = await failure(h.client.get('feed'));
      expect(e!.isDeviceRevoked, isTrue);
      expect(h.revoked, 1);
    });
  });

  group('autres erreurs', () {
    test('422 : erreurs par champ, non réessayable', () async {
      final h = Harness((o) async => jsonBody(422, {
            'error': 'validation_failed',
            'message': 'Vérifiez les champs signalés.',
            'errors': {
              'text': ['Écrivez du texte.'],
            },
          }));
      final e = await failure(h.client.post('posts', body: {}));
      expect(e!.fieldError('text'), 'Écrivez du texte.');
      expect(e.isRetryable, isFalse);
    });

    test('réseau coupé : erreur « network » réessayable', () async {
      final h = Harness((o) async => throw DioException.connectionError(
            requestOptions: o,
            reason: 'offline',
          ));
      final e = await failure(h.client.get('feed'));
      expect(e!.isNetwork, isTrue);
      expect(e.isRetryable, isTrue);
      expect(e.message, contains('connexion'));
    });
  });
}
