import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import 'composer_sheet.dart';
import 'feed_controller.dart';
import '../moderation/moderation_state.dart';
import 'post_card.dart';

class PostDetailScreen extends ConsumerWidget {
  const PostDetailScreen({super.key, required this.postId});
  final int postId;

  Future<void> _like(BuildContext context, WidgetRef ref) async {
    try {
      final r = await ref.read(repositoryProvider).toggleLike(postId);
      ref.read(feedProvider.notifier).applyLike(postId, r.liked, r.likes);
      ref.invalidate(postProvider(postId));
    } on ApiException catch (e) {
      if (context.mounted) showToast(context, e.displayMessage);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = ref.watch(postProvider(postId));
    final replies = ref.watch(repliesProvider(postId));
    final mod = ref.watch(moderationProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Discussion')),
      body: SafeArea(
        child: post.when(
          loading: () => const LoadingBox(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(postProvider(postId)),
          ),
          data: (p) {
            if (mod.hides(p)) {
              // Publication signalée ou personne bloquée : on quitte l'écran.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) Navigator.of(context).maybePop();
              });
              return const SizedBox.shrink();
            }
            return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(postProvider(postId));
              ref.invalidate(repliesProvider(postId));
              await ref
                  .read(repliesProvider(postId).future)
                  .then((_) {}, onError: (_) {});
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 90),
              children: [
                PostCard(post: p, onLike: () => _like(context, ref)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                  child: Semantics(
                    header: true,
                    child: Text('Réponses', style: context.tt.titleSmall),
                  ),
                ),
                replies.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: LoadingBox(),
                  ),
                  error: (e, _) => SizedBox(
                    height: 220,
                    child: ErrorState(
                      error: e,
                      onRetry: () => ref.invalidate(repliesProvider(postId)),
                    ),
                  ),
                  data: (r) => r.items.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Aucune réponse pour le moment.',
                            style: context.tt.bodyMedium,
                          ),
                        )
                      : Column(
                          children: [
                            for (final x in mod.filter(r.items))
                              PostCard(post: x),
                          ],
                        ),
                ),
              ],
            ),
            );
          },
        ),
      ),
      floatingActionButton: post.hasValue
          ? FloatingActionButton.extended(
              onPressed: () async {
                final r = await showComposer(
                  context,
                  threadId: postId,
                  title: 'Répondre',
                  hint: 'Votre réponse…',
                  action: 'Répondre',
                );
                if (r != null) {
                  ref.invalidate(repliesProvider(postId));
                  ref.invalidate(postProvider(postId));
                  if (context.mounted) showToast(context, 'Réponse envoyée.');
                }
              },
              icon: const Icon(Icons.reply_rounded),
              label: const Text('Répondre'),
            )
          : null,
    );
  }
}
