import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/content.dart';
import '../../core/ui/widgets.dart';
import 'education_screen.dart';

/// Texte avec `**gras**` simple.
List<InlineSpan> boldSpans(String text, TextStyle? base) {
  final out = <InlineSpan>[];
  final parts = text.split('**');
  for (var i = 0; i < parts.length; i++) {
    if (parts[i].isEmpty) continue;
    out.add(
      TextSpan(
        text: parts[i],
        style: i.isOdd ? base?.copyWith(fontWeight: FontWeight.w800) : base,
      ),
    );
  }
  return out;
}

class EducationDetailScreen extends ConsumerWidget {
  const EducationDetailScreen({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(educationDetailProvider(slug));
    return Scaffold(
      appBar: AppBar(title: const Text('Fiche éducative')),
      body: SafeArea(
        child: d.when(
          loading: () => const LoadingBox(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(educationDetailProvider(slug)),
          ),
          data: (x) => EduArticle(detail: x),
        ),
      ),
    );
  }
}

/// Corps d'une fiche : titre, rubriques, listes, étapes, citations, encadrés.
class EduArticle extends StatelessWidget {
  const EduArticle({super.key, required this.detail});
  final EduDetail detail;

  @override
  Widget build(BuildContext context) {
    final blocks = parseEduBody(detail.bodySource);
    final body = context.tt.bodyLarge!.copyWith(height: 1.6);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
      children: [
        if (detail.imageUrl.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  detail.imageUrl,
                  fit: BoxFit.cover,
                  semanticLabel: 'Illustration de la fiche',
                  errorBuilder: (_, _, _) => Container(color: context.gn.chip),
                ),
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            GnTag(detail.categoryLabel, upper: true),
            if (detail.minutes > 0) GnTag('${detail.minutes} min de lecture'),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(detail.title, style: context.tt.headlineMedium),
        ),
        if (detail.summary.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            detail.summary,
            style: body.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
        const SizedBox(height: 14),
        for (final b in blocks) _block(context, b, body),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.gn.bg2,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.gn.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Besoin d’en parler ?', style: context.tt.titleSmall),
              const SizedBox(height: 4),
              Text(
                'Créez une alerte, sans compte si vous le souhaitez : l’équipe GANXÔ vous écoute et vous oriente.',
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
    );
  }

  Widget _block(BuildContext context, EduBlock b, TextStyle body) {
    switch (b) {
      case EduHeading(:final text):
        return Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 6),
          child: Semantics(
            header: true,
            child: Text(text, style: context.tt.titleLarge),
          ),
        );
      case EduParagraph(:final text):
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text.rich(TextSpan(children: boldSpans(text, body))),
        );
      case EduBullets(:final items):
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final i in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          top: 9,
                          right: 10,
                          left: 4,
                        ),
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: context.cs.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text.rich(
                          TextSpan(children: boldSpans(i, body)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      case EduSteps(:final items):
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var n = 0; n < items.length; n++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        margin: const EdgeInsets.only(right: 10, top: 2),
                        decoration: BoxDecoration(
                          color: context.cs.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${n + 1}',
                          style: TextStyle(
                            color: context.cs.onPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text.rich(
                          TextSpan(children: boldSpans(items[n], body)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      case EduQuote(:final text):
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: context.cs.primary, width: 4),
            ),
          ),
          child: Text.rich(
            TextSpan(
              children: boldSpans(
                text,
                body.copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          ),
        );
      case EduCallout(:final text):
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.gn.chip,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: context.cs.primary.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: context.cs.primary,
                semanticLabel: 'À retenir',
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(TextSpan(children: boldSpans(text, body))),
              ),
            ],
          ),
        );
    }
  }
}
