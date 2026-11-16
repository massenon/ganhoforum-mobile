# Audit de fidélité de l'application mobile GANHO Forum (16 nov. 2026)

Périmètre : `forumganho-mobile/lib`. Références : simulateur `prototype_mobile/index.html` (validé par le client) et forum web local (`forumganho`, port 8001). Aucun émulateur Android n'était disponible : tout a été vu **en rendu Flutter web (CanvasKit) dans Chrome**, à 360x640 (x3 = 1080x1920, captures) et 390x844 (x2, exploration), clair et nuit, contre l'API mobile v1 réelle du forum local. Voir « Limites » : rendu web != rendu natif.

## Méthode

1. Copie temporaire du projet (hors `forumganho-mobile`), ajout de `web/` dans la copie seulement, `flutter build web --release --dart-define=API_BASE=http://127.0.0.1:8001/api/mobile/v1`.
2. Pilotage Playwright (Chrome, sémantique Flutter activée : les boutons sont cliqués par leur nom accessible, ce qui valide aussi les libellés TalkBack-like).
3. Comptes de test uniquement (`usertest`). La base locale est un import de la production avec de vrais membres : pour les captures, un filtre Playwright remplace **à la volée** les auteurs et textes des publications par des personnages fictifs (Lumière, Cap_Sud, Étoile, Baobab, textes du prototype). Les contenus éducatifs et BD sont les contenus éditoriaux publics. Aucune donnée réelle n'apparaît dans `docs/playstore/sources/`.
4. Comparaison avec les captures du prototype (`scratchpad/proto/*.png`) et la capture du forum web connecté.
5. Données de test nettoyées : aucune publication ni alerte créée (le composeur a été ouvert et fermé sans envoi, le SOS ne fait que préparer), lignes `cl_mobile_tokens` / `cl_mobile_devices` de la session supprimées, `cl_rate_limits` vidée (la limite de connexion a été atteinte pendant les essais).

## Écrans comparés : web vs prototype vs application

