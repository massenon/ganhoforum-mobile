import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/content.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import '../../core/util/format.dart';

final comicsProvider = FutureProvider<List<ComicSummary>>((ref) {
  return ref.watch(repositoryProvider).comics();
});

final comicDetailProvider = FutureProvider.autoDispose
    .family<ComicDetail, String>((ref, slug) {
      return ref.watch(repositoryProvider).comicDetail(slug);
    });

class ComicsScreen extends ConsumerWidget {
  const ComicsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(comicsProvider);
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const RainbowRule(),
          const GnHeader(title: 'Bandes dessinées'),
          Expanded(
            child: data.when(
              loading: () => const LoadingBox(),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(comicsProvider),
              ),
              data: (list) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(comicsProvider);
                  await ref
                      .read(comicsProvider.future)
                      .then((_) {}, onError: (_) {});
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 110),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Des histoires courtes pour comprendre',
                            style: context.tt.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Quelques cases suffisent pour reconnaître une situation, savoir quoi '
                            'faire et rappeler que l’on n’est jamais seul·e.',
                            style: context.tt.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Text('Aucune bande dessinée pour le moment.'),
                      ),
                    for (final c in list)
                      _ComicCard(
                        c,
                        onTap: () => context.push('/comics/${c.slug}'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComicCard extends StatelessWidget {
  const _ComicCard(this.c, {required this.onTap});
  final ComicSummary c;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Material(
        color: context.cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: context.gn.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          label:
              '${c.featured ? 'À la une. ' : ''}${c.title}. ${plural(c.panelCount, 'case')}.'
              '${c.hasBubbles ? ' Avec bulles de conversation.' : ''}',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        c.coverUrl,
                        fit: BoxFit.cover,
                        cacheWidth: 900,
                        errorBuilder: (_, _, _) =>
                            Container(color: context.gn.chip),
                        loadingBuilder: (_, child, p) => p == null
                            ? child
                            : Container(color: context.gn.chip),
                      ),
                      if (c.featured)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: GnPalette.yellow,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'À LA UNE',
                              style: TextStyle(
                                color: GnPalette.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: GnPalette.ink,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            plural(c.panelCount, 'case'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: c.categoryLabel.toUpperCase(),
                              style: TextStyle(color: context.cs.primary),
                            ),
                            if (c.hasBubbles)
                              const TextSpan(
                                text: '  ·  Avec bulles de conversation',
                              ),
                          ],
                        ),
                        style: context.tt.labelSmall?.copyWith(
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(c.title, style: context.tt.titleMedium),
                      if (c.summary.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          c.summary,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
