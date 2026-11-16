import 'dart:convert';
import 'dart:math';

import 'package:uuid/uuid.dart';

import '../storage/key_value_store.dart';
import 'api_exception.dart';

/// Clés d'idempotence conservées en mémoire : tant qu'une même action (même
/// portée + même contenu) n'a pas abouti, on réutilise la MÊME clé, de sorte
/// qu'un renvoi après coupure réseau ne crée pas de doublon côté serveur.
class IdempotencyKeys {
  final Map<String, String> _keys = {};

  String keyFor(String scope, String payload) =>
      _keys.putIfAbsent('$scope|$payload', () => const Uuid().v4());

  /// À appeler quand l'action a abouti (ou a été abandonnée).
  void release(String scope, String payload) => _keys.remove('$scope|$payload');
}

/// Action en attente d'envoi (persistée dans le stockage chiffré).
class PendingAction {
  PendingAction({
    required this.id,
    required this.kind,
    required this.path,
    required this.body,
    required this.idempotencyKey,
    required this.createdAt,
    this.attempts = 0,
  });

  final String id;

  /// `alert` : création d'alerte.
  final String kind;
  final String path;
  final Map<String, dynamic> body;
  final String idempotencyKey;
  final int createdAt;
  final int attempts;

  PendingAction withAttempt() => PendingAction(
    id: id,
    kind: kind,
    path: path,
    body: body,
    idempotencyKey: idempotencyKey,
    createdAt: createdAt,
    attempts: attempts + 1,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'path': path,
    'body': body,
    'key': idempotencyKey,
    'at': createdAt,
    'n': attempts,
  };

  static PendingAction? tryParse(Object? j) {
    if (j is! Map) return null;
    final key = j['key'];
    final id = j['id'];
    if (key is! String || id is! String || j['path'] is! String) return null;
    return PendingAction(
      id: id,
      kind: '${j['kind']}',
      path: j['path'] as String,
      body: j['body'] is Map ? Map<String, dynamic>.from(j['body'] as Map) : {},
      idempotencyKey: key,
      createdAt: j['at'] is int ? j['at'] as int : 0,
      attempts: j['n'] is int ? j['n'] as int : 0,
    );
  }
}

/// Résultat d'un vidage de la file.
class FlushReport {
  const FlushReport({
    this.sent = const [],
    this.rejected = const [],
    this.remaining = 0,
  });

  /// Actions envoyées (avec la valeur renvoyée par l'expéditeur).
  final List<MapEntry<PendingAction, Object?>> sent;

  /// Actions refusées définitivement par le serveur (4xx) et retirées.
  final List<MapEntry<PendingAction, ApiException>> rejected;
  final int remaining;
}

typedef PendingSender = Future<Object?> Function(PendingAction action);

/// File d'attente persistante des actions sensibles (alertes) : l'action reste
/// dans la file, avec sa clé d'idempotence, tant que le serveur ne l'a pas
/// acceptée ou définitivement refusée.
class PendingQueue {
  PendingQueue(this._store, {this._storageKey = 'gn_pending_actions'});
  final KeyValueStore _store;
  final String _storageKey;
  bool _flushing = false;

  Future<List<PendingAction>> all() async {
    final raw = await _store.read(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final l = jsonDecode(raw);
      if (l is! List) return [];
      return l.map(PendingAction.tryParse).whereType<PendingAction>().toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(List<PendingAction> l) async {
    if (l.isEmpty) {
      await _store.delete(_storageKey);
    } else {
      await _store.write(
        _storageKey,
        jsonEncode(l.map((e) => e.toJson()).toList()),
      );
    }
  }

  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${Random().nextInt(1 << 20).toRadixString(36)}';

  Future<PendingAction> enqueue({
    required String kind,
    required String path,
    required Map<String, dynamic> body,
    String? idempotencyKey,
  }) async {
    final a = PendingAction(
      id: newId(),
      kind: kind,
      path: path,
      body: body,
      idempotencyKey: idempotencyKey ?? const Uuid().v4(),
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    final l = await all();
    l.add(a);
    await _save(l);
    return a;
  }

  Future<void> remove(String id) async {
    final l = await all();
    l.removeWhere((e) => e.id == id);
    await _save(l);
  }

  /// Envoie les actions dans l'ordre. S'arrête à la première erreur
  /// « réessayable » (réseau, 429, 5xx, 401) pour conserver l'ordre.
  Future<FlushReport> flush(PendingSender sender) async {
    if (_flushing) return FlushReport(remaining: (await all()).length);
    _flushing = true;
    final sent = <MapEntry<PendingAction, Object?>>[];
    final rejected = <MapEntry<PendingAction, ApiException>>[];
    try {
      final l = await all();
      for (final a in List.of(l)) {
        try {
          final r = await sender(a);
          sent.add(MapEntry(a, r));
          l.removeWhere((e) => e.id == a.id);
          await _save(l);
        } on ApiException catch (e) {
          if (e.isRetryable) {
            final i = l.indexWhere((x) => x.id == a.id);
            if (i >= 0) l[i] = l[i].withAttempt();
            await _save(l);
            break;
          }
          rejected.add(MapEntry(a, e));
          l.removeWhere((x) => x.id == a.id);
          await _save(l);
        }
      }
      return FlushReport(sent: sent, rejected: rejected, remaining: l.length);
    } finally {
      _flushing = false;
    }
  }
}
