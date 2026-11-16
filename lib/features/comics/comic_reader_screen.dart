import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/bubble.dart';
import '../../core/models/content.dart';
import '../../core/ui/widgets.dart';
import 'bubble_widgets.dart';
import 'comics_screen.dart';

class ComicReaderScreen extends ConsumerWidget {
  const ComicReaderScreen({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(comicDetailProvider(slug));
    return Scaffold(
      appBar: AppBar(title: const Text('Bande dessinée')),
      body: SafeArea(
        child: d.when(
          loading: () => const LoadingBox(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(comicDetailProvider(slug)),
          ),
          data: (c) => ComicReader(comic: c),
        ),
      ),
    );
  }
}

const _order = [BubbleType.dit, BubbleType.pense, BubbleType.ressent];
const _revealLabels = [
  'Montrer ce qu’on dit',
  'Montrer ce qu’on pense',
  'Montrer ce qu’on ressent',
];

/// Lecteur : case par case ou défilement, couches dit / pense / ressent,
/// « révéler pas à pas », légende des couleurs.
class ComicReader extends StatefulWidget {
  const ComicReader({super.key, required this.comic});
  final ComicDetail comic;
  @override
  State<ComicReader> createState() => _ComicReaderState();
}

class _ComicReaderState extends State<ComicReader> {
  bool _stepMode = true; // case par case
  int _i = 0;
  final Set<BubbleType> _layers = {...BubbleType.values};
  bool _reveal = false;
  int _revealN = 3;

  bool _visible(Bubble b) {
    if (!_layers.contains(b.type)) return false;
    if (_reveal && _order.indexOf(b.type) >= _revealN) return false;
    return true;
  }

  void _announce(String t) => SemanticsService.sendAnnouncement(
    View.of(context),
    t,
    Directionality.of(context),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.comic;
    final n = c.panels.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            GnTag(c.categoryLabel, upper: true),
            if (c.hasBubbles)
              GnTag(
                'Avec bulles de conversation',
                upper: true,
                bg: GnPalette.yellow,
                color: GnPalette.ink,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(c.title, style: context.tt.headlineMedium),
        ),
        if (c.summary.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(c.summary, style: context.tt.bodyLarge),
        ],
        const SizedBox(height: 14),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Case par case')),
            ButtonSegment(value: false, label: Text('Défilement')),
          ],
          selected: {_stepMode},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _stepMode = s.first),
        ),
        if (c.hasBubbles) ...[
          const SizedBox(height: 12),
          Semantics(
            container: true,
            label: 'Choisir ce qui est affiché dans les cases',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in BubbleType.values)
                  FilterChip(
                    label: Text(
                      t.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _layers.contains(t)
                            ? (Theme.of(context).brightness == Brightness.dark
                                  ? GnPalette.ink
                                  : Colors.white)
                            : context.cs.onSurface,
                      ),
                    ),
                    avatar: Icon(
                      bubbleIcon(t),
                      size: 18,
                      color: _layers.contains(t)
                          ? (Theme.of(context).brightness == Brightness.dark
                                ? GnPalette.ink
                                : Colors.white)
                          : null,
                    ),
                    showCheckmark: false,
                    selected: _layers.contains(t),
                    onSelected: (v) =>
                        setState(() => v ? _layers.add(t) : _layers.remove(t)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Révéler pas à pas'),
                  subtitle: const Text(
                    'Ce qu’on dit, puis ce qu’on pense, puis ce qu’on ressent',
                  ),
                  value: _reveal,
                  onChanged: (v) => setState(() {
                    _reveal = v;
                    _revealN = v ? 1 : 3;
                    if (v) _announce('Étape 1 sur 3');
                  }),
                ),
              ),
            ],
          ),
          if (_reveal)
            Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _revealN < 3
                        ? 'Étape $_revealN sur 3'
                        : 'Toutes les bulles sont affichées',
                    style: context.tt.labelLarge,
                  ),
                  if (_revealN < 3)
                    FilledButton(
                      onPressed: () => setState(() {
                        _revealN++;
                        _announce(
                          _revealN < 3
                              ? 'Étape $_revealN sur 3'
                              : 'Toutes les bulles sont affichées',
                        );
                      }),
                      child: Text(_revealLabels[_revealN]),
                    ),
                ],
              ),
            ),
          _Legend(),
        ],
        const SizedBox(height: 12),
        if (n == 0)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Cette bande dessinée n’a pas encore de cases.'),
          )
        else if (_stepMode)
          ..._single(context, c, n)
        else
          for (final p in c.panels) ...[
            _Panel(panel: p, total: n, visible: _visible),
            const SizedBox(height: 22),
          ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.go('/alert'),
          icon: const Icon(Icons.campaign_outlined),
          label: const Text('Créer une alerte VBG'),
        ),
      ],
    );
  }

  List<Widget> _single(BuildContext context, ComicDetail c, int n) {
    final p = c.panels[_i.clamp(0, n - 1)];
    return [
      _Panel(panel: p, total: n, visible: _visible),
      const SizedBox(height: 12),
      Row(
        children: [
          OutlinedButton(
            onPressed: _i == 0 ? null : () => setState(() => _i--),
            child: const Text('Précédente'),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                'Case ${_i + 1} sur $n',
                textAlign: TextAlign.center,
                style: context.tt.labelLarge,
              ),
            ),
          ),
          FilledButton(
            onPressed: _i >= n - 1 ? null : () => setState(() => _i++),
            child: const Text('Suivante'),
          ),
        ],
      ),
    ];
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.panel,
    required this.total,
    required this.visible,
  });
  final ComicPanel panel;
  final int total;
  final bool Function(Bubble) visible;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ComicStage(
          imageUrl: panel.imageUrl,
          alt: panel.alt,
          bubbles: panel.bubbles,
          visible: visible,
        ),
        if (panel.caption.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            panel.caption,
            style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
        if (panel.dialogue.isNotEmpty && panel.bubbles.isEmpty) ...[
          const SizedBox(height: 4),
          Text(panel.dialogue, style: context.tt.bodyMedium),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(
          'Comprendre les codes couleur',
          style: context.tt.labelLarge,
        ),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chaque bulle a une forme, une couleur et un pictogramme : la couleur n’est jamais seule.',
            style: context.tt.bodyMedium,
          ),
          const SizedBox(height: 8),
          for (final (t, d) in [
            (
              BubbleType.dit,
              'Bulle ronde, trait plein : ce que la personne dit.',
            ),
            (
              BubbleType.pense,
              'Bulle en pointillés : ce qu’elle pense sans le dire.',
            ),
            (
              BubbleType.ressent,
              'Bulle à angles coupés : ce qu’elle ressent (l’émotion est nommée).',
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    bubbleIcon(t),
                    size: 20,
                    color: context.cs.primary,
                    semanticLabel: '',
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(d, style: context.tt.bodyMedium)),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final col in BubbleColor.values)
                Builder(
                  builder: (context) {
                    final tone = BubbleTone.of(
                      col,
                      Theme.of(context).brightness == Brightness.dark,
                    );
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tone.tint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: tone.border, width: 2),
                      ),
                      child: Text(
                        col.meaning,
                        style: context.tt.labelMedium?.copyWith(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFFF2EFFA)
                              : GnPalette.ink,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
