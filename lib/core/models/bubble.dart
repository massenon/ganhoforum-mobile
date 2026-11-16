import 'dart:math';
import 'dart:ui';

/// Types de bulles (technique « conversation en bandes dessinées »).
enum BubbleType {
  dit('Ce qu’on dit', 'dit'),
  pense('Ce qu’on pense', 'pense'),
  ressent('Ce qu’on ressent', 'ressent');

  const BubbleType(this.label, this.key);
  final String label;
  final String key;

  static BubbleType parse(Object? v) => BubbleType.values.firstWhere(
    (t) => t.key == v,
    orElse: () => BubbleType.dit,
  );
}

/// Couleurs sémantiques (jamais seules : forme + pictogramme + texte).
enum BubbleColor {
  vert('vert', 'Calme, bienveillant'),
  jaune('jaune', 'Prudence, incertitude'),
  orange('orange', 'Malaise'),
  rouge('rouge', 'Colère, danger'),
  bleu('bleu', 'Tristesse'),
  violet('violet', 'Peur, honte');

  const BubbleColor(this.key, this.meaning);
  final String key;
  final String meaning;

  static BubbleColor parse(Object? v) => BubbleColor.values.firstWhere(
    (c) => c.key == v,
    orElse: () => BubbleColor.vert,
  );
}

/// Côté de la queue de la bulle.
enum BubbleTail {
  b,
  bl,
  br,
  t,
  tl,
  tr,
  l,
  r;

  static BubbleTail parse(Object? v) => BubbleTail.values.firstWhere(
    (t) => t.name == v,
    orElse: () => BubbleTail.b,
  );

  bool get isTop => this == t || this == tl || this == tr;
  bool get isBottom => this == b || this == bl || this == br;
}

const Map<String, String> kEmotionLabels = {
  'calme': 'Calme',
  'confiance': 'Confiance',
  'prudence': 'Prudence',
  'doute': 'Doute',
  'malaise': 'Malaise',
  'colere': 'Colère',
  'danger': 'Danger',
  'tristesse': 'Tristesse',
  'peur': 'Peur',
  'honte': 'Honte',
};

/// Une bulle : position `x`, `y` en % de l'image (5 à 95).
class Bubble {
  const Bubble({
    required this.type,
    required this.text,
    required this.color,
    required this.x,
    required this.y,
    this.emotion = '',
    this.tail = BubbleTail.b,
    this.who = '',
  });

  static const int maxPerPanel = 6;
  static const int maxText = 140;

  final BubbleType type;
  final String text;
  final BubbleColor color;
  final String emotion;
  final double x;
  final double y;
  final BubbleTail tail;
  final String who;

  /// Libellé de l'émotion (bulles « ressent »).
  String get emotionLabel =>
      kEmotionLabels[emotion] ?? (type == BubbleType.ressent ? 'Ressent' : '');

  /// Lecture indulgente (comme le serveur) : valeurs hors plage ramenées,
  /// bulles vides ignorées, 6 bulles au maximum.
  static Bubble? tryParse(Object? j) {
    if (j is! Map) return null;
    final raw = '${j['text'] ?? ''}'.trim();
    if (raw.isEmpty) return null;
    final text = raw.length > maxText ? raw.substring(0, maxText) : raw;
    double num_(Object? v, double fallback) {
      final d = v is num ? v.toDouble() : double.tryParse('$v');
      if (d == null || d.isNaN) return fallback;
      return d.clamp(5.0, 95.0);
    }

    final type = BubbleType.parse(j['type']);
    return Bubble(
      type: type,
      text: text,
      color: BubbleColor.parse(j['color']),
      emotion: type == BubbleType.ressent ? '${j['emotion'] ?? ''}' : '',
      x: num_(j['x'], 50),
      y: num_(j['y'], 20),
      tail: BubbleTail.parse(j['tail']),
      who: '${j['who'] ?? ''}'.trim(),
    );
  }

