import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/models/bubble.dart';

/// Couleurs d'une bulle : (bordure, fond) selon le thème.
class BubbleTone {
  const BubbleTone(this.border, this.tint);
  final Color border;
  final Color tint;

  static BubbleTone of(BubbleColor c, bool dark) {
    if (dark) {
      switch (c) {
        case BubbleColor.vert:
          return const BubbleTone(Color(0xFF58D68D), Color(0xFF12302A));
        case BubbleColor.jaune:
          return const BubbleTone(Color(0xFFFFBE05), Color(0xFF3A2F12));
        case BubbleColor.orange:
          return const BubbleTone(Color(0xFFFF9A5C), Color(0xFF3B2012));
        case BubbleColor.rouge:
          return const BubbleTone(Color(0xFFFF6B5C), Color(0xFF3D1511));
        case BubbleColor.bleu:
          return const BubbleTone(Color(0xFF8FA2FF), Color(0xFF12254A));
        case BubbleColor.violet:
          return const BubbleTone(Color(0xFFB79CFF), Color(0xFF2A1B52));
      }
    }
    switch (c) {
      case BubbleColor.vert:
        return const BubbleTone(Color(0xFF17703A), Color(0xFFE4F6EE));
      case BubbleColor.jaune:
        return const BubbleTone(Color(0xFF9A5B00), Color(0xFFFFF1CC));
      case BubbleColor.orange:
        return const BubbleTone(Color(0xFFC2410C), Color(0xFFFFE8DC));
      case BubbleColor.rouge:
        return const BubbleTone(Color(0xFFC8200E), Color(0xFFFDE7E3));
      case BubbleColor.bleu:
        return const BubbleTone(Color(0xFF0A66E8), Color(0xFFE3EEFF));
      case BubbleColor.violet:
        return const BubbleTone(Color(0xFF5B2BB8), Color(0xFFEEE8FB));
    }
  }
}

IconData bubbleIcon(BubbleType t) {
  switch (t) {
    case BubbleType.dit:
      return Icons.chat_bubble_rounded;
    case BubbleType.pense:
      return Icons.cloud_rounded;
    case BubbleType.ressent:
      return Icons.bolt_rounded;
  }
}

const double _borderW = 2.5;
const double _padL = 10;
const double _padR = 28;
const double _padT = 6;
const double _padB = 7;
const double _fontSize = 14;

TextStyle _textStyle(Color ink) =>
    TextStyle(fontSize: _fontSize, height: 1.3, color: ink);
TextStyle _whoStyle(Color ink) => TextStyle(
  fontSize: _fontSize,
  height: 1.3,
  fontWeight: FontWeight.w700,
  color: ink,
);
TextStyle _headStyle(Color ink) => TextStyle(
  fontFamily: 'Montserrat',
  fontSize: 12.5,
  height: 1.2,
  fontWeight: FontWeight.w800,
  letterSpacing: 0.3,
  color: ink,
);

/// Mesure la taille d'une bulle (même mise en page que [BubbleBody]).
Size measureBubble(Bubble b, double maxWidth, TextScaler scaler) {
  final ressent = b.type == BubbleType.ressent;
  final pad = ressent ? 3.0 : _borderW;
  final inner = max(40.0, maxWidth - 2 * pad - _padL - _padR);
  var w = 0.0;
  var h = 0.0;
  Size layout(String t, TextStyle s) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: s),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: inner);
    final r = Size(tp.width, tp.height);
    tp.dispose();
    return r;
  }

  if (ressent && b.emotionLabel.isNotEmpty) {
    final s = layout(b.emotionLabel.toUpperCase(), _headStyle(Colors.black));
    w = max(w, s.width + 4);
    h += s.height + 2;
  }
  if (b.who.isNotEmpty) {
    final s = layout(b.who, _whoStyle(Colors.black));
    w = max(w, s.width);
    h += s.height;
  }
  final s = layout(b.text, _textStyle(Colors.black));
  w = max(w, s.width);
  h += s.height;
  return Size(
    min(maxWidth, w + _padL + _padR + 2 * pad + 6),
    h + _padT + _padB + 2 * pad + 1,
  );
}

