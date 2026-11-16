import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:ganho_forum/app/app.dart';
import 'package:ganho_forum/app/theme.dart';
import 'package:ganho_forum/core/models/alert.dart';
import 'package:ganho_forum/core/models/bubble.dart';
import 'package:ganho_forum/core/models/content.dart';
import 'package:ganho_forum/core/network/api_exception.dart';
import 'package:ganho_forum/core/providers.dart';
import 'package:ganho_forum/core/repository.dart';
import 'package:ganho_forum/core/storage/key_value_store.dart';
import 'package:ganho_forum/features/alert/alert_controller.dart';
import 'package:ganho_forum/features/auth/login_screen.dart';
import 'package:ganho_forum/features/comics/bubble_widgets.dart';
import 'package:ganho_forum/features/comics/comic_reader_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

Widget host(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
      ...overrides,
    ],
    child: MaterialApp(
      theme: buildTheme(Brightness.light),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(body: child),
    ),
  );
}

Bubble bubble(String text, BubbleType t, double x, double y,
        {BubbleColor c = BubbleColor.vert}) =>
    Bubble(type: t, text: text, color: c, x: x, y: y, who: 'Amina');

/// Dépôt factice pour la conversation d'alerte.
class FakeRepo extends ForumRepository {
  FakeRepo(this.onCreate) : super(Harness((o) async => jsonBody(200, {})).client);
  final Future<String> Function(Map<String, dynamic>, String) onCreate;
  final keys = <String>[];

  @override
  Future<String> createAlert(Map<String, dynamic> body,
      {required String idempotencyKey}) {
    keys.add(idempotencyKey);
    return onCreate(body, idempotencyKey);
  }
}

const cfg = AlertConfig(
  ok: true,
  categories: [AlertCategory(1, 'Harcèlement'), AlertCategory(8, 'Autre situation')],
);

