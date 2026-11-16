# Produire les visuels Google Play de GANHO Forum : méthode reproductible

Ce guide reprend celui de Xomiton (`xomiton-final/docs/playstore/GUIDE_VISUELS_PLAY_STORE.md`) et l'adapte à GANHO Forum. Le générateur est [build_playstore.py](build_playstore.py) (il délègue au kit [kit/build_playstore.py](kit/build_playstore.py), copie du kit générique de Xomiton), configuré par [visuels.json](visuels.json). Les visuels produits sont dans `assets/` ; la fiche complète est dans [PUBLICATION_PLAY_STORE.md](PUBLICATION_PLAY_STORE.md).

## 0. À lire d'abord : ce que montrent réellement les captures

> **Les captures ne sont PAS natives Android.** Ce sont des captures de l'application Flutter **réelle** (le code de `lib/`, sans maquette ni simulateur HTML), **compilée en web (CanvasKit) et rendue dans Chrome** à 360 × 640 px CSS, facteur 3 (soit 1080 × 1920), contre l'API mobile v1 d'un forum local. Aucun émulateur ni appareil Android n'était disponible lors de l'audit (`../AUDIT_FIDELITE_MOBILE.md`). Le rendu natif peut différer : police Roboto réelle, ombres et élévations, clavier, barre d'état, geste retour, accessibilité TalkBack.
>
> **Avant la soumission, reprendre les captures sur un émulateur Android (ou un appareil) si Google l'exige**, ce qui est probable : la règle demande des captures de l'application elle-même, telle qu'elle s'exécute sur l'appareil. Procédure au §5 ; `build_playstore.py` recompose tout en une commande (source `images`, mode de barre d'état `recouvrir`).

Autres limites à connaître :