/// Une bulle de conversation : forme, couleur ET pictogramme (la couleur
/// n'est jamais seule). [fill] = occupe toute la largeur (affichage en pile).
class BubbleBody extends StatelessWidget {
  const BubbleBody({
    super.key,
    required this.bubble,
    this.size,
    this.showTail = true,
  });
  final Bubble bubble;

  /// Taille imposée (mise en page sur l'image) ; sinon largeur disponible.
  final Size? size;
  final bool showTail;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tone = BubbleTone.of(bubble.color, dark);
    final ink = dark ? const Color(0xFFF2EFFA) : const Color(0xFF0B0B14);
    final ressent = bubble.type == BubbleType.ressent;
    final pad = ressent ? 3.0 : _borderW;

    final content = Padding(
      padding: EdgeInsets.fromLTRB(
        pad + _padL,
        pad + _padT,
        pad + _padR,
        pad + _padB,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ressent && bubble.emotionLabel.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                bubble.emotionLabel.toUpperCase(),
                style: _headStyle(ink),
              ),
            ),
          if (bubble.who.isNotEmpty) Text(bubble.who, style: _whoStyle(ink)),
          Text(bubble.text, style: _textStyle(ink)),
        ],
      ),
    );

    final box = CustomPaint(
      painter: _BubblePainter(bubble, tone, showTail),
      child: Stack(
        children: [
          content,
          Positioned(
            top: pad + 5,
            right: pad + 6,
            child: Icon(bubbleIcon(bubble.type), size: 16, color: tone.border),
          ),
        ],
      ),
    );
    // Largeur imposée seulement : la hauteur reste celle du contenu, pour ne
    // jamais rogner le texte même si la mesure diffère de quelques pixels.
    if (size != null) return SizedBox(width: size!.width, child: box);
    return box;
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter(this.b, this.tone, this.showTail);
  final Bubble b;
  final BubbleTone tone;
  final bool showTail;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final fill = Paint()..color = tone.tint;
    final line = Paint()
      ..color = tone.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = _borderW
      ..strokeJoin = StrokeJoin.round;

    if (b.type == BubbleType.ressent) {
      // Octogone : cadre plein couleur, intérieur teinté.
      Path oct(Rect r, double c) => Path()
        ..moveTo(r.left + c, r.top)
        ..lineTo(r.right - c, r.top)
        ..lineTo(r.right, r.top + c)
        ..lineTo(r.right, r.bottom - c)
        ..lineTo(r.right - c, r.bottom)
        ..lineTo(r.left + c, r.bottom)
        ..lineTo(r.left, r.bottom - c)
        ..lineTo(r.left, r.top + c)
        ..close();
      canvas.drawPath(oct(rect, 11), Paint()..color = tone.border);
      canvas.drawPath(oct(rect.deflate(3), 9), fill);
      return;
    }

    final r = RRect.fromRectAndRadius(
      rect.deflate(_borderW / 2),
      Radius.circular(b.type == BubbleType.pense ? 24 : 18),
    );
    canvas.drawRRect(r, fill);
    if (showTail) _tail(canvas, rect, fill, line);
    if (b.type == BubbleType.pense) {
      _dashed(canvas, Path()..addRRect(r), line);
    } else {
      canvas.drawRRect(r, line);
    }
    if (showTail && b.type == BubbleType.dit) {
      // Masque la bordure à la base de la queue.
      final p = _tailPoints(rect);
      canvas.drawLine(
        p.$1,
        p.$2,
        Paint()
          ..color = tone.tint
          ..strokeWidth = _borderW + 1.5,
      );
    }
  }

  /// (base 1, base 2, pointe)
  (Offset, Offset, Offset) _tailPoints(Rect r) {
    const half = 8.0;
    const len = 9.0;
    final fx = switch (b.tail) {
      BubbleTail.bl || BubbleTail.tl => 0.22,
      BubbleTail.br || BubbleTail.tr => 0.78,
      _ => 0.5,
    };
    if (b.tail == BubbleTail.l || b.tail == BubbleTail.r) {
      final left = b.tail == BubbleTail.l;
      final x = left ? r.left + _borderW / 2 : r.right - _borderW / 2;
      final cy = r.center.dy;
      return (
        Offset(x, cy - half),
        Offset(x, cy + half),
        Offset(left ? r.left - len : r.right + len, cy),
      );
    }
    final top = b.tail.isTop;
    final y = top ? r.top + _borderW / 2 : r.bottom - _borderW / 2;
    final cx = r.left + r.width * fx;
    return (
      Offset(cx - half, y),
      Offset(cx + half, y),
      Offset(cx, top ? r.top - len : r.bottom + len),
    );
  }

  void _tail(Canvas canvas, Rect rect, Paint fill, Paint line) {
    if (b.type == BubbleType.pense) {
      // Pensée : deux petites bulles qui descendent vers le personnage.
      final p = _tailPoints(rect);
      final base = Offset((p.$1.dx + p.$2.dx) / 2, (p.$1.dy + p.$2.dy) / 2);
      final dir = (p.$3 - base);
      for (final (t, rad) in [(0.35, 5.0), (0.85, 3.2)]) {
        final c = base + dir * t;
        canvas.drawCircle(c, rad, fill);
        canvas.drawCircle(c, rad, line..strokeWidth = 2);
      }
      line.strokeWidth = _borderW;
      return;
    }
    final p = _tailPoints(rect);
    final path = Path()
      ..moveTo(p.$1.dx, p.$1.dy)
      ..lineTo(p.$3.dx, p.$3.dy)
      ..lineTo(p.$2.dx, p.$2.dy)
      ..close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, line);
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, min(d + 7, m.length)), paint);
        d += 12;
      }
    }
  }

  @override
  bool shouldRepaint(_BubblePainter o) =>
      o.b != b || o.tone != tone || o.showTail != showTail;
}

