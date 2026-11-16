# GANHO Forum (application mobile)

Application Flutter du forum GANXÔ (Android d'abord ; applicationId `app.ganho.forum`). Elle n'utilise **que** l'API mobile v1 / v1.1 du forum (`forumganho/docs/mobile/API_FORUM_MOBILE.md` et `API_FORUM_MOBILE_V1_1.md`). Tout est en français, accessibilité WCAG AA visée (cibles 48 px, libellés sémantiques, mode nuit, texte agrandissable jusqu'à 160 %). Version `1.1.0+2`.

## Périmètre

- Splash, carrousel de 4 photos (ignorable), connexion (identifiant ou e-mail + mot de passe), mode invité.
- Sans compte : fiches éducatives, bandes dessinées (bulles dit / pense / ressent positionnées en %, couches, « révéler pas à pas », légende), création d'alerte VBG en chat (X-Device-Id + Idempotency-Key), « Mes alertes », messages et réponses.
- Connecté : fil, détail et réponses, publier (texte brut), j'aime, notifications (date relative, non lues), profil, déconnexion (`POST auth/logout` + purge locale).
- **v1.1 (contenu généré par les utilisateurs, exigences Google Play)** :
  - **Signaler** une publication ou un profil (menu « ⋯ », 7 motifs + détails 500 car., `already_reported` géré, action masquée sur son propre contenu) ; la publication signalée disparaît des listes.
  - **Bloquer / débloquer** (confirmation) depuis la publication et le profil ; **Profil › Réglages › Personnes bloquées** (`GET me/blocks`) ; après blocage les contenus de la personne sont retirés immédiatement du fil, des profils, de la recherche et des réponses en mémoire.
  - **Supprimer mon compte dans l'application** (Profil › Réglages › Supprimer mon compte) : informations (supprimé / conservé), mot de passe, case de confirmation, bouton rouge, `DELETE me`, puis purge locale complète (jeton, identifiant d'appareil, file d'attente, brouillons, préférences, cache d'images) et retour à l'accueil. Le lien web ouvre la page publique `/supprimer-mon-compte` (la route connectée `/settings/delete` reste disponible sur le site).
  - **Profils publics** (`/user/:id`) et profil de la personne connectée : onglets Publications / Médias / J'aime (pagination `before`, tirer pour rafraîchir, états vide, privé/bloqué = « indisponible »).
  - **Fil** : puces de type (Tout, Texte, Images, Vidéos, GIF, Audio, Sondages) **filtrées côté client** sur le champ `type` (l'API n'a pas de paramètre de type ; si peu de résultats, les pages suivantes sont chargées) ; images, vidéos (affiche `poster_url`, lecture dans le navigateur), audio, lien enrichi, sondage en lecture seule ; **partage** du lien public (seulement si `url` non nul) ; **stories** (lecture seule : bandeau + visionneuse plein écran) ; **recherche** (personnes / publications) depuis l'en-tête du fil.
  - **Éducation** : carte « À la une » (fiche épinglée) en tête de liste ; **BD** : pastille « À la une ».
- Erreurs : 401 -> retour à la connexion ; 403 `device_revoked` -> effacement local complet ; 429 -> `Retry-After` affiché ; 503 / maintenance -> message et « Réessayer ».
- 5 onglets : Fil / Éducation / BD / Alerte / Profil. Pas de bouton « Quitter » rapide (décision du client).
- **Pas d'inscription dans l'application** (l'API n'en a pas) : « Créer un compte » et « Mot de passe oublié » ouvrent `https://forum.ganho.app/guest` dans le navigateur ; la suppression se fait dans l'application (l'API v1.1 a `DELETE me`) ; l'URL web publique de suppression de compte, exigée par le Play Store et saisie dans la console, est `https://forum.ganho.app/supprimer-mon-compte` (page sans connexion ; `/settings/delete` reste le chemin connecté du site).
- Pas de Firebase ni de push (l'API n'en émet pas), aucune permission Android supplémentaire (le plugin `share_plus` ajoute seulement un `FileProvider` interne non exporté et un récepteur interne, aucune permission ; voir `docs/playstore/MAJ_APRES_V1_1.md`).
- « Rester connecté·e » **non ajouté** : le jeton est déjà conservé dans le stockage chiffré jusqu'à la déconnexion, la case n'aurait aucun effet côté serveur.

## Commandes