- **Aucune barre d'état** n'apparaît (le rendu web n'en a pas) : le mode du kit est `aucune`. Sur des captures d'émulateur, passer `barre_etat.mode` à `recouvrir` (heure figée à 9:41, batterie pleine, rien d'autre).
- **Données fictives** : les auteurs et textes des publications du forum local ont été remplacés à la volée par des personnages inventés (Lumière, Cap_Sud, Étoile, Baobab ; filtre de `capturer_ecrans.py`). Les fiches éducatives et les BD sont les contenus éditoriaux publics du forum. Aucune donnée réelle n'est dans `sources/`.
- **Compte de test** : le seul écran de profil du jeu (`06-profil`) est celui d'un compte **fictif** (« Lumière S. », rendu à partir de données remplacées à la volée) ; l'écran « Profil » du compte de test (« Utilisateur Test ») n'est pas utilisé dans les 8 visuels.

## 1. Résultat attendu

| Visuel | Format | Fichier produit |
|---|---|---|
| Image de présentation (feature graphic) | 1024 × 500 px, PNG 24 bits **sans alpha** | `assets/feature-graphic-1024x500.png` |
| Captures téléphone (8) | 1080 × 1920 px (9:16), PNG 24 bits sans alpha, < 8 Mo | `assets/screenshots/01-fil.png` à `08-nuit.png` |
| Icône 512 × 512 | PNG 32 bits, carré plein | `assets/icon-512.png` |
| Rapport de contrôles | JSON | `assets/rapport-controles.json` |
| Variante discrète (captures + image de présentation) | idem | `assets/alternatives/discret/` (+ son rapport) |

### Les 8 captures (récit de l'application, version 1.1.0)

| # | Visuel | Capture source (`sources/`) | Titre (≤ 20 % de l'image) |
|---|---|---|---|
| 01 | `01-fil` | `04-accueil-fil` (première : le fil) | Le fil de la communauté |
| 02 | `02-education` | `08-education-liste` | Des fiches pour comprendre |
| 03 | `03-fiche` | `09-education-fiche` | Lire à son rythme |
| 04 | `04-bd-bulles` | `11-bd-lecteur-bulles` | BD à bulles de conversation |
| 05 | `05-alerte` | `13-alerte-chat` | Une alerte guidée pas à pas |
| 06 | `06-profil` | `21-profil-onglets` (**nouveau v1.1**) | Profils et publications |
| 07 | `07-signaler` | `22-menu-signaler` (**nouveau v1.1**) | Signaler ou bloquer |
| 08 | `08-nuit` | `10-bd-liste-nuit` | Un mode nuit reposant |

**Pourquoi ce choix (v1.1)** : le jeu garde 8 captures. « Mes alertes » (écran vide, bandeau transitoire à effacer) et « Pas à pas » (même lecteur de BD que la capture 04) racontaient moins ; elles sont remplacées par le **profil à onglets** et le **menu signaler / bloquer**, qui montrent à l'examinateur Play et au public que le contenu généré par les utilisateurs est encadré (signalement et blocage dans l'application). Les anciennes sorties sont archivées dans `assets/archives/v1.0-2026-11-16-captures-*`. Les 3 autres nouvelles captures sont **en réserve** dans `sources/` (non composées) : `22b-signalement-motifs` (feuille des 7 motifs), `23-stories` (visionneuse plein écran), `24-education-a-la-une` (carte « À la une »). Pour en utiliser une, changer l'entrée de `CHOIX` dans `build_playstore.py` et celle de `visuels.json` (titre, texte alternatif).

Écartés : le **carrousel** (photo avec un drapeau arc-en-ciel), les écrans d'**états** (17 à 20) et de saisie (06 composeur), qui n'apportent rien à la fiche. Le profil, d'abord écarté à cause de sa bannière arc-en-ciel, est repris en v1.1 (la variante discrète remplace la bannière par un aplat indigo, voir §4). Chaque visuel a un texte alternatif de 140 caractères au plus (dans `visuels.json`, `textes.fr.alt`).

## 2. Règles Google Play que le script vérifie

- **Image de présentation** : exactement 1024 × 500, sans alpha ; logo, nom et slogan **au centre** ; pas de blanc pur, de noir ni de gris foncé dominants (fond violet indigo de la charte) ; différente de l'icône ; pas de cadre d'un appareil précis.
- **Captures** : au moins 4 pour être éligible aux recommandations (jusqu'à 8), 9:16, 1080 × 1920 ; les premières centrées sur l'interface ; barre d'état propre (ici absente, voir §0).
- **Texte** : slogans seulement s'ils sont utiles ; **20 % de l'image au plus** (mesuré : 3 à 4 %) ; contraste AA **mesuré** sur le fond réel (pire cas 8,6:1).
- **Mots interdits** : « meilleur », « n° 1 », « le plus populaire », « nouveau », « gratuit », « remise », « millions de téléchargements » ; aucun appel à l'action (« Télécharger », « Installer », « Jouer », « Essayer ») ; aucun badge Google Play ni logo tiers. Contrôlés dans les titres, textes alternatifs, slogan et fiche.
- **Texte alternatif** : un par visuel, 140 caractères au plus, sans « image de » ni « photo de ».
- **Localisation** : français seulement.

Le script retourne le **code 1** si un contrôle échoue. Les valeurs numériques de ces règles sont dans `kit/google_rules.json`, avec la date de la dernière relecture humaine (2026-11-09, valable 180 jours) : le kit ne contacte jamais Google, **relire l'aide de la Play Console avant chaque publication**.

## 3. Comment les visuels sont produits

1. **Capturer l'application** (`capturer_ecrans.py`) : build web de l'application dans une **copie temporaire** du projet (sans keystore ni `key.properties`), Playwright à 360 × 640 × 3, sémantique Flutter activée (les boutons sont cliqués par leur nom accessible), filtre de personnages fictifs. Résultat : `sources/*.png` (43 fichiers : clair, nuit, états ; 38 par `capturer_ecrans.py` et 5 ajoutés en v1.1, `21` à `24`, pris par un pilote équivalent hors du dossier du projet). Le compte de test se donne par les variables d'environnement `GANHO_TEST_USER` et `GANHO_TEST_PASSWORD`, jamais dans un fichier.
2. **Préparer** (`build_playstore.py`, fonction `preparer_sources`) : choix des 8 captures, effacement du bandeau transitoire de « Mes alertes », production des variantes discrètes (§4). Résultats intermédiaires dans `.cache/` (ignoré par Git).
3. **Composer** par le kit en HTML/CSS : fond en dégradé indigo vers violet (jetons de la charte), titre court blanc en Montserrat en haut, capture dans un cadre neutre sombre ; image de présentation avec le logo monochrome blanc et le slogan « Forum, ressources et alerte » entre deux écrans.
4. **Exporter** par capture de la page composée (Chrome), puis conversion par Pillow en RVB 24 bits sans alpha.
5. **Vérifier par code** : dimensions, absence d'alpha, poids, ratio 9:16, part du texte, contraste AA, mots interdits, longueur des textes alternatifs, couleurs vives du fond, barre d'état, fiche (longueurs de `PUBLICATION_PLAY_STORE.md`), icône. Rapport : `assets/rapport-controles.json`.
6. **Regarder chaque image** avant de livrer.

### Commandes

```bash
pip install playwright pillow markdown pymupdf     # Chrome installé, ou PW_CHROMIUM = exécutable
python docs/playstore/build_playstore.py                      # tout produire et vérifier (principal + variante discrète)
python docs/playstore/build_playstore.py --verifier           # vérifier seulement
python docs/playstore/build_playstore.py --seulement 04-bd-bulles feature-graphic
python docs/playstore/capturer_ecrans.py --verifier           # les 24 captures de référence de sources/ existent en 1080x1920
python docs/playstore/capturer_ecrans.py                      # refaire les captures (forum de test démarré, voir son en-tête)
python docs/playstore/build_pdf.py                            # PDF du dossier PUBLICATION_PLAY_STORE.md
```

## 4. Discrétion : le logo arc-en-ciel dans les captures

La fiche choisit un nom neutre et, dans l'image de présentation, un **logo monochrome blanc sans arc-en-ciel** (`PUBLICATION_PLAY_STORE.md` §2). Mais les **captures de l'application** montrent ce que l'application affiche vraiment :

- le **logo GANXÔ arc-en-ciel** dans l'en-tête des écrans (fil, éducation, alerte, BD) et le **filet arc-en-ciel** en haut de l'écran ;
- la pastille « G » arc-en-ciel de l'assistant (capture 05) ;
- des rayures arc-en-ciel dans l'illustration de la BD (captures 04, 08) ;
- la **bannière arc-en-ciel** du profil (capture 06) et l'**émoji arc-en-ciel** d'une publication fictive (captures 01 et 06) ;
- les **anneaux de couleur des stories** (capture 07, derrière le menu) ;
- l'**icône 512** elle-même est une tuile à spectre de couleurs (icône de lancement de l'application).

**Décision du client à prendre** : discrétion de la fiche contre fidélité à ce que fait l'application. Deux jeux sont livrés :

| Jeu | Dossier | Contenu |
|---|---|---|
| Principal (fidèle à l'application) | `assets/screenshots/` | Captures telles quelles. Seule la barre transitoire de « Mes alertes » est effacée. |
| Variante discrète | `assets/alternatives/discret/screenshots/` | Même sélection, avec **logo d'en-tête remplacé par la version monochrome** de la charte, **filet remplacé par un filet indigo** et émoji arc-en-ciel du fil effacé. |

En v1.1, la variante discrète traite aussi le profil (bannière remplacée par un aplat indigo, avatar rond restitué à l'identique, émoji effacé : `discret_profil()` dans `build_playstore.py`) et le menu (logo et filet d'en-tête monochromes). Limites de la variante : elle **retouche l'image** de l'application (le logo n'est plus celui que l'utilisateur verra) ; la pastille de l'assistant et les illustrations de BD restent telles quelles ; l'icône 512 n'est pas modifiée. **Retouche à déclarer** si Google ou une équipe de revue demande l'origine des captures. La vraie solution, si le client veut un affichage discret, est d'ajouter une option dans l'application (hors du périmètre de ce dossier). L'image de présentation principale utilise déjà les écrans discrets sur ses côtés.

## 4 bis. Vérification : aucune vraie donnée dans les captures (v1.1)

Contrôle fait le 16/11/2026 en **regardant chacune** des captures de la galerie (`assets/screenshots/`, `assets/alternatives/discret/screenshots/`) et des 5 nouvelles sources (`21` à `24`) : seuls apparaissent des personnages fictifs (« Lumière S. », « Cap_Sud », « Étoile », « Baobab », « Utilisateur » dans le composeur), des textes inventés, des fiches et BD éditoriales publiques et des illustrations du projet. Aucune adresse e-mail, aucun numéro, aucun texte d'alerte réel, aucun jeton, aucune photo de personne ; aucun mot de passe. Les images contiennent des **illustrations** de personnages (BD, story) créées pour le projet, pas des photos. La capture `23-stories` (en réserve) montre une illustration de BD en plein écran. **À refaire sur émulateur** si Google exige des captures natives.

## 5. Reprendre sur un émulateur Android (avant soumission)

1. Installer Flutter et Android Studio (voir `BUILD_AAB_WINDOWS.md`), lancer un émulateur téléphone 9:16 avec des données fictives (compte de test, publications fictives).
2. **Figer l'heure et la batterie** : `adb shell settings put global sysui_demo_allowed 1`, puis le mode démonstration de la barre d'état (heure 9:41, batterie pleine, réseau plein, aucune notification).
3. Capturer : `adb exec-out screencap -p > captures/04-accueil-fil.png` (sous PowerShell : `cmd /c "adb exec-out screencap -p > captures\04-accueil-fil.png"`).
4. Déposer les PNG dans `sources/` sous les mêmes noms (remplace les captures web), mettre `barre_etat.mode` à `recouvrir` dans `visuels.json`, relancer `build_playstore.py`. Vérifier visuellement chaque image obtenue.

## 6. Skills utiles

| Besoin | Skill |
|---|---|
| Composition de l'image de présentation | `anthropic-skills:canvas-design` |
| Cohérence avec la charte | `design:design-system`, `anthropic-skills:brand-guidelines` |
| Titres courts des captures | `design:ux-copy` |
| Contraste et textes alternatifs | `design:accessibility-review` |

Ces skills n'automatisent pas la conformité : elle reste vérifiée par le script.

## 7. Points de vigilance propres au public de GANHO Forum

- **Discrétion** : aucune photo de personne ni drapeau envahissant ; aucun mot stigmatisant dans le nom visible ni la description courte ; voir §4 pour l'arc-en-ciel.
- **Pas de promesse d'anonymat absolu** ni de formule « n'est pas un service d'urgence » (règle du client) dans les titres et textes alternatifs.
- **Données** : captures d'un forum de test avec auteurs fictifs ; ne jamais y montrer un texte d'alerte réel.
- **Droits d'image** : les illustrations de BD sont des créations du projet. Les photos du carrousel (Pexels) et les visages iStock de la page invité du forum ne sont **pas** utilisés dans les visuels.
- **Icône** : la tuile à spectre passe désormais tous les contrôles du kit (rapport du 16/11/2026 : 132 sur 132) ; la validation du client reste à obtenir (`PUBLICATION_PLAY_STORE.md` §1 et §5).
