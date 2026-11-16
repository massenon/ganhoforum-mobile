import 'package:flutter_test/flutter_test.dart';
import 'package:ganho_forum/core/network/api_exception.dart';
import 'package:ganho_forum/core/network/idempotency.dart';
import 'package:ganho_forum/core/storage/key_value_store.dart';

ApiException net() =>
    ApiException(code: 'network', message: 'Pas de connexion.');
ApiException refused() =>
    ApiException(status: 422, code: 'validation_failed', message: 'Refusé.');

void main() {
  group('clés d’idempotence', () {
    test('même action = même clé tant qu’elle n’a pas abouti', () {
      final k = IdempotencyKeys();
      final a = k.keyFor('post:0', 'Bonjour');
      expect(k.keyFor('post:0', 'Bonjour'), a);
      expect(k.keyFor('post:0', 'Autre texte'), isNot(a));
      expect(k.keyFor('post:1', 'Bonjour'), isNot(a));
      k.release('post:0', 'Bonjour');
      expect(k.keyFor('post:0', 'Bonjour'), isNot(a));
    });

    test('clé valide pour l’API (8 à 64 caractères)', () {
      final a = IdempotencyKeys().keyFor('s', 'p');
      expect(a.length, inInclusiveRange(8, 64));
    });
  });

  group('file d’attente', () {
    late MemoryKeyValueStore store;
    late PendingQueue q;
    setUp(() {
      store = MemoryKeyValueStore();
      q = PendingQueue(store);
    });

    test('enqueue persiste et conserve la clé', () async {
      final a = await q.enqueue(
          kind: 'alert', path: 'alerts', body: {'category': 1, 'message': 'abc'});
      expect(a.idempotencyKey.length, greaterThanOrEqualTo(8));
      final again = await PendingQueue(store).all();
      expect(again.single.id, a.id);
      expect(again.single.idempotencyKey, a.idempotencyKey);
      expect(again.single.body['message'], 'abc');
    });

    test('succès : l’action quitte la file, clé transmise à l’expéditeur',
        () async {
      final a = await q.enqueue(kind: 'alert', path: 'alerts', body: {});
      String? seen;
      final r = await q.flush((x) async {
        seen = x.idempotencyKey;
        return 'SPG-1';
      });
      expect(seen, a.idempotencyKey);
      expect(r.sent.single.value, 'SPG-1');
      expect(r.remaining, 0);
      expect(await q.all(), isEmpty);
      expect(store.data, isEmpty);
    });

    test('coupure réseau : l’action reste, MÊME clé, tentative comptée',
        () async {
      final a = await q.enqueue(kind: 'alert', path: 'alerts', body: {});
      final r1 = await q.flush((_) async => throw net());
      expect(r1.sent, isEmpty);
      expect(r1.remaining, 1);
      final left = (await q.all()).single;
      expect(left.idempotencyKey, a.idempotencyKey);
      expect(left.attempts, 1);
      final keys = <String>[];
      await q.flush((x) async {
        keys.add(x.idempotencyKey);
        return 'ok';
      });
      expect(keys, [a.idempotencyKey]);
      expect(await q.all(), isEmpty);
    });

    test('refus définitif (422) : retirée de la file et signalée', () async {
      await q.enqueue(kind: 'alert', path: 'alerts', body: {});
      final r = await q.flush((_) async => throw refused());
      expect(r.rejected.single.value.status, 422);
      expect(r.remaining, 0);
      expect(await q.all(), isEmpty);
    });

    test('ordre conservé : arrêt à la première erreur réessayable', () async {
      final a = await q.enqueue(kind: 'alert', path: 'alerts', body: {'n': 1});
      final b = await q.enqueue(kind: 'alert', path: 'alerts', body: {'n': 2});
      var calls = 0;
      final r = await q.flush((x) async {
        calls++;
        throw ApiException(
            status: 429, code: 'too_many_requests', message: 'Trop');
      });
      expect(calls, 1);
      expect(r.remaining, 2);
      expect((await q.all()).map((e) => e.id), [a.id, b.id]);
    });

    test('contenu illisible ignoré', () async {
      await store.write('gn_pending_actions', 'pas du json');
      expect(await q.all(), isEmpty);
    });
  });
}
