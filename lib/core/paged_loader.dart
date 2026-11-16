import 'package:flutter/foundation.dart';

import 'models/forum.dart';
import 'network/api_exception.dart';

/// Liste paginée par curseur (`before` = `next_before` renvoyé tel quel).
///
/// Sert aux onglets de profil, à la recherche et aux personnes bloquées.
class PagedLoader<T> extends ChangeNotifier {
  PagedLoader(this._fetch);
  final Future<PagedResult<T>> Function(int? before) _fetch;

  List<T> items = [];
  bool loading = false;
  bool loadingMore = false;
  bool hasMore = false;
  bool loaded = false;
  int? _next;

  /// Erreur du premier chargement.
  Object? error;

  /// Erreur d'un chargement supplémentaire.
  Object? moreError;
  bool _disposed = false;

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    error = null;
    moreError = null;
    _safeNotify();
    try {
      final p = await _fetch(null);
      items = [...p.items];
      hasMore = p.hasMore;
      _next = p.nextBefore;
      loaded = true;
    } on ApiException catch (e) {
      error = e;
      items = [];
      hasMore = false;
    }
    loading = false;
    _safeNotify();
  }

  Future<void> more() async {
    if (loading || loadingMore || !hasMore || _next == null) return;
    loadingMore = true;
    moreError = null;
    _safeNotify();
    try {
      final p = await _fetch(_next);
      items = [...items, ...p.items];
      hasMore = p.hasMore;
      _next = p.nextBefore;
    } on ApiException catch (e) {
      moreError = e;
    }
    loadingMore = false;
    _safeNotify();
  }

  void removeWhere(bool Function(T) test) {
    items = items.where((e) => !test(e)).toList();
    _safeNotify();
  }

  void replaceWhere(bool Function(T) test, T Function(T) f) {
    items = [for (final e in items) test(e) ? f(e) : e];
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
