import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/network/api_exception.dart';
import '../../core/paged_loader.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import '../feed/feed_controller.dart';
import '../feed/post_card.dart';
import '../moderation/moderation_state.dart';

const _tabLabels = {
  'posts': 'Publications',
  'media': 'Médias',
  'likes': 'J’aime',
};

const _emptyText = {
  'posts': 'Aucune publication pour le moment.',
  'media': 'Aucun média pour le moment.',
  'likes': 'Aucun j’aime pour le moment.',
};

/// Onglets Publications / Médias / J'aime d'un profil (le sien ou celui d'une
/// autre personne), avec pagination `before` et états vide / erreur / indisponible.
class ProfileTabsView extends ConsumerStatefulWidget {
  const ProfileTabsView({super.key, required this.userId, this.tabs = const []});
  final int userId;

  /// Onglets annoncés par le serveur ; par défaut les trois.
  final List<String> tabs;

  @override
  ConsumerState<ProfileTabsView> createState() => ProfileTabsViewState();
}

class ProfileTabsViewState extends ConsumerState<ProfileTabsView>
    with SingleTickerProviderStateMixin {
  late final List<String> _tabs;
  late final TabController _tc;
  final Map<String, PagedLoader<Post>> _loaders = {};

  @override
  void initState() {
    super.initState();
    final t = [
      for (final x in widget.tabs)
        if (_tabLabels.containsKey(x)) x,
    ];
    _tabs = t.isEmpty ? _tabLabels.keys.toList() : t;
    _tc = TabController(length: _tabs.length, vsync: this)
      ..addListener(() {
        if (!_tc.indexIsChanging) {
          _loader(_tabs[_tc.index]);
          setState(() {});
        }
      });
    _loader(_tabs.first);
  }

  PagedLoader<Post> _loader(String tab) {
    return _loaders.putIfAbsent(tab, () {
      final l = PagedLoader<Post>(
        (before) => ref
            .read(repositoryProvider)
            .userPosts(widget.userId, tab: tab, before: before),
      );
      l.addListener(() {
        if (mounted) setState(() {});
      });
      Future.microtask(l.refresh);
      return l;
    });
  }

  /// Tirer pour rafraîchir : recharge l'onglet affiché.
  Future<void> refresh() => _loader(_tabs[_tc.index]).refresh();

  @override
  void dispose() {
    _tc.dispose();
    for (final l in _loaders.values) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _like(PagedLoader<Post> l, Post p) async {
    l.replaceWhere(
      (x) => x.id == p.id,
      (x) => x.copyWith(liked: !p.liked, likes: p.likes + (p.liked ? -1 : 1)),
    );
    try {
      final r = await ref.read(repositoryProvider).toggleLike(p.id);
      l.replaceWhere(
        (x) => x.id == p.id,
        (x) => x.copyWith(liked: r.liked, likes: r.likes),
      );
      ref.read(feedProvider.notifier).applyLike(p.id, r.liked, r.likes);
    } on ApiException catch (e) {
      l.replaceWhere(
        (x) => x.id == p.id,
        (x) => x.copyWith(liked: p.liked, likes: p.likes),
      );
      if (mounted) showToast(context, e.displayMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tab = _tabs[_tc.index];
    final l = _loader(tab);
    final mod = ref.watch(moderationProvider);
    final posts = mod.filter(l.items);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: context.gn.border),
              bottom: BorderSide(color: context.gn.border),
            ),
          ),
          child: TabBar(
            controller: _tc,
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            tabs: [
              for (final t in _tabs)
                Tab(
                  height: 52,
                  child: Text(
                    _tabLabels[t]!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textScaler: MediaQuery.textScalerOf(context).clamp(
                      maxScaleFactor: 1.3,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Semantics(
          liveRegion: true,
          child: _body(context, tab, l, posts),
        ),
      ],
    );
  }

  Widget _body(
    BuildContext context,
    String tab,
    PagedLoader<Post> l,
    List<Post> posts,
  ) {
    if (!l.loaded && l.error == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: LoadingBox(),
      );
    }
    if (l.error != null) {
      final e = l.error;
      final notFound = e is ApiException && e.status == 404;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: notFound
            ? const EmptyState(
                icon: Icons.lock_outline_rounded,
                title: 'Contenu indisponible',
                message:
                    'Ce profil n’est pas disponible : il est peut-être privé ou bloqué.',
              )
            : ErrorState(error: e!, onRetry: l.refresh),
      );
    }
    if (posts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: EmptyState(
          icon: tab == 'media'
              ? Icons.photo_library_outlined
              : (tab == 'likes'
                    ? Icons.favorite_border_rounded
                    : Icons.forum_outlined),
          title: _emptyText[tab] ?? 'Rien à afficher.',
        ),
      );
    }
    return Column(
      children: [
        for (final p in posts)
          PostCard(
            post: p,
            compact: true,
            openAuthor: p.author.id != widget.userId,
            onTap: () => context.push('/post/${p.id}'),
            onLike: () => _like(l, p),
          ),
        if (l.loadingMore)
          const Padding(padding: EdgeInsets.all(18), child: LoadingBox()),
        if (l.moreError != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              (l.moreError is ApiException)
                  ? (l.moreError as ApiException).displayMessage
                  : 'Chargement impossible.',
              textAlign: TextAlign.center,
            ),
          ),
        if (l.hasMore && !l.loadingMore)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Center(
              child: OutlinedButton(
                onPressed: l.more,
                child: Text(
                  l.moreError != null ? 'Réessayer' : 'Afficher plus',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
