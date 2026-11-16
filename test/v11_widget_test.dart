import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:ganho_forum/app/theme.dart';
import 'package:ganho_forum/core/models/content.dart';
import 'package:ganho_forum/core/models/forum.dart';
import 'package:ganho_forum/core/models/report.dart';
import 'package:ganho_forum/core/network/api_exception.dart';
import 'package:ganho_forum/features/comics/comics_screen.dart';
import 'package:ganho_forum/features/education/education_screen.dart';
import 'package:ganho_forum/features/feed/feed_controller.dart';
import 'package:ganho_forum/features/feed/post_card.dart';
import 'package:ganho_forum/features/auth/login_screen.dart';
import 'package:ganho_forum/features/feed/feed_screen.dart';
import 'package:ganho_forum/features/notifications/notifications_screen.dart';
import 'package:ganho_forum/features/profile/profile_tabs.dart';
import 'package:ganho_forum/features/settings/delete_account_screen.dart';
import 'package:ganho_forum/features/stories/stories_bar.dart';
import 'package:ganho_forum/features/stories/story_viewer.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_forum.dart';

Widget app(Widget child, List<Override> overrides, {bool reduce = false, bool scroll = true}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: overrides,
    child: MaterialApp(
      theme: buildTheme(Brightness.light),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(disableAnimations: reduce),
        child: w!,
      ),
      home: scroll ? Scaffold(body: SingleChildScrollView(child: child)) : child,
    ),
  );
}