void main() {
  testWidgets('connexion : champs, liens et invité', (tester) async {
    await tester.pumpWidget(host(const LoginScreen()));
    expect(find.text('Connexion au forum'), findsOneWidget);
    expect(find.text('Adresse e-mail ou nom d’utilisateur'), findsOneWidget);
    expect(find.text('Mot de passe'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Créer un compte'), findsOneWidget);
    expect(find.text('Mot de passe oublié ?'), findsOneWidget);
    expect(find.text('Continuer sans compte'), findsOneWidget);
    expect(find.text('Créer une alerte VBG'), findsOneWidget);
    expect(find.textContaining('LGBTQIA'), findsNothing);

    // Validation locale : champs vides.
    await tester.ensureVisible(find.text('Se connecter'));
    await tester.tap(find.text('Se connecter'));
    await tester.pump();
    expect(find.text('Saisissez votre e-mail ou votre pseudo.'), findsOneWidget);
    expect(find.text('Saisissez votre mot de passe.'), findsOneWidget);
  });

  testWidgets('bulles : superposées sur l’image quand il y a de la place',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(SingleChildScrollView(
      child: ComicStage(
        imageUrl: 'https://example.test/a.webp',
        alt: 'Case 1. Amina dit : Bonjour.',
        bubbles: [bubble('Bonjour', BubbleType.dit, 30, 30)],
        visible: (_) => true,
      ),
    )));
    await tester.pump();
    expect(find.text('Bonjour'), findsOneWidget);
    expect(find.byType(BubbleBody), findsOneWidget);
  });

  testWidgets('bulles : repli en pile sous l’image sur petit écran',
      (tester) async {
    tester.view.physicalSize = const Size(780, 1600); // 390 px logiques
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final many = [
      bubble('Pourquoi tu ne réponds pas à mes messages depuis ce matin ?',
          BubbleType.dit, 25, 20),
      bubble('Je ne sais plus quoi faire, je me sens observée en permanence.',
          BubbleType.pense, 70, 40),
      bubble('Ça me fait peur.', BubbleType.ressent, 30, 80,
          c: BubbleColor.violet),
    ];
    await tester.pumpWidget(host(SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ComicStage(
        imageUrl: 'https://example.test/a.webp',
        alt: 'Case 1.',
        bubbles: many,
        visible: (_) => true,
      ),
    )));
    await tester.pump();
    for (final b in many) {
      expect(find.text(b.text), findsOneWidget);
    }
  });

  testWidgets('lecteur de BD : couches Dit / Pense / Ressent', (tester) async {
    tester.view.physicalSize = const Size(780, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final comic = ComicDetail(
      slug: 'x',
      title: 'Quand les messages ne s’arrêtent plus',
      summary: '',
      categoryLabel: 'Harcèlement',
      panels: [
        ComicPanel(
          number: 1,
          imageUrl: 'https://example.test/a.webp',
          alt: 'Case 1.',
          caption: 'Le soir.',
          dialogue: '',
          bubbles: [
            bubble('Tu es là ?', BubbleType.dit, 30, 20),
            bubble('Encore lui…', BubbleType.pense, 70, 60),
          ],
        ),
      ],
    );
    await tester.pumpWidget(host(ComicReader(comic: comic)));
    await tester.pump();
    expect(find.text('AVEC BULLES DE CONVERSATION'), findsOneWidget);
    expect(find.text('Tu es là ?'), findsOneWidget);
    expect(find.text('Encore lui…'), findsOneWidget);

    await tester.tap(find.text('Ce qu’on pense'));
    await tester.pump();
    expect(find.text('Encore lui…'), findsNothing);
    expect(find.text('Tu es là ?'), findsOneWidget);

    await tester.tap(find.text('Ce qu’on pense'));
    await tester.pump();
    await tester.tap(find.text('Révéler pas à pas'));
    await tester.pump();
    expect(find.text('Tu es là ?'), findsOneWidget);
    expect(find.text('Encore lui…'), findsNothing);
    await tester.tap(find.text('Montrer ce qu’on pense'));
    await tester.pump();
    expect(find.text('Encore lui…'), findsOneWidget);
  });

  group('conversation d’alerte', () {
    ProviderContainer make(FakeRepo repo, MemoryKeyValueStore kv) {
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          keyValueStoreProvider.overrideWithValue(kv),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('parcours complet : catégorie, texte, anonyme, envoi', () async {
      final repo = FakeRepo((body, key) async => 'SPG-42');
      final c = make(repo, MemoryKeyValueStore());
      final ctl = c.read(alertChatProvider.notifier)..start(cfg);
      expect(c.read(alertChatProvider).step, AlertStep.category);
      ctl.pickCategory(cfg.categories.first);
      ctl.submitText('court');
      expect(c.read(alertChatProvider).step, AlertStep.description);
      ctl.submitText('Je reçois des messages menaçants chaque soir.');
      expect(c.read(alertChatProvider).step, AlertStep.contact);
      ctl.chooseContact('none');
      expect(c.read(alertChatProvider).step, AlertStep.confirm);
      await ctl.send();
      final s = c.read(alertChatProvider);
      expect(s.step, AlertStep.done);
      expect(s.ticket, 'SPG-42');
      expect(repo.keys.length, 1);
      expect(await c.read(pendingQueueProvider).all(), isEmpty);
    });

    test('e-mail invalide refusé puis accepté', () {
      final c = make(FakeRepo((b, k) async => 'X'), MemoryKeyValueStore());
      final ctl = c.read(alertChatProvider.notifier)..start(cfg);
      ctl.pickCategory(cfg.categories.first);
      ctl.submitText('Une description assez longue.');
      ctl.chooseContact('email');
      ctl.submitText('pas-un-email');
      expect(c.read(alertChatProvider).step, AlertStep.email);
      ctl.submitText('moi@exemple.org');
      expect(c.read(alertChatProvider).step, AlertStep.confirm);
      expect(ctl.buildBody()['email'], 'moi@exemple.org');
    });

    test('coupure réseau : alerte gardée, renvoi avec la MÊME clé', () async {
      var fail = true;
      final repo = FakeRepo((body, key) async {
        if (fail) throw ApiException(code: 'network', message: 'Pas de connexion.');
        return 'SPG-7';
      });
      final kv = MemoryKeyValueStore();
      final c = make(repo, kv);
      final ctl = c.read(alertChatProvider.notifier)..start(cfg);
      ctl.pickCategory(cfg.categories.first);
      ctl.submitText('Une description assez longue.');
      ctl.chooseContact('none');
      await ctl.send();
      expect(c.read(alertChatProvider).step, AlertStep.queued);
      expect((await c.read(pendingQueueProvider).all()).length, 1);

      fail = false;
      await ctl.send();
      expect(c.read(alertChatProvider).step, AlertStep.done);
      expect(repo.keys.length, 2);
      expect(repo.keys[0], repo.keys[1]);
      expect(await c.read(pendingQueueProvider).all(), isEmpty);
    });

    test('SOS : alerte préparée sans envoi automatique', () {
      final c = make(FakeRepo((b, k) async => 'X'), MemoryKeyValueStore());
      c.read(alertChatProvider.notifier).prepareSos(cfg);
      final s = c.read(alertChatProvider);
      expect(s.step, AlertStep.confirm);
      expect(s.sos, isTrue);
      expect(s.category!.name, 'Autre situation');
      expect(s.message, sosMessage);
    });
  });

  testWidgets('application : démarrage vers le carrousel d’accueil',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final sem = tester.ensureSemantics();
    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: [keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore())],
      child: const GanhoApp(),
    ));
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('Chargement de GANXÔ Forum')), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.text('Un espace sûr pour parler'), findsOneWidget);
    expect(find.text('Passer'), findsOneWidget);
    expect(find.text('Suivant'), findsOneWidget);
    // Sémantique de la diapositive.
    expect(find.bySemanticsLabel(RegExp('Diapositive 1 sur 4')), findsWidgets);
    // « Passer » mène à la connexion (aucun compte, aucun choix invité).
    await tester.tap(find.text('Passer'));
    await tester.pumpAndSettle();
    expect(find.text('Connexion au forum'), findsOneWidget);
    sem.dispose();
  });
}