| Écran | Web / prototype | Application | Verdict |
|---|---|---|---|
| Splash | Fond nuit, logo, filet arc-en-ciel | Idem, mot « Forum » en lettres espacées | Comparé au prototype : équivalent |
| Carrousel (4 diapos) | Photos Pexels, titre Montserrat, « Passer », points, bouton blanc | Idem. **Bug trouvé** : logo et « Passer » étaient centrés verticalement (milieu d'écran) et le titre passait dessous sur écran bas. Corrigé. | Équivalent après correction |
| Connexion | Carte à onglets Connexion/Inscription, case « Rester connecté·e », liens légaux | Formulaire simple, « Créer un compte » ouvre le site, « Continuer sans compte », « Créer une alerte VBG ». Pas d'onglets, pas de case « Rester connecté·e », pas de liens légaux sur cet écran (présents dans Profil). | Écart restant (voir plus bas) |
| Fil | En-tête « Forum de discussion » + logo, composeur en ligne avec puces Photo/Sondage/Témoignage/Événement, stories, actions (commenter, réagir, partager, plus) | En-tête, filet arc-en-ciel, barre « Bonjour X, exprimez-vous ? » qui ouvre une feuille, cartes avec j'aime et réponses | Écart restant : l'API v1 n'expose ni stories, ni puces de type, ni médias en publication |
| Détail d'une publication | Fil de réponses | Idem, bouton « Répondre » | Fonctionne ; non comparé pixel à pixel (prototype sans cet écran) |
| Publier | Composeur | Feuille modale. **Bug trouvé** : la barre de navigation restait affichée par-dessus la feuille. Corrigé (navigateur racine). | Corrigé |
| Notifications | Liste + filtres | Filtres Toutes/Mentions, état vide | Équivalent pour l'état vide ; liste non vue (compte sans notification) |
| Éducation, liste | Titre, filtres avec compteurs, cartes, carte « À la une » | Titre, filtres avec compteurs (défilement horizontal), cartes catégorie/titre/résumé/durée | Écart : pas de carte « À la une » ni de photo/dégradé en tête de carte ; filtres en défilement et non en grille |
| Éducation, fiche | Étiquette, titre, chapô, intertitres, listes, étapes, encadré « À retenir » | Idem (intertitres, listes, étapes numérotées) ; encadrés non vérifiés | Comparé sur le contenu « Deepfakes » : équivalent |
| BD, liste | Cartes avec couverture | Cartes avec couverture 4:3, nombre de cases, mention « Avec bulles ». **Bug trouvé** : une puce « · » orpheline sur une ligne. Corrigé. | Équivalent |
| BD, lecteur | Case par case / défilement, calques Dit/Pense/Ressent, pas à pas, codes couleur, bulles posées sur l'image | Mêmes commandes. **Bug trouvé** : les puces de calque sélectionnées avaient un texte sombre sur fond sombre (contraste insuffisant, illisible). Corrigé. Sur 360 px, les bulles passent **sous** l'image (repli prévu et identique au comportement web mobile). | Équivalent après correction |
| Alerte (chat guidé) | En-tête nuit « Assistant GANXÔ », « Échange sécurisé », réponses rapides, SOS 2 s | En-tête désormais nuit avec pastille arc-en-ciel (était clair), mêmes réponses rapides issues de l'API, champ, SOS | Corrigé ; catégories = celles de l'API (« Violence Verbale »…), pas celles du prototype |
| SOS | Maintien 2 s, jauge, préremplissage, rappel « ne contacte aucun service d'urgence » | Idem (jauge visible, message « Alerte préparée. Aucun service d'urgence n'a été contacté. », récapitulatif) | Équivalent |
| Mes alertes / messages | Suivi des alertes | État vide testé ; fil de messages d'une alerte non testé (aucune alerte créée volontairement) | Partiel |
| Profil / réglages | Bannière, avatar, stats, onglets Des posts/Médias/J'aime, menu | Bannière arc-en-ciel, avatar, stats, Notifications, Mes alertes, Affichage Système/Clair/Nuit, liens légaux, supprimer, déconnexion | Écart : pas d'onglets de contenu du profil |
| Mode nuit | Fond nuit, pilule claire active | Fil, éducation, lecteur BD, alerte vus en nuit : contrastes lisibles, pilule active claire | Équivalent |
| États | n/a | 429 (message « Trop de demandes… »), erreur serveur, hors ligne (« Pas de connexion… »), vide : tous avec « Réessayer » ou message clair | Vérifiés |
| Navigation basse | Pilule noire 5 icônes seules (…, fil, #, cloche, messages) | Pilule noire 5 onglets avec **libellés** (Fil, Éducation, BD, Alerte, Profil) | Écart volontaire : architecture différente (le prototype passe par un menu « … »), libellés meilleurs pour l'accessibilité |

Typographie : titres Montserrat 800 (identique), corps en police système (Roboto sur Android, identique au prototype qui utilise la police système). Jetons : palette, rayons (14 px champs, boutons stade, cartes 20 px) et mode nuit repris de `design-system/tokens` ; comparaison faite à l'oeil, pas par mesure automatisée.

## Corrections faites dans `lib/`

- Carrousel : logo et « Passer » ancrés en haut (étaient au milieu) ; bloc de texte borné et défilable (écran bas, texte agrandi).
- Feuille « Nouvelle publication » : ouverte sur le navigateur racine (ne passe plus sous la barre de navigation).
- Lecteur BD : lisibilité des puces de calque sélectionnées (clair et nuit) ; étiquettes de catégorie sans puce parasite ; étiquettes non interactives (`GnTag`) à la place de `Chip` (TalkBack les annonçait comme cases à cocher : « 2 min de lecture, case à cocher »).
- Thème : style de texte des puces sélectionnées sensible à l'état.
- Alerte : en-tête nuit, ligne « Échange sécurisé » sous le sous-titre (ne s'écrase plus à 360 px).
- Connexion : noms accessibles des champs e-mail et mot de passe (seul le texte d'aide était annoncé) ; message d'alerte (fil de messages) idem.
- Fil : texte du composeur sur 2 lignes, espace insécable avant « ? ».
- Performance : cache d'images en mémoire élargi (300 images, 150 Mo) pour les couvertures BD et planches.
- Style : accolades manquantes (analyze à 0).
- Tests ajoutés (`test/fidelity_test.dart`, 4 tests) : connexion à 160 % sans débordement, noms accessibles, étiquette non interactive, contraste >= 4,5:1 des puces sélectionnées en clair et nuit. Test existant ajusté (étiquette « AVEC BULLES DE CONVERSATION »).

## Écarts restants

Mise à jour du 16 novembre 2026 (API v1.1, application 1.1.0) : la plupart des écarts de la première passe sont **fermés** (voir « Passe v1.1 » plus bas). Restent :

- Connexion : pas d'onglets Connexion/Inscription (inscription volontairement sur le site, règle de l'application) ; **pas de case « Rester connecté·e »** : le jeton est déjà conservé dans le stockage chiffré jusqu'à la déconnexion, la case serait purement locale et sans effet côté serveur, donc non ajoutée.
- Fil : pas de composeur à puces Photo / Sondage / Témoignage / Événement ni d'envoi de média (hors contrat), pas de republication, pas de vote aux sondages, pas de marquage « vue » ni de création de story (l'API est en lecture seule sur ces points). Les puces de **filtre** par type sont là mais **côté client**.
- Profil : pas de bouton « Suivre / Ne plus suivre » (absent de l'API ; `is_following` est en lecture seule).
- Éducation : filtres en défilement horizontal (la grille du prototype pousse les fiches sous le pli sur 360 px).
- Barre basse avec libellés au lieu du menu « … » du prototype : **écart volontaire confirmé** (les libellés sont annoncés par TalkBack et restent lisibles ; le prototype passe par un menu à icônes seules, plus difficile d'accès).
- Cache d'images sur disque non ajouté (nécessiterait `path_provider` ou équivalent : aucune dépendance ajoutée) ; le cache en mémoire de Flutter sert aux images, affiches de vidéos et avatars.
- Retour système : logique `PopScope` (retour au Fil) lue dans le code mais non éprouvée sur Android.
- Vidéos et audio des publications : ouverts dans le navigateur (pas de lecteur intégré, donc aucune dépendance ni permission média) ; vidéo de story : bouton « Ouvrir la vidéo ».

## Non vérifié

- **Aucun test sur appareil ou émulateur Android** : rendu natif, police Roboto réelle, ombres, élévation, geste retour, clavier réel (le champ n'est qu'un champ HTML en web), TalkBack, vibrations.
- Rendu web CanvasKit != rendu natif Impeller ; les performances (jank, mémoire, démarrage) ne sont pas mesurées.
- Taille de texte 160 % : vérifiée par test unitaire sur l'écran de connexion uniquement, pas sur chaque écran visuellement (les onglets du profil limitent leur étiquette à 130 % pour rester sur une ligne).
- Zones tactiles >= 48 dp : lues dans le code (min 48-52) sans mesure des 38 captures.
- Le nom accessible des champs a été vérifié par test Flutter, pas avec TalkBack.
- Contrastes AA : mesurés sur les puces sélectionnées ; le reste est estimé à l'oeil.
- Les images de couverture ont dû être servies par un filtre local (le forum renvoie `forum.ganho.localhost` et pas de CORS pour le web) : sans effet en natif et en production.
- Réponses de l'API ganhovbg (envoi réel d'une alerte, suivi) non exercées pour ne rien créer.
- Les captures utilisent des publications fictives substituées ; l'aspect avec de vraies publications (avatars images, médias) n'est pas photographié.

## Captures

`forumganho-mobile/docs/playstore/sources/` (1080x1920, PNG) : `01-splash`, `02-carrousel-{1,2,4}`, `03-connexion`, `04-accueil-fil`, `05-detail-publication`, `06-publier`, `07-notifications`, `08-education-liste`, `09-education-fiche`, `10-bd-liste`, `11a-bd-lecteur-calques`, `11-bd-lecteur-bulles`, `12-bd-pas-a-pas`, `13-alerte-chat`, `14-sos-maintien`, `14b-sos-pret`, `15-mes-alertes`, `16-profil-reglages`, états `17-etat-429`, `18-etat-erreur`, `19-etat-hors-ligne`, `20-etat-vide`, et les versions `-nuit` de 03 à 16 (sauf 14). Rendues à 360x640 avec facteur 3 : dimensions Play Store exactes, mais proportions 9:16 d'un petit téléphone (la mise en page d'un 20:9 moderne laisserait plus de contenu visible).

## Passe v1.1 (16 novembre 2026, application 1.1.0, API v1.1)

Méthode identique (copie temporaire dans le dossier de travail de la session, `flutter create --platforms web` dans la copie seulement, rendu CanvasKit à 360x640 facteur 3, forum local réel, sémantique activée). Le forum local est un import de la production : comptes **jetables** `zzjeta` (acteur) et `zzjetb` (cible) créés par SQL pour les tests d'écriture, **supprimés ensuite** (A depuis l'application elle-même, B par l'API) ; `usertest` n'a servi qu'en lecture (aucun signalement, blocage ni suppression envoyé). Les auteurs et textes des publications, ainsi que le profil public et les stories des captures, sont **fictifs** (filtre de requêtes) ; aucune donnée réelle n'est dans `docs/playstore/sources/`.

### Écarts fermés

| Écart | Réalisation |
|---|---|
| Signalement / blocage (exigence Play UGC) | Menu « ⋯ » (publication et profil), feuille de 7 motifs + détails 500, `already_reported`, confirmation, masqué sur son propre contenu ; blocage avec confirmation, écran « Personnes bloquées », retrait immédiat en mémoire. Testé en réel avec les comptes jetables (voir ci-dessous). |
| Suppression de compte dans l'application | Profil › Réglages › Supprimer mon compte : informations, mot de passe, case + bouton rouge, `DELETE me`, purge locale complète (jeton, appareil, file d'attente, préférences, cache d'images), retour à l'accueil. Lien web conservé. |
| Profil sans onglets | Onglets Publications / Médias / J'aime (profil public `/user/:id` et profil de la personne connectée), pagination, rafraîchir, états vide / indisponible. |
| Fil sans stories, sans puces de type, sans médias | Bandeau de stories + visionneuse plein écran (progression, toucher suivant / précédent, maintien = pause, fermeture ; **pas d'avance automatique** avec un lecteur d'écran ou « réduire les animations »), puces de type (filtre **côté client**, l'API n'a pas de paramètre `type` ; au plus 3 pages chargées automatiquement par filtre, puis bouton), images, vidéos (affiche), audio, lien enrichi, sondage en lecture seule, **partage** (`share_plus`, seulement si `url` non nul, repli « copier le lien »), recherche (icône de l'en-tête). |
| Éducation sans « À la une » | Carte « À la une » (première fiche épinglée) en tête de liste ; BD : pastille « À LA UNE ». Sans illustration (cas du forum local), la carte prend un bandeau spectre bas. |
| Notifications sans date ni état | Date relative et état « non lue » (point + texte + fond), annoncés aux lecteurs d'écran. |
| Transition de page ignorant « réduire les animations » | `MotionAwareTransitions` (thème) : aucune animation de page si `MediaQuery.disableAnimations`. Testé. |
| Message « Alerte préparée… » persistant | Les messages (SnackBar) sont effacés à chaque changement d'écran (observateur du routeur) et à chaque changement d'onglet. |
| Connexion sans liens légaux | Conditions, confidentialité et cookies visibles en bas de l'écran de connexion. |

### Corrections trouvées pendant la validation visuelle

- Onglets du profil : « Publications » passait sur deux lignes (« Publication / s ») : marges réduites, une ligne, échelle de texte plafonnée à 130 %.
- Carte « À la une » sans illustration : grand bloc vide ; remplacée par un bandeau spectre bas.
- Champ de mot de passe de la suppression : un `Semantics(textField)` autour du `TextField` créait un **second champ** (désactivé) annoncé deux fois par les lecteurs d'écran ; retiré (le libellé du champ suffit). Même principe pour le champ « Détails » du signalement (libellé flottant).
- Filtre de type du fil : sans résultat, il enchaînait les chargements de pages sans fin ; plafonné à 3 pages automatiques puis bouton « Charger plus de publications ».
- Liste des personnes bloquées : sous-titre sur deux lignes (pseudo, puis date).

### Parcours réels contre le forum local (API v1.1)

Comptes jetables : signalement de publication (201 puis 200 `already_reported`), motif invalide (422), signalement de sa propre publication (403 `cannot_target_self`), signalement de profil, blocage (idempotent) puis profil de l'autre en 404 **dans les deux sens**, `me/blocks`, déblocage, blocage de soi (403), `DELETE me` avec un mauvais mot de passe (422). Dans l'application (rendu web) : recherche de personne, profil, menu, signalement du profil (« Déjà signalé » car déjà fait par l'API) et de la publication (disparaît de la liste), blocage depuis le profil (message, bouton Débloquer), déblocage, liste « Personnes bloquées », suppression avec mauvais mot de passe (message), puis suppression réelle du compte jetable : retour à l'accueil, stockage local vidé, connexion impossible ensuite.

### Non vérifié (en plus de la liste ci-dessous)

- **Partage natif** (`share_plus`) : jamais exercé (le rendu web n'ouvre pas la feuille système) ; le repli « copier le lien » (`Clipboard`) n'est pas testé non plus. Le manifeste de bibliothèque de `share_plus` ne contient aucune permission, mais le **manifeste fusionné d'un vrai build Android** n'a pas été contrôlé (pas de SDK).
- Stories : le forum local n'en a aucune (aucun compte suivi n'en a publié) ; la visionneuse a été exercée avec des données injectées dans le rendu web et par tests de widget. Vidéos de story et de publication : ouverture dans le navigateur non exercée.
- Publications avec médias (image, vidéo, GIF, audio), sondage et lien enrichi : rendu vérifié en test de widget, pas en réel (aucune publication de ce type visible avec les comptes de test ; le filtre des captures vide les médias).
- `Retry-After` de 3600 s affiché (« Réessayez dans 60 min ») : testé unitairement ; en réel, la limite de 10 signalements par heure a bien été atteinte pendant les essais (le formulaire est resté ouvert, le signalement non envoyé) mais le message n'a pas été photographié ; j'ai ensuite vidé les lignes `cl_rate_limits` que j'avais créées.
- Accessibilité : noms accessibles et zones ≥ 48 dp lus dans le code et testés pour le menu « ⋯ » ; pas de passage TalkBack.

### Captures ajoutées (clair, 1080x1920, auteurs fictifs)

`docs/playstore/sources/` : `21-profil-onglets`, `22-menu-signaler`, `22b-signalement-motifs`, `23-stories`, `24-education-a-la-une`. Script d'origine inchangé (`capturer_ecrans.py`) ; les nouvelles captures ont été prises par un pilote équivalent hors du dossier du projet.