```bash
flutter pub get
flutter analyze
flutter test                       # 90 tests (client API v1 et v1.1, modèles, bulles, file d'idempotence, widgets)

# Adresse de l'API (défaut : production)
flutter run --dart-define=API_BASE=http://10.0.2.2:8001/api/mobile/v1   # émulateur -> forum local (HTTP clair autorisé en debug)

# Test de bout en bout contre un forum démarré (crée une publication et une alerte de TEST à supprimer ensuite)
flutter test tool/smoke_live_test.dart --dart-define=API_BASE=http://127.0.0.1:8001/api/mobile/v1 \
  --dart-define=GN_USER=usertest '--dart-define=GN_PASS=<mot de passe de test>'
```

## Build et signature

La configuration Android (Gradle, manifeste, signature, proguard) est dans `android/` et `keystore/` ; ne pas la modifier ici. Une fois les licences du SDK acceptées (`flutter doctor --android-licenses`) :

```bash
flutter build appbundle --release   # AAB pour le Play Store
flutter build apk --release         # APK de test
```

Ajouter `--dart-define=API_BASE=...` seulement pour une autre adresse que la production. Voir `docs/playstore/` pour les fiches de publication.

## Ressources générées

`python tool/make_assets.py` (Pillow, fonttools, brotli) régénère : icône adaptative Android (`mipmap-*`, avant-plan blanc + fond spectre du logo + icône monochrome), `docs/playstore/assets/icon-512.png`, images du carrousel (`assets/images/slide-*.webp`, photos Pexels de `dossier-images/`) et polices Montserrat 500/700/800 en TTF (`assets/fonts/`, extraites de la police variable du design system).

## Structure

```
lib/
  main.dart                    démarrage (ProviderScope, préférences)
  app/                         app.dart (MaterialApp.router, mode nuit), router.dart (go_router, redirections), theme.dart (jetons Ganho)
  core/
    config.dart                API_BASE, URL du site
    network/                   api_client.dart (Dio), interceptors.dart (en-têtes, erreurs, Retry-After), api_exception.dart,
                               idempotency.dart (clés d'idempotence + file d'attente persistante des alertes)
    storage/                   session_store.dart (jeton + X-Device-Id, flutter_secure_storage), key_value_store.dart, app_prefs.dart
    models/                    forum.dart (publication, profil, stories, sondage…), content.dart (fiches, BD), alert.dart, bubble.dart, report.dart (motifs)
    paged_loader.dart          liste paginée par curseur (profil, recherche, personnes bloquées)
    share.dart                 partage du lien public (share_plus) avec repli « copier le lien »
    repository.dart            accès typé aux routes de l'API
    providers.dart             Riverpod : client, session, authentification, choix invité
    ui/widgets.dart            composants communs
  features/                    onboarding, auth, feed, education, comics, alert, notifications, profile (profil, onglets, profil public),
                               moderation (signalement, blocage), settings (réglages, bloqués, suppression), stories, search, shell
test/                          tests unitaires et de widgets
tool/                          make_assets.py, smoke_live_test.dart
```

## Choix techniques

- **Jeton** : Bearer 64 hex en `flutter_secure_storage` ; `X-Device-Id` = UUID v4 généré une fois (régénéré après un effacement complet) ; `POST devices` au premier démarrage.
- **Alertes** : l'alerte est d'abord enregistrée de façon chiffrée avec sa clé d'idempotence, puis envoyée. Si le réseau manque, elle reste en file et est renvoyée (même clé, donc sans doublon) à la reprise de l'application ou par « Renvoyer maintenant ». Le texte d'alerte n'est jamais écrit dans les préférences ni dans un journal.
- **Bulles** : positions en % de l'image, gardées dans le cadre, chevauchements écartés ; si elles couvriraient plus de 30 % de l'image (cas du téléphone), repli en pile sous l'illustration, comme sur le web. Forme + couleur + pictogramme (la couleur n'est jamais seule). Le texte alternatif de l'API décrit déjà les bulles.
- **SOS** : maintien 2 s, prépare le formulaire, ne contacte aucun service d'urgence ; action de lecteur d'écran « appui long » prévue.
- Rédaction : écrire « LGBTQ », jamais « LGBTQIA+ ».

## Limites connues

- Non testé sur un appareil ou un émulateur Android (pas de SDK/licences) : seuls `analyze`, `test`, la compilation `flutter build web` (dans une copie temporaire) et un parcours réel de l'API contre le forum local ont été faits.
- L'en-tête `Authorization` doit arriver à PHP sur l'hébergeur (voir §6 du contrat d'API).
- Messagerie privée, envoi de médias, vote aux sondages, inscription, suivi / désabonnement, marquage « vue » et création de stories, et push ne sont pas dans l'API (v1 ni v1.1).
- Non testé sur un appareil ou un émulateur Android : voir `docs/AUDIT_FIDELITE_MOBILE.md` (le partage natif `share_plus`, les vidéos ouvertes dans le navigateur et le manifeste Android fusionné n'ont pas pu être exercés).
