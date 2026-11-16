import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:ganho_forum/core/models/bubble.dart';
import 'package:ganho_forum/core/models/content.dart';

void main() {
  group('lecture des bulles', () {
    test('champs valides', () {
      final b = Bubble.tryParse({
        'type': 'ressent',
        'text': 'J’ai peur.',
        'color': 'violet',
        'emotion': 'peur',
        'x': 30.5,
        'y': '60',
        'tail': 'br',
        'who': 'Amina',
      })!;
      expect(b.type, BubbleType.ressent);
      expect(b.color, BubbleColor.violet);
      expect(b.emotionLabel, 'Peur');
      expect(b.x, 30.5);
      expect(b.y, 60);
      expect(b.tail, BubbleTail.br);
      expect(b.who, 'Amina');
    });

    test('valeurs hors plage ou inconnues ramenées comme sur le serveur', () {
      final b = Bubble.tryParse({
        'text': 'Salut',
        'type': 'crier',
        'color': 'rose',
        'x': -20,
        'y': 400,
        'tail': 'z',
      })!;
      expect(b.type, BubbleType.dit);
      expect(b.color, BubbleColor.vert);
      expect(b.x, 5);
      expect(b.y, 95);
      expect(b.tail, BubbleTail.b);
    });

    test('texte vide ignoré, 140 caractères, 6 bulles, émotion réservée à « ressent »',
        () {
      expect(Bubble.tryParse({'text': '   '}), isNull);
      expect(Bubble.tryParse('pas une bulle'), isNull);
      expect(Bubble.tryParse({'text': 'a' * 300})!.text.length, 140);
      expect(
        Bubble.tryParse({'text': 'x', 'type': 'dit', 'emotion': 'peur'})!.emotion,
        '',
      );
      final list = Bubble.parseList([
        for (var i = 0; i < 9; i++) {'text': 'b$i'}
      ]);
      expect(list.length, 6);
      expect(Bubble.parseList(null), isEmpty);
    });

    test('une case de l’API est lue avec ses bulles', () {
      final c = ComicDetail.fromJson({
        'slug': 'x',
        'title': 'T',
        'panels': [
          {
            'number': 1,
            'image_url': '/upload/edu/a.webp',
            'alt': 'Case 1.',
            'bubbles': [
              {
                'type': 'dit',
                'text': 'Bonjour',
                'color': 'vert',
                'x': 20,
                'y': 20,
                'tail': 'b'
              },
            ],
          },
        ],
      });
      expect(c.hasBubbles, isTrue);
      expect(c.panels.single.imageUrl, startsWith('https://'));
      expect(c.panels.single.bubbles.single.text, 'Bonjour');
    });
  });

  group('mise en page', () {
    const stage = Size(360, 270);
    Bubble at(double x, double y) => Bubble(
          type: BubbleType.dit,
          text: 'Texte',
          color: BubbleColor.vert,
          x: x,
          y: y,
        );

    test('une bulle en bord de cadre est ramenée à l’intérieur', () {
      final r = BubbleLayout.compute([at(5, 5)], const [Size(120, 50)], stage);
      expect(r.stacked, isFalse);
      final rect = r.placements.single.rect;
      expect(rect.left, greaterThanOrEqualTo(BubbleLayout.margin));
      expect(rect.top, greaterThanOrEqualTo(BubbleLayout.margin));
      final r2 = BubbleLayout.compute([at(95, 95)], const [Size(120, 50)], stage);
      final b = r2.placements.single.rect;
      expect(b.right, lessThanOrEqualTo(stage.width - BubbleLayout.margin));
      expect(b.bottom, lessThanOrEqualTo(stage.height - BubbleLayout.margin));
    });

    test('des bulles superposées sont écartées', () {
      final r = BubbleLayout.compute(
        [at(50, 40), at(50, 42)],
        const [Size(120, 40), Size(120, 40)],
        stage,
      );
      expect(r.stacked, isFalse);
      expect(r.placements[0].rect.overlaps(r.placements[1].rect), isFalse);
    });

    test('repli en pile quand les bulles couvrent plus de 30 % de l’image', () {
      final r = BubbleLayout.compute(
        [at(25, 25), at(75, 25), at(25, 75), at(75, 75)],
        const [Size(170, 90), Size(170, 90), Size(170, 90), Size(170, 90)],
        stage,
      );
      expect(r.stacked, isTrue);
    });

    test('repli en pile si une bulle est plus grande que le cadre', () {
      final r = BubbleLayout.compute([at(50, 50)], const [Size(400, 40)], stage);
      expect(r.stacked, isTrue);
    });

    test('aucune bulle : rien à placer', () {
      final r = BubbleLayout.compute(const [], const [], stage);
      expect(r.stacked, isFalse);
      expect(r.placements, isEmpty);
    });
  });

  group('corps de fiche', () {
    test('texte structuré', () {
      final b = parseEduBody(
        'Intro **claire**.\n\n## Quoi faire\n- Garder des preuves\n- Parler\n\n'
        '1. Bloquer\n2. Signaler\n\n> Ce n’est pas votre faute\n!! À retenir',
      );
      expect(b[0], isA<EduParagraph>());
      expect((b[1] as EduHeading).text, 'Quoi faire');
      expect((b[2] as EduBullets).items.length, 2);
      expect((b[3] as EduSteps).items, ['Bloquer', 'Signaler']);
      expect(b[4], isA<EduQuote>());
      expect((b[5] as EduCallout).text, 'À retenir');
    });
  });
}
