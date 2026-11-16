import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/content.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';

final educationProvider = FutureProvider<EduList>((ref) {
  return ref.watch(repositoryProvider).education();
});

final educationDetailProvider = FutureProvider.autoDispose
    .family<EduDetail, String>((ref, slug) {
      return ref.watch(repositoryProvider).educationDetail(slug);
    });

class EducationScreen extends ConsumerStatefulWidget {
  const EducationScreen({super.key});
  @override
  ConsumerState<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends ConsumerState<EducationScreen> {
  String _cat = '';

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(educationProvider);
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const RainbowRule(),
          const GnHeader(title: 'Contenus éducatifs'),
          Expanded(
            child: data.when(
              loading: () => const LoadingBox(),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(educationProvider),
              ),
              data: (list) {
                var items = _cat.isEmpty
                    ? list.items
                    : list.items.where((e) => e.category == _cat).toList();
                // Carte « À la une » en tête (première fiche épinglée), sans filtre.
                EduSummary? hero;
                if (_cat.isEmpty) {
                  for (final e in items) {
                    if (e.featured) {
                      hero = e;
                      break;
                    }
                  }
                  if (hero != null) {
                    final slug = hero.slug;
                    items = [
                      for (final e in items)
                        if (e.slug != slug) e,
                    ];
                  }
                }
                int count(String k) =>
                    list.items.where((e) => e.category == k).length;
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(educationProvider);
                    await ref
                        .read(educationProvider.future)
                        .then((_) {}, onError: (_) {});
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 110),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Comprendre pour mieux se protéger',
                              style: context.tt.headlineSmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Des fiches claires sur les violences numériques : ce que c’est, '
                              'comment les reconnaître, que faire et où trouver de l’aide. '
                              'Rien de tout cela n’est de votre faute.',
                              style: context.tt.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 56,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          children: [
                            _CatChip(
                              'Toutes (${list.items.length})',
                              _cat.isEmpty,
                              () => setState(() => _cat = ''),
                            ),
                            for (final e in list.categories.entries)
                              if (count(e.key) > 0)
                                _CatChip(
                                  '${e.value} (${count(e.key)})',
                                  _cat == e.key,
                                  () => setState(() => _cat = e.key),
                                ),
                          ],
                        ),
                      ),
                      if (hero != null)
                        _FeaturedCard(
                          hero,
                          onTap: () => context.push('/education/${hero!.slug}'),
                        ),
                      Semantics(
                        liveRegion: true,
                        child: Column(
                          children: [
                            if (items.isEmpty && hero == null)
                              const Padding(
                                padding: EdgeInsets.all(30),
                                child: Text(
                                  'Aucune fiche dans cette catégorie.',
                                ),
                              ),
                            for (final it in items)
                              _EduCard(
                                it,
                                onTap: () =>
                                    context.push('/education/${it.slug}'),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.gn.bg2,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: context.gn.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Besoin d’en parler ?',
                              style: context.tt.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Vous pouvez créer une alerte : l’équipe GANXÔ vous écoute et vous oriente.',
                              style: context.tt.bodyMedium,
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => context.go('/alert'),
                              child: const Text('Créer une alerte VBG'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Grande carte « À la une » (fiche épinglée), en tête de la liste.
class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard(this.item, {required this.onTap});
  final EduSummary item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Material(
        color: GnPalette.ink2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Colors.white24),
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          label:
              'À la une : ${item.title}. ${item.categoryLabel}. ${item.minutes} minutes de lecture.',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  // Sans illustration : bandeau spectre plus bas, pas de grand vide.
                  aspectRatio: item.imageUrl.isEmpty ? 4 : 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (item.imageUrl.isEmpty)
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: GnPalette.spectrum),
                          ),
                        )
                      else
                        Image.network(
                          item.imageUrl,
                          fit: BoxFit.cover,
                          cacheWidth: 900,
                          errorBuilder: (_, _, _) =>
                              Container(color: GnPalette.ink2),
                        ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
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
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.categoryLabel.toUpperCase(),
                        style: context.tt.labelSmall?.copyWith(
                          color: Colors.white70,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.title,
                        style: context.tt.titleMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      if (item.summary.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.summary,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodyMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                      if (item.minutes > 0) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${item.minutes} min de lecture',
                          style: context.tt.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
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

class _CatChip extends StatelessWidget {
  const _CatChip(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      labelStyle: context.tt.labelMedium?.copyWith(
        color: selected
            ? Theme.of(context).chipTheme.secondaryLabelStyle?.color
            : null,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _EduCard extends StatelessWidget {
  const _EduCard(this.item, {required this.onTap});
  final EduSummary item;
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
              '${item.title}. ${item.categoryLabel}. ${item.minutes} minutes de lecture.',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.imageUrl.isNotEmpty)
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      item.imageUrl,
                      fit: BoxFit.cover,
                      cacheWidth: 900,
                      errorBuilder: (_, _, _) =>
                          Container(color: context.gn.chip),
                      loadingBuilder: (c, child, p) =>
                          p == null ? child : Container(color: context.gn.chip),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.categoryLabel.toUpperCase(),
                        style: context.tt.labelSmall?.copyWith(
                          color: context.cs.primary,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(item.title, style: context.tt.titleMedium),
                      if (item.summary.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.summary,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodyMedium,
                        ),
                      ],
                      if (item.minutes > 0) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${item.minutes} min de lecture',
                          style: context.tt.bodySmall,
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
