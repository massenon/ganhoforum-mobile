import '../config.dart';
import 'bubble.dart';

String _str(Object? v) => v == null ? '' : '$v';
int _int(Object? v, [int d = 0]) =>
    v is num ? v.toInt() : (int.tryParse('$v') ?? d);

class EduSummary {
  const EduSummary({
    required this.slug,
    required this.title,
    required this.summary,
    required this.category,
    required this.categoryLabel,
    required this.imageUrl,
    required this.minutes,
    required this.pinned,
    this.featured = false,
  });

  final String slug;
  final String title;
  final String summary;
  final String category;
  final String categoryLabel;
  final String imageUrl;
  final int minutes;
  final bool pinned;

  /// « À la une » (fiche épinglée dans l'admin).
  final bool featured;

  factory EduSummary.fromJson(Map<String, dynamic> j) => EduSummary(
    slug: _str(j['slug']),
    title: _str(j['title']),
    summary: _str(j['summary']),
    category: _str(j['category']),
    categoryLabel: _str(j['category_label']),
    imageUrl: AppConfig.resolveUrl(_str(j['image_url'])),
    minutes: _int(j['minutes']),
    pinned: j['pinned'] == true,
    featured: j['featured'] == true || j['pinned'] == true,
  );
}

class EduDetail {
  const EduDetail({
    required this.slug,
    required this.title,
    required this.summary,
    required this.categoryLabel,
    required this.imageUrl,
    required this.minutes,
    required this.bodySource,
  });

  final String slug;
  final String title;
  final String summary;
  final String categoryLabel;
  final String imageUrl;
  final int minutes;

  /// Texte structuré : `##` intertitre, `-` liste, `1.` étapes, `>` citation,
  /// `!!` encadré, `**gras**`.
  final String bodySource;

  factory EduDetail.fromJson(Map<String, dynamic> j) => EduDetail(
    slug: _str(j['slug']),
    title: _str(j['title']),
    summary: _str(j['summary']),
    categoryLabel: _str(j['category_label']),
    imageUrl: AppConfig.resolveUrl(_str(j['image_url'])),
    minutes: _int(j['minutes']),
    bodySource: _str(j['body_source']),
  );
}

class EduList {
  const EduList(this.items, this.categories, {this.featuredCount = 0});
  final List<EduSummary> items;
  final int featuredCount;

  /// clé -> libellé
  final Map<String, String> categories;
}

/// Bloc d'un corps de fiche (texte structuré).
sealed class EduBlock {
  const EduBlock();
}

class EduHeading extends EduBlock {
  const EduHeading(this.text);
  final String text;
}

class EduParagraph extends EduBlock {
  const EduParagraph(this.text);
  final String text;
}

class EduBullets extends EduBlock {
  const EduBullets(this.items);
  final List<String> items;
}

class EduSteps extends EduBlock {
  const EduSteps(this.items);
  final List<String> items;
}

class EduQuote extends EduBlock {
  const EduQuote(this.text);
  final String text;
}

class EduCallout extends EduBlock {
  const EduCallout(this.text);
  final String text;
}

/// Analyse le texte structuré d'une fiche (testable).
List<EduBlock> parseEduBody(String source) {
  final blocks = <EduBlock>[];
  final para = <String>[];
  List<String>? bullets;
  List<String>? steps;

  void flush() {
    if (para.isNotEmpty) {
      blocks.add(EduParagraph(para.join(' ')));
      para.clear();
    }
    if (bullets != null) {
      blocks.add(EduBullets(bullets!));
      bullets = null;
    }
    if (steps != null) {
      blocks.add(EduSteps(steps!));
      steps = null;
    }
  }

  for (final raw in source.replaceAll('\r', '').split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) {
      flush();
      continue;
    }
    if (line.startsWith('## ')) {
      flush();
      blocks.add(EduHeading(line.substring(3).trim()));
    } else if (line.startsWith('- ')) {
      if (bullets == null) flush();
      (bullets ??= []).add(line.substring(2).trim());
    } else if (RegExp(r'^\d+\.\s').hasMatch(line)) {
      if (steps == null) flush();
      (steps ??= []).add(line.replaceFirst(RegExp(r'^\d+\.\s+'), ''));
    } else if (line.startsWith('> ')) {
      flush();
      blocks.add(EduQuote(line.substring(2).trim()));
    } else if (line.startsWith('!!')) {
      flush();
      blocks.add(EduCallout(line.substring(2).trim()));
    } else {
      if (bullets != null || steps != null) flush();
      para.add(line);
    }
  }
  flush();
  return blocks;
}

class ComicSummary {
  const ComicSummary({
    required this.slug,
    required this.title,
    required this.summary,
    required this.categoryLabel,
    required this.coverUrl,
    required this.panelCount,
    required this.hasBubbles,
    this.featured = false,
  });

  final bool featured;
  final String slug;
  final String title;
  final String summary;
  final String categoryLabel;
  final String coverUrl;
  final int panelCount;
  final bool hasBubbles;

  factory ComicSummary.fromJson(Map<String, dynamic> j) => ComicSummary(
    slug: _str(j['slug']),
    title: _str(j['title']),
    summary: _str(j['summary']),
    categoryLabel: _str(j['category_label']),
    coverUrl: AppConfig.resolveUrl(_str(j['cover_url'])),
    panelCount: _int(j['panel_count']),
    hasBubbles: j['has_bubbles'] == true,
    featured: j['featured'] == true || j['pinned'] == true,
  );
}

class ComicPanel {
  const ComicPanel({
    required this.number,
    required this.imageUrl,
    required this.alt,
    required this.caption,
    required this.dialogue,
    required this.bubbles,
  });

  final int number;
  final String imageUrl;
  final String alt;
  final String caption;
  final String dialogue;
  final List<Bubble> bubbles;

  factory ComicPanel.fromJson(Map<String, dynamic> j) => ComicPanel(
    number: _int(j['number'], 1),
    imageUrl: AppConfig.resolveUrl(_str(j['image_url'])),
    alt: _str(j['alt']),
    caption: _str(j['caption']),
    dialogue: _str(j['dialogue']),
    bubbles: Bubble.parseList(j['bubbles']),
  );
}

class ComicDetail {
  const ComicDetail({
    required this.slug,
    required this.title,
    required this.summary,
    required this.categoryLabel,
    required this.panels,
  });

  final String slug;
  final String title;
  final String summary;
  final String categoryLabel;
  final List<ComicPanel> panels;

  bool get hasBubbles => panels.any((p) => p.bubbles.isNotEmpty);

  factory ComicDetail.fromJson(Map<String, dynamic> j) => ComicDetail(
    slug: _str(j['slug']),
    title: _str(j['title']),
    summary: _str(j['summary']),
    categoryLabel: _str(j['category_label']),
    panels: j['panels'] is List
        ? [
            for (final p in j['panels'] as List)
              if (p is Map) ComicPanel.fromJson(Map<String, dynamic>.from(p)),
          ]
        : const [],
  );
}
