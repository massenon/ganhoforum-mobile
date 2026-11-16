import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import '../auth/login_prompt.dart';
import '../moderation/moderation_state.dart';
import '../stories/stories_bar.dart';
import 'composer_sheet.dart';
import 'feed_controller.dart';
import 'post_card.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});
  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _scroll = ScrollController();
  String _autoFilter = '';
  int _autoPages = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 500) {
        ref.read(feedProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const RainbowRule(),
          GnHeader(
            title: 'Forum de discussion',
            actions: [
              if (auth.isAuthenticated)
                IconButton(
                  tooltip: 'Rechercher',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => context.push('/search'),
                ),
              if (auth.isAuthenticated)
                IconButton(
                  tooltip: 'Notifications',
                  icon: const Icon(Icons.notifications_none_rounded),
                  onPressed: () => context.push('/notifications'),
                ),
            ],
          ),
          Expanded(
            child: auth.isAuthenticated
                ? _list(context)
                : const LoginPrompt(
                    title: 'Rejoignez la conversation',
                    message:
                        'Connectez-vous pour lire le fil, publier et répondre. '
                        'Les fiches éducatives, les bandes dessinées et l’alerte restent accessibles sans compte.',
                  ),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context) {
    final feed = ref.watch(feedProvider);
    final me = ref.watch(authProvider).user;
    final filter = ref.watch(feedTypeFilterProvider);
    final mod = ref.watch(moderationProvider);
    return feed.when(
      loading: () => const LoadingBox(),
      error: (e, _) =>
          ErrorState(error: e, onRetry: () => ref.invalidate(feedProvider)),
      data: (s) {
        final base = mod.filter(s.posts);
        final posts = filter.isEmpty
            ? base
            : [for (final p in base) if (p.type == filter) p];
        // Filtre côté client : si peu de résultats, on charge les pages suivantes
        // (3 au plus par filtre ; ensuite, bouton « Charger plus »).
        if (filter != _autoFilter) {
          _autoFilter = filter;
          _autoPages = 0;
        }
        if (filter.isNotEmpty &&
            posts.length < 5 &&
            s.hasMore &&
            !s.loadingMore &&
            s.moreError == null &&
            _autoPages < 3) {
          _autoPages++;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) ref.read(feedProvider.notifier).loadMore();
          });
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(storiesProvider);
            await ref.read(feedProvider.notifier).refresh();
          },
          child: ListView.builder(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 110),
            itemCount: posts.length + 4,
            itemBuilder: (context, i) {
              if (i == 0) {
                return _ComposerBox(
                  name: me?.displayName ?? '',
                  avatar: me?.avatar ?? '',
                  id: me?.id ?? 0,
                  onTap: () async {
                    final p = await showComposer(context);
                    if (p != null) {
                      ref.read(feedProvider.notifier).prepend(p);
                      if (context.mounted) {
                        showToast(context, 'Publication envoyée.');
                      }
                    }
                  },
                );
              }
              if (i == 1) return const StoriesBar();
              if (i == 2) return _TypeFilters(selected: filter);
              if (i == posts.length + 3) {
                if (s.loadingMore) {
                  return const Padding(
                    padding: EdgeInsets.all(18),
                    child: LoadingBox(),
                  );
                }
                if (s.moreError != null) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(s.moreError!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: () =>
                              ref.read(feedProvider.notifier).loadMore(),
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  );
                }
                if (posts.isEmpty) {
                  return SizedBox(
                    height: 360,
                    child: EmptyState(
                      icon: Icons.forum_outlined,
                      title: filter.isEmpty
                          ? 'Pas encore de publications'
                          : 'Aucune publication de ce type',
                      message: filter.isEmpty
                          ? 'Soyez la première personne à vous exprimer.'
                          : 'Essayez un autre filtre ou revenez à « Tout ».',
                      action: filter.isNotEmpty && s.hasMore
                          ? OutlinedButton(
                              onPressed: () =>
                                  ref.read(feedProvider.notifier).loadMore(),
                              child: const Text('Charger plus de publications'),
                            )
                          : null,
                    ),
                  );
                }
                return const SizedBox(height: 8);
              }
              final p = posts[i - 3];
              return PostCard(
                post: p,
                compact: true,
                onTap: () => context.push('/post/${p.id}'),
                onLike: () async {
                  final err = await ref
                      .read(feedProvider.notifier)
                      .toggleLike(p);
                  if (err != null && context.mounted) showToast(context, err);
                },
              );
            },
          ),
        );
      },
    );
  }
}

/// Puces de type de publication (filtre côté client sur le champ `type`).
class _TypeFilters extends ConsumerWidget {
  const _TypeFilters({required this.selected});
  final String selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ['', ...postTypes];
    return SizedBox(
      height: 56,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final t = items[i];
          final label = t.isEmpty ? 'Tout' : postTypeLabel(t);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(label),
              selected: selected == t,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => ref.read(feedTypeFilterProvider.notifier).set(t),
            ),
          );
        },
      ),
    );
  }
}

class _ComposerBox extends StatelessWidget {
  const _ComposerBox({
    required this.name,
    required this.avatar,
    required this.id,
    required this.onTap,
  });
  final String name;
  final String avatar;
  final int id;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final first = name.split(' ').first;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.gn.border)),
      ),
      child: Row(
        children: [
          GnAvatar(name: name, url: avatar, id: id, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Nouvelle publication : exprimez-vous',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(26),
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: context.gn.input,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: context.gn.border2),
                  ),
                  child: Text(
                    first.isEmpty
                        ? 'Exprimez-vous ?'
                        : 'Bonjour $first, exprimez-vous ?',
                    style: context.tt.bodyMedium?.copyWith(
                      color: context.gn.placeholder,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