  static List<Bubble> parseList(Object? l) {
    if (l is! List) return const [];
    final out = <Bubble>[];
    for (final e in l) {
      final b = tryParse(e);
      if (b != null) out.add(b);
      if (out.length >= maxPerPanel) break;
    }
    return out;
  }
}

/// Position calculée d'une bulle dans l'image.
class BubblePlacement {
  const BubblePlacement(this.bubble, this.rect);
  final Bubble bubble;
  final Rect rect;
}

/// Résultat de la mise en page : soit des positions sur l'image, soit un repli
/// (pile sous l'illustration) quand les bulles couvriraient trop l'image.
class BubbleLayoutResult {
  const BubbleLayoutResult.overlay(this.placements) : stacked = false;
  const BubbleLayoutResult.stacked() : placements = const [], stacked = true;
  final List<BubblePlacement> placements;
  final bool stacked;
}

/// Mise en page pure (testable) : garde chaque bulle dans le cadre, écarte les
/// chevauchements, et bascule en pile si les bulles couvrent plus de 30 % de
/// l'image ou ne tiennent pas.
class BubbleLayout {
  const BubbleLayout._();

  static const double margin = 10;
  static const double maxCoverage = 0.30;

  /// [sizes] = taille mesurée de chaque bulle (même ordre que [bubbles]).
  static BubbleLayoutResult compute(
    List<Bubble> bubbles,
    List<Size> sizes,
    Size stage,
  ) {
    if (bubbles.isEmpty) return const BubbleLayoutResult.overlay([]);
    if (stage.width <= 0 || stage.height <= 0) {
      return const BubbleLayoutResult.stacked();
    }
    final area = stage.width * stage.height;
    var covered = 0.0;
    for (final s in sizes) {
      covered += s.width * s.height;
    }
    if (covered / area > maxCoverage) return const BubbleLayoutResult.stacked();

    final bounds = Rect.fromLTWH(
      margin,
      margin,
      stage.width - 2 * margin,
      stage.height - 2 * margin,
    );
    final rects = <Rect>[];
    for (var i = 0; i < bubbles.length; i++) {
      final s = sizes[i];
      if (s.width > bounds.width || s.height > bounds.height) {
        return const BubbleLayoutResult.stacked();
      }
      final c = Offset(
        stage.width * bubbles[i].x / 100,
        stage.height * bubbles[i].y / 100,
      );
      var r = Rect.fromCenter(center: c, width: s.width, height: s.height);
      r = _clamp(r, bounds);
      // Écarte les chevauchements : on pousse vers le bas, sinon vers le haut.
      for (var pass = 0; pass < 8; pass++) {
        Rect? hit;
        for (final o in rects) {
          if (r.inflate(2).overlaps(o)) {
            hit = o;
            break;
          }
        }
        if (hit == null) break;
        var moved = _clamp(r.shift(Offset(0, hit.bottom + 4 - r.top)), bounds);
        if (moved.inflate(2).overlaps(hit)) {
          moved = _clamp(r.shift(Offset(0, hit.top - 4 - r.bottom)), bounds);
        }
        if (moved == r) break;
        r = moved;
      }
      for (final o in rects) {
        if (r.inflate(1).overlaps(o)) return const BubbleLayoutResult.stacked();
      }
      rects.add(r);
    }
    return BubbleLayoutResult.overlay([
      for (var i = 0; i < bubbles.length; i++)
        BubblePlacement(bubbles[i], rects[i]),
    ]);
  }

  static Rect _clamp(Rect r, Rect b) {
    final dx = r.left < b.left
        ? b.left - r.left
        : (r.right > b.right ? b.right - r.right : 0.0);
    final dy = r.top < b.top
        ? b.top - r.top
        : (r.bottom > b.bottom ? b.bottom - r.bottom : 0.0);
    return r.shift(Offset(dx, dy));
  }

  /// Largeur maximale d'une bulle : 46 % de l'image, 260 px au plus.
  static double maxBubbleWidth(double stageWidth) =>
      min(stageWidth * 0.46, 260);
}