void phone(WidgetTester t, {double w = 400, double h = 1000}) {
  t.view.physicalSize = Size(w * 2, h * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

void main() {
  group('menu ⋯ et signalement', () {
    testWidgets('menu « ⋯ » sur la publication d’une autre personne : signaler, bloquer, lien',
        (t) async {
      phone(t);
      final repo = FakeForumRepo();
      await t.pumpWidget(app(PostCard(post: post(5)), baseOverrides(repo)));
      final more = find.byTooltip('Plus d’options pour la publication de Lumière');
      expect(more, findsOneWidget);
      expect(t.getSize(more).shortestSide, greaterThanOrEqualTo(48));
      await t.tap(more);
      await t.pumpAndSettle();
      expect(find.text('Signaler cette publication'), findsOneWidget);
      expect(find.text('Bloquer Lumière'), findsOneWidget);
      expect(find.text('Copier le lien'), findsOneWidget);
    });

    testWidgets('sa propre publication : aucune action de signalement ni de blocage',
        (t) async {
      phone(t);
      final repo = FakeForumRepo();
      await t.pumpWidget(app(
        PostCard(post: post(6, authorId: 1, mine: true)),
        baseOverrides(repo),
      ));
      await t.tap(find.byTooltip('Plus d’options pour la publication de Lumière'));
      await t.pumpAndSettle();
      expect(find.text('Signaler cette publication'), findsNothing);
      expect(find.textContaining('Bloquer'), findsNothing);
      expect(find.text('Copier le lien'), findsOneWidget);
    });

    testWidgets('sa propre publication non publique : pas même de menu', (t) async {
      phone(t);
      await t.pumpWidget(app(
        PostCard(post: post(6, authorId: 1, mine: true, url: null)),
        baseOverrides(FakeForumRepo()),
      ));
      expect(find.byTooltip('Plus d’options pour la publication de Lumière'), findsNothing);
      expect(find.text('Partager'), findsNothing);
    });

    testWidgets('partage : proposé seulement si url non nul', (t) async {
      phone(t);
      final repo = FakeForumRepo();
      await t.pumpWidget(app(PostCard(post: post(7)), baseOverrides(repo)));
      expect(find.bySemanticsLabel('Partager le lien de la publication'), findsOneWidget);
      await t.pumpWidget(app(
        PostCard(post: post(8, url: null)),
        baseOverrides(repo),
      ));
      await t.pump();
      expect(find.bySemanticsLabel('Partager le lien de la publication'), findsNothing);
    });

    testWidgets('feuille de signalement : 7 motifs, motif obligatoire, envoi, confirmation',
        (t) async {
      phone(t, h: 1400);
      final repo = FakeForumRepo();
      await t.pumpWidget(app(PostCard(post: post(5)), baseOverrides(repo)));
      await t.tap(find.byTooltip('Plus d’options pour la publication de Lumière'));
      await t.pumpAndSettle();
      await t.tap(find.text('Signaler cette publication'));
      await t.pumpAndSettle();
      for (final r in reportReasons) {
        expect(find.text(r.label), findsOneWidget, reason: r.code);
      }
      expect(reportReasons, hasLength(7));

      await t.tap(find.text('Envoyer le signalement'));
      await t.pump();
      expect(find.text('Choisissez un motif pour continuer.'), findsOneWidget);
      expect(repo.calls, isEmpty);

      await t.tap(find.text('Harcèlement'));
      await t.pump();
      await t.enterText(find.byType(TextField), 'Messages insistants');
      await t.tap(find.text('Envoyer le signalement'));
      await t.pumpAndSettle();
      expect(repo.calls, ['reportPost:5:harassment:Messages insistants']);
      expect(find.text('Signalement envoyé'), findsOneWidget);
      expect(find.textContaining('n’apparaît plus dans votre fil'), findsOneWidget);
      await t.tap(find.text('Fermer'));
      await t.pumpAndSettle();
      expect(find.text('Signalement envoyé'), findsNothing);
    });

    testWidgets('already_reported : message dédié', (t) async {
      phone(t, h: 1400);
      final repo = FakeForumRepo()..already = true;
      await t.pumpWidget(app(PostCard(post: post(5)), baseOverrides(repo)));
      await t.tap(find.byTooltip('Plus d’options pour la publication de Lumière'));
      await t.pumpAndSettle();
      await t.tap(find.text('Signaler cette publication'));
      await t.pumpAndSettle();
      await t.tap(find.text('Spam'));
      await t.pump();
      await t.tap(find.text('Envoyer le signalement'));
      await t.pumpAndSettle();
      expect(find.text('Déjà signalé'), findsOneWidget);
    });

    testWidgets('erreur 429 du signalement affichée avec le délai', (t) async {
      phone(t, h: 1400);
      final repo = FakeForumRepo()
        ..reportError = ApiException(
          status: 429,
          code: 'too_many_requests',
          message: 'x',
          retryAfter: const Duration(hours: 1),
        );
      await t.pumpWidget(app(PostCard(post: post(5)), baseOverrides(repo)));
      await t.tap(find.byTooltip('Plus d’options pour la publication de Lumière'));
      await t.pumpAndSettle();
      await t.tap(find.text('Signaler cette publication'));
      await t.pumpAndSettle();
      await t.tap(find.text('Haine'));
      await t.pump();
      await t.tap(find.text('Envoyer le signalement'));
      await t.pumpAndSettle();
      expect(find.textContaining('Trop de demandes'), findsOneWidget);
      expect(find.text('Signalement envoyé'), findsNothing);
    });

    testWidgets('blocage : confirmation puis retrait immédiat des contenus', (t) async {
      phone(t, h: 1200);
      final repo = FakeForumRepo()
        ..feedPosts = [post(1, authorId: 10), post(2, authorId: 11)];
      late ProviderContainer c;
      await t.pumpWidget(
        app(
          Consumer(
            builder: (ctx, ref, _) {
              c = ProviderScope.containerOf(ctx);
              return PostCard(post: post(1, authorId: 10));
            },
          ),
          baseOverrides(repo),
        ),
      );
      await c.read(feedProvider.future);
      await t.tap(find.byTooltip('Plus d’options pour la publication de Lumière'));
      await t.pumpAndSettle();
      await t.tap(find.text('Bloquer Lumière'));
      await t.pumpAndSettle();
      expect(find.text('Bloquer Lumière ?'), findsOneWidget);
      expect(repo.calls, isEmpty, reason: 'rien tant que non confirmé');
      await t.tap(find.text('Annuler'));
      await t.pumpAndSettle();
      expect(repo.calls, isEmpty);

      await t.tap(find.byTooltip('Plus d’options pour la publication de Lumière'));
      await t.pumpAndSettle();
      await t.tap(find.text('Bloquer Lumière'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Bloquer'));
      await t.pumpAndSettle();
      expect(repo.calls, ['block:10']);
      expect(c.read(feedProvider).value!.posts.map((p) => p.id), [2]);
    });
  });

  group('suppression du compte', () {
    testWidgets('bouton inactif sans mot de passe ni case cochée', (t) async {
      phone(t, h: 1400);
      final repo = FakeForumRepo();
      await t.pumpWidget(app(const DeleteAccountScreen(), baseOverrides(repo), scroll: false));
      expect(find.text('Ce qui est supprimé'), findsOneWidget);
      expect(find.text('Ce qui est conservé'), findsOneWidget);
      expect(find.textContaining('restent chez l’association'), findsOneWidget);
      final btn = find.widgetWithText(
        FilledButton,
        'Supprimer définitivement mon compte',
      );
      expect(t.widget<FilledButton>(btn).onPressed, isNull);

      await t.enterText(find.byType(TextField), 'motdepasse-jetable');
      await t.pump();
      expect(t.widget<FilledButton>(btn).onPressed, isNull, reason: 'case non cochée');

      await t.tap(find.byType(Checkbox));
      await t.pump();
      expect(t.widget<FilledButton>(btn).onPressed, isNotNull);
      expect(repo.calls, isEmpty, reason: 'aucun appel avant le toucher');
    });

    testWidgets('mot de passe incorrect (422) : erreur affichée, aucune purge', (t) async {
      phone(t, h: 1400);
      final repo = FakeForumRepo()
        ..deleteError = ApiException(
          status: 422,
          code: 'validation_failed',
          message: 'Mot de passe incorrect.',
          fieldErrors: {'password': ['Mot de passe incorrect.']},
        );
      await t.pumpWidget(app(const DeleteAccountScreen(), baseOverrides(repo), scroll: false));
      await t.enterText(find.byType(TextField), 'faux');
      await t.tap(find.byType(Checkbox));
      await t.pump();
      await t.tap(find.widgetWithText(FilledButton, 'Supprimer définitivement mon compte'));
      await t.pumpAndSettle();
      expect(repo.calls, ['delete:4']);
      expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    });

    testWidgets('429 : message avec délai', (t) async {
      phone(t, h: 1400);
      final repo = FakeForumRepo()
        ..deleteError = ApiException(
          status: 429,
          code: 'too_many_requests',
          message: 'x',
          retryAfter: const Duration(hours: 1),
        );
      await t.pumpWidget(app(const DeleteAccountScreen(), baseOverrides(repo), scroll: false));
      await t.enterText(find.byType(TextField), 'abc');
      await t.tap(find.byType(Checkbox));
      await t.pump();
      await t.tap(find.widgetWithText(FilledButton, 'Supprimer définitivement mon compte'));
      await t.pumpAndSettle();
      expect(find.textContaining('Réessayez dans'), findsOneWidget);
    });
  });

  group('profil à onglets', () {
    testWidgets('trois onglets ; changer d’onglet charge ?tab=media puis likes', (t) async {
      phone(t, h: 1400);
      final repo = FakeForumRepo();
      await t.pumpWidget(app(
        const ProfileTabsView(userId: 9, tabs: ['posts', 'media', 'likes']),
        baseOverrides(repo),
      ));
      await t.pumpAndSettle();
      expect(find.text('Publications'), findsOneWidget);
      expect(find.text('Médias'), findsOneWidget);
      expect(find.text('J’aime'), findsOneWidget);
      expect(repo.tabsAsked, ['posts']);
      expect(find.text('Bonjour à toutes et à tous'), findsOneWidget);

      await t.tap(find.text('Médias'));
      await t.pumpAndSettle();
      expect(repo.tabsAsked, ['posts', 'media']);
      await t.tap(find.text('J’aime'));
      await t.pumpAndSettle();
      expect(repo.tabsAsked, ['posts', 'media', 'likes']);
      // retour sur un onglet déjà chargé : pas de nouvel appel
      await t.tap(find.text('Publications'));
      await t.pumpAndSettle();
      expect(repo.tabsAsked, hasLength(3));
    });
  });

  group('stories', () {
    final groups = [
      StoryGroup(
        user: const ForumUser(id: 2, username: 'a', name: 'Ana'),
        hasUnseen: true,
        items: const [
          StoryItem(id: '1', type: 'image', mediaUrl: 'http://x/1.png', text: 'Première'),
          StoryItem(id: '2', type: 'image', mediaUrl: 'http://x/2.png', text: 'Deuxième'),
        ],
      ),
      StoryGroup(
        user: const ForumUser(id: 3, username: 'b', name: 'Bao'),
        items: const [
          StoryItem(id: '3', type: 'video', mediaUrl: 'http://x/3.mp4', text: 'Vidéo'),
        ],
      ),
    ];

    testWidgets('bandeau de pastilles', (t) async {
      phone(t);
      await t.pumpWidget(app(StoriesStrip(groups: groups), baseOverrides(FakeForumRepo())));
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Bao'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Story de Ana.*non vue')), findsOneWidget);
    });

    testWidgets('bandeau vide si stories désactivées (meta.enabled=false)', (t) async {
      phone(t);
      final repo = FakeForumRepo()
        ..storiesEnabled = false
        ..storyGroups = groups;
      await t.pumpWidget(app(const StoriesBar(), baseOverrides(repo)));
      await t.pumpAndSettle();
      expect(find.text('Ana'), findsNothing);
      expect(t.getSize(find.byType(StoriesBar)).height, 0);
    });

    testWidgets('visionneuse : suivant, précédent, groupe suivant, fermeture', (t) async {
      phone(t, h: 900);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildTheme(Brightness.dark),
            home: Builder(
              builder: (c) => Scaffold(
                body: TextButton(
                  onPressed: () => openStoryViewer(c, groups, 0),
                  child: const Text('ouvrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('ouvrir'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500)); // transition de page
      expect(find.text('Première'), findsOneWidget);
      expect(find.byTooltip('Fermer la story'), findsOneWidget);

      await t.tapAt(const Offset(350, 400)); // droite = suivant
      await t.pump();
      expect(find.text('Deuxième'), findsOneWidget);
      await t.tapAt(const Offset(40, 400)); // gauche = précédent
      await t.pump();
      expect(find.text('Première'), findsOneWidget);
      await t.tapAt(const Offset(350, 400));
      await t.pump();
      await t.tapAt(const Offset(350, 400)); // groupe suivant (vidéo)
      await t.pump();
      expect(find.text('Vidéo'), findsOneWidget);
      expect(find.text('Ouvrir la vidéo'), findsOneWidget);
      await t.tapAt(const Offset(350, 400)); // dernier élément : ferme
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(StoryViewer), findsNothing);
    });

    testWidgets('la croix ferme la visionneuse', (t) async {
      phone(t, h: 900);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildTheme(Brightness.dark),
            home: Builder(
              builder: (c) => Scaffold(
                body: TextButton(
                  onPressed: () => openStoryViewer(c, groups, 0),
                  child: const Text('ouvrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('ouvrir'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500)); // transition de page
      await t.tap(find.byTooltip('Fermer la story'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(StoryViewer), findsNothing);
    });

    testWidgets('avance automatique, sauf si « réduire les animations »', (t) async {
      phone(t, h: 900);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildTheme(Brightness.dark),
            home: StoryViewer(groups: groups, duration: const Duration(seconds: 1)),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Première'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1100));
      expect(find.text('Deuxième'), findsOneWidget, reason: 'auto');

      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildTheme(Brightness.dark),
            builder: (c, w) => MediaQuery(
              data: MediaQuery.of(c).copyWith(disableAnimations: true),
              child: w!,
            ),
            home: StoryViewer(groups: groups, duration: const Duration(seconds: 1)),
          ),
        ),
      );
      await t.pump();
      await t.pump(const Duration(seconds: 3));
      expect(find.text('Première'), findsOneWidget, reason: 'manuel : pas d’avance auto');
    });
  });

  group('à la une', () {
    EduSummary edu(String slug, {bool featured = false}) => EduSummary(
      slug: slug,
      title: 'Fiche $slug',
      summary: 'Résumé',
      category: 'c',
      categoryLabel: 'Catégorie',
      imageUrl: '',
      minutes: 4,
      pinned: featured,
      featured: featured,
    );

    testWidgets('éducation : carte « À la une » en tête de liste', (t) async {
      phone(t, h: 1800);
      final list = EduList(
        [edu('a'), edu('b', featured: true), edu('c')],
        const {'c': 'Catégorie'},
        featuredCount: 1,
      );
      await t.pumpWidget(
        app(
          const SizedBox(height: 1600, child: EducationScreen()),
          [...baseOverrides(FakeForumRepo()), educationProvider.overrideWith((ref) async => list)],
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('À LA UNE'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^À la une : Fiche b')), findsOneWidget);
      // la fiche à la une n'est pas répétée dans la liste
      expect(find.text('Fiche b'), findsOneWidget);
      expect(find.text('Fiche a'), findsOneWidget);
      // en tête : au-dessus de « Fiche a »
      expect(
        t.getTopLeft(find.text('Fiche b')).dy,
        lessThan(t.getTopLeft(find.text('Fiche a')).dy),
      );
    });

    testWidgets('éducation : pas de carte sans fiche épinglée', (t) async {
      phone(t, h: 1800);
      final list = EduList([edu('a'), edu('c')], const {'c': 'Catégorie'});
      await t.pumpWidget(
        app(
          const SizedBox(height: 1600, child: EducationScreen()),
          [...baseOverrides(FakeForumRepo()), educationProvider.overrideWith((ref) async => list)],
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('À LA UNE'), findsNothing);
    });

    testWidgets('BD : pastille « À la une » pour les épinglées', (t) async {
      phone(t, h: 1800);
      await t.pumpWidget(
        app(
          const SizedBox(height: 1600, child: ComicsScreen()),
          [
            ...baseOverrides(FakeForumRepo()),
            comicsProvider.overrideWith(
              (ref) async => [
                const ComicSummary(
                  slug: 'a', title: 'BD épinglée', summary: '', categoryLabel: 'X',
                  coverUrl: '', panelCount: 5, hasBubbles: true, featured: true,
                ),
                const ComicSummary(
                  slug: 'b', title: 'BD normale', summary: '', categoryLabel: 'X',
                  coverUrl: '', panelCount: 5, hasBubbles: false,
                ),
              ],
            ),
          ],
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('À LA UNE'), findsOneWidget);
    });
  });

  group('sondage, lien, vidéo', () {
    testWidgets('sondage en lecture seule et lien enrichi', (t) async {
      phone(t, h: 1400);
      final p = Post.fromJson(
        postJson(
          9,
          type: 'poll',
          poll: {
            'total': 3,
            'has_voted': false,
            'options': [
              {'option': 'Oui', 'votes': 2, 'percentage': 67},
              {'option': 'Non', 'votes': 1, 'percentage': 33},
            ],
          },
          link: {'url': 'https://exemple.org/page', 'title': 'Un titre', 'description': 'Desc', 'image_url': ''},
        ),
      );
      await t.pumpWidget(app(PostCard(post: p), baseOverrides(FakeForumRepo())));
      expect(find.text('Oui'), findsOneWidget);
      expect(find.text('67 %'), findsOneWidget);
      expect(find.textContaining('3 votes'), findsOneWidget);
      expect(find.text('Un titre'), findsOneWidget);
    });
  });

  testWidgets('transitions de page : supprimées avec « réduire les animations »', (t) async {
    const b = MotionAwareTransitions();
    late BuildContext ctx;
    await t.pumpWidget(
      MaterialApp(
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: true),
          child: w!,
        ),
        home: Builder(builder: (c) {
          ctx = c;
          return const SizedBox();
        }),
      ),
    );
    const marker = SizedBox(key: ValueKey('page'));
    final route = MaterialPageRoute<void>(builder: (_) => marker);
    final out = b.buildTransitions<void>(
      route,
      ctx,
      const AlwaysStoppedAnimation(0.3),
      const AlwaysStoppedAnimation(0),
      marker,
    );
    expect(out, same(marker), reason: 'aucune animation enveloppante');
  });

  testWidgets('connexion : liens légaux visibles, pas de « Rester connecté·e »', (t) async {
    phone(t, h: 1400);
    await t.pumpWidget(app(const LoginScreen(), baseOverrides(FakeForumRepo(), me: null), scroll: false));
    await t.pump();
    expect(find.text('Conditions d’utilisation'), findsOneWidget);
    expect(find.text('Confidentialité'), findsOneWidget);
    expect(find.text('Cookies'), findsOneWidget);
    expect(find.textContaining('Rester connecté'), findsNothing);
    expect(find.textContaining('Quitter'), findsNothing);
  });

  testWidgets('fil : puces de type, filtre côté client, recherche et stories vides', (t) async {
    phone(t, w: 900, h: 1400);
    final repo = FakeForumRepo()
      ..storiesEnabled = false
      ..feedPosts = [
        post(1),
        Post.fromJson(postJson(2, type: 'poll', text: 'Un sondage', poll: {'total': 0, 'has_voted': false, 'options': []})),
        Post.fromJson(postJson(3, type: 'image', text: 'Une image')),
      ];
    await t.pumpWidget(app(const Scaffold(body: FeedScreen()), baseOverrides(repo), scroll: false));
    await t.pumpAndSettle();
    expect(find.byTooltip('Rechercher'), findsOneWidget);
    for (final l in ['Tout', 'Texte', 'Images', 'Vidéos', 'Sondages']) {
      expect(find.text(l), findsOneWidget, reason: l);
    }
    expect(find.text('Un sondage'), findsOneWidget);
    expect(find.text('Une image'), findsOneWidget);
    await t.tap(find.text('Sondages'));
    await t.pumpAndSettle();
    expect(find.text('Un sondage'), findsOneWidget);
    expect(find.text('Une image'), findsNothing);
    expect(find.text('Bonjour à toutes et à tous'), findsNothing);
    await t.tap(find.text('Vidéos'));
    await t.pumpAndSettle();
    expect(find.text('Aucune publication de ce type'), findsOneWidget);
  });

  testWidgets('notifications : date relative et état non lu', (t) async {
    phone(t, h: 1000);
    final repo = FakeForumRepo()
      ..notifs = [
        NotificationItem.fromJson({
          'id': 1, 'subject': 'like', 'entry_id': 5,
          'created_at': DateTime.now().subtract(const Duration(hours: 3)).millisecondsSinceEpoch ~/ 1000,
          'seen': false, 'actor': {'id': 3, 'name': 'Ana'},
        }),
        NotificationItem.fromJson({
          'id': 2, 'subject': 'reply', 'entry_id': 6,
          'created_at': DateTime.now().subtract(const Duration(days: 2)).millisecondsSinceEpoch ~/ 1000,
          'seen': true, 'actor': {'id': 4, 'name': 'Bao'},
        }),
      ];
    await t.pumpWidget(app(const NotificationsScreen(), baseOverrides(repo), scroll: false));
    await t.pumpAndSettle();
    expect(find.text('il y a 3 h · non lue'), findsOneWidget);
    expect(find.text('il y a 2 j'), findsOneWidget);
  });
}
