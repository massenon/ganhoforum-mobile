import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/forum.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';

class FeedState {
  const FeedState({
    this.posts = const [],
    this.hasMore = false,
    this.next,
    this.loadingMore = false,
    this.moreError,
  });
  final List<Post> posts;
  final bool hasMore;
  final int? next;
  final bool loadingMore;
  final String? moreError;

  FeedState copy({
    List<Post>? posts,
    bool? hasMore,
    int? next,
    bool? loadingMore,
    String? moreError,
    bool clearMoreError = false,
  }) => FeedState(
    posts: posts ?? this.posts,
    hasMore: hasMore ?? this.hasMore,
    next: next ?? this.next,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: clearMoreError ? null : (moreError ?? this.moreError),
  );
}

/// Fil d'actualité paginé (réservé aux membres connectés).
class FeedController extends AsyncNotifier<FeedState> {
  @override
  Future<FeedState> build() async {
    // Recharge le fil quand le compte change (connexion, déconnexion).
    ref.watch(authProvider.select((s) => s.user?.id));
    final authed = ref.watch(authProvider.select((s) => s.isAuthenticated));
    if (!authed) return const FeedState();
    final page = await ref.read(repositoryProvider).feed();
    return FeedState(
      posts: page.items,
      hasMore: page.hasMore,
      next: page.nextBefore,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future.then((_) {}, onError: (_) {});
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || s.loadingMore || !s.hasMore || s.next == null) return;
    state = AsyncData(s.copy(loadingMore: true, clearMoreError: true));
    try {
      final page = await ref.read(repositoryProvider).feed(before: s.next);
      final known = s.posts.map((p) => p.id).toSet();
      state = AsyncData(
        s.copy(
          posts: [
            ...s.posts,
            ...page.items.where((p) => !known.contains(p.id)),
          ],
          hasMore: page.hasMore,
          next: page.nextBefore,
          loadingMore: false,
        ),
      );
    } on ApiException catch (e) {
      state = AsyncData(
        s.copy(loadingMore: false, moreError: e.displayMessage),
      );
    }
  }

  /// « J'aime » optimiste, annulé si le serveur refuse.
  Future<String?> toggleLike(Post p) async {
    final s = state.value;
    if (s == null) return null;
    _replace(
      p.id,
      (x) => x.copyWith(liked: !p.liked, likes: p.likes + (p.liked ? -1 : 1)),
    );
    try {
      final r = await ref.read(repositoryProvider).toggleLike(p.id);
      _replace(p.id, (x) => x.copyWith(liked: r.liked, likes: r.likes));
      return null;
    } on ApiException catch (e) {
      _replace(p.id, (x) => x.copyWith(liked: p.liked, likes: p.likes));
      return e.displayMessage;
    }
  }

  void _replace(int id, Post Function(Post) f) {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(
      s.copy(posts: [for (final p in s.posts) p.id == id ? f(p) : p]),
    );
  }

  /// Reporte dans le fil un « j'aime » fait depuis le détail.
  void applyLike(int id, bool liked, int likes) =>
      _replace(id, (x) => x.copyWith(liked: liked, likes: likes));

  /// Retire une publication du fil en mémoire (signalement).
  void removePost(int id) {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(s.copy(posts: s.posts.where((p) => p.id != id).toList()));
  }

  /// Retire du fil en mémoire tout ce qu'a écrit une personne (blocage).
  void removeByAuthor(int userId) {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(
      s.copy(posts: s.posts.where((p) => p.author.id != userId).toList()),
    );
  }

  /// Ajoute une publication en tête (après publication).
  void prepend(Post p) {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(
      s.copy(posts: [p, ...s.posts.where((x) => x.id != p.id)]),
    );
  }
}

/// Filtre de type du fil (`''` = tout). Côté client : l'API n'a pas de paramètre `type`.
class FeedTypeFilter extends Notifier<String> {
  @override
  String build() => '';
  void set(String t) => state = t;
}

final feedTypeFilterProvider = NotifierProvider<FeedTypeFilter, String>(
  FeedTypeFilter.new,
);

/// Stories (lecture seule). Une erreur réseau ne casse pas le fil : liste vide.
final storiesProvider = FutureProvider.autoDispose<StoriesResult>((ref) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  try {
    return await ref.watch(repositoryProvider).stories();
  } on ApiException {
    return const StoriesResult([], enabled: false);
  }
});

final feedProvider = AsyncNotifierProvider<FeedController, FeedState>(
  FeedController.new,
);

/// Détail d'une publication.
final postProvider = FutureProvider.autoDispose.family<Post, int>((ref, id) {
  return ref.watch(repositoryProvider).post(id);
});

class RepliesState {
  const RepliesState(this.items, {this.hasMore = false, this.next});
  final List<Post> items;
  final bool hasMore;
  final int? next;
}

final repliesProvider = FutureProvider.autoDispose.family<RepliesState, int>((
  ref,
  id,
) async {
  final p = await ref.watch(repositoryProvider).replies(id);
  return RepliesState(p.items, hasMore: p.hasMore, next: p.nextBefore);
});