/// Une case : image + bulles positionnées en % ; repli en pile sous l'image
/// quand les bulles couvriraient trop l'illustration (cas du téléphone).
class ComicStage extends StatelessWidget {
  const ComicStage({
    super.key,
    required this.imageUrl,
    required this.alt,
    required this.bubbles,
    required this.visible,
    this.aspect = 4 / 3,
  });

  final String imageUrl;
  final String alt;
  final List<Bubble> bubbles;

  /// Bulles à montrer (couches choisies, étape du « pas à pas »).
  final bool Function(Bubble) visible;
  final double aspect;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final stage = Size(c.maxWidth, c.maxWidth / aspect);
        final maxW = BubbleLayout.maxBubbleWidth(stage.width);
        final sizes = [for (final b in bubbles) measureBubble(b, maxW, scaler)];
        final layout = BubbleLayout.compute(bubbles, sizes, stage);
        final shown = bubbles.where(visible).toList();

        final image = Semantics(
          image: true,
          label: alt.isEmpty ? 'Illustration de la bande dessinée' : alt,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: stage.width,
              height: stage.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Container(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          size: 40,
                        ),
                      ),
                      loadingBuilder: (c, child, p) => p == null
                          ? child
                          : Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                            ),
                    ),
                  ),
                  if (!layout.stacked)
                    for (final pl in layout.placements)
                      if (visible(pl.bubble))
                        Positioned(
                          left: pl.rect.left,
                          top: pl.rect.top,
                          width: pl.rect.width,
                          child: ExcludeSemantics(
                            child: BubbleBody(
                              bubble: pl.bubble,
                              size: pl.rect.size,
                            ),
                          ),
                        ),
                ],
              ),
            ),
          ),
        );

        if (!layout.stacked || shown.isEmpty) return image;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            image,
            const SizedBox(height: 10),
            ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final b in shown)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: stage.width * 0.94,
                          ),
                          child: _StackedBubble(b, scaler),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StackedBubble extends StatelessWidget {
  const _StackedBubble(this.b, this.scaler);
  final Bubble b;
  final TextScaler scaler;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = measureBubble(b, c.maxWidth, scaler);
        return BubbleBody(
          bubble: b,
          size: Size(min(c.maxWidth, max(size.width, 140)), size.height),
          showTail: false,
        );
      },
    );
  }
}
