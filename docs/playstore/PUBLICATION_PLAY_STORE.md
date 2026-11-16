# GANHO Forum : dossier de publication Google Play

Version du dossier 1.1 · 16 novembre 2026 · application `app.ganho.forum`, version **1.1.0 (code 2)** · minSdk 24 · langue de la fiche : français. Mise à jour du 16 novembre 2026 selon `MAJ_APRES_V1_1.md` (application et API v1.1 : signalement, blocage, suppression du compte dans l'application, profils, stories, recherche, partage).

Ce dossier réunit ce qu'il faut pour remplir la Play Console : textes de la fiche, visuels, déclarations, liste de ce qui reste à fournir. Documents liés (même dossier) : `PERMISSIONS.md`, `DATA_SAFETY.md`, `SIGNATURE_ET_VERSIONS.md`, `BUILD_AAB_WINDOWS.md`, `CHECKLIST_PUBLICATION.md`. La fiche Word `Fiche-publication-Play-Store-GANHO-Forum.docx` est **générée** à partir de ce fichier (`build_fiche_docx.py`).

> **Avertissement interne (ne figure pas sur les pages publiques).** Ce dossier décrit le fonctionnement constaté dans le code ; il **ne remplace pas un avis juridique**. Les déclarations (Sécurité des données, classification, public cible) engagent le titulaire du compte développeur : elles doivent être relues par l'association et, idéalement, par un conseil juridique avant l'envoi.

> **État honnête du projet (mise à jour v1.1, 16 novembre 2026).** Le code Flutter (`lib/`) est écrit : 5 onglets, signalement, blocage, suppression du compte, profils, stories, recherche, partage (`README.md` du projet : 90 tests ; `docs/AUDIT_FIDELITE_MOBILE.md`, passe v1.1). **Aucune étape de build Android n'a été exécutée de bout en bout** (pas de `flutter build appbundle`, licences Android non acceptées), **aucun AAB n'existe**, **aucune capture NATIVE n'existe** (les captures fournies sont un rendu web de l'application, auteurs fictifs), **l'application n'a jamais tourné sur Android** (partage natif, ouverture des vidéos, manifeste fusionné non vérifiés). Côté serveur, l'API v1.1 et la politique de confidentialité mise à jour (section 9) sont prêtes mais **pas encore déployées** (`DEPLOIEMENT.md`, annexe E bis). Les points marqués « À CONFIRMER » ou « À FOURNIR » ne sont pas réglés.

## 1. Où en est-on

| Élément | État |
|---|---|
| Compte développeur Google Play (25 USD, paiement unique) | **À fournir par le client** (type personnel ou organisation à décider, voir §13) |
| Identité légale, adresse postale, e-mail public, téléphone | **À fournir / à confirmer** (§3) |
| Keystore d'upload | **Créé** (`keystore/ganho-forum-upload.jks`, alias `upload`) ; à sauvegarder hors du poste (`SIGNATURE_ET_VERSIONS.md`) |
| Fichier AAB signé | **Non produit** : build jamais exécuté de bout en bout (`BUILD_AAB_WINDOWS.md`) |
| Textes de la fiche | Rédigés ci-dessous, **longueurs contrôlées par script** (§4) |
| Icône 512 × 512 | `assets/icon-512.png` : **icône de lancement réelle** de l'application (tuile à spectre de couleurs, générée par `tool/make_assets.py`, copie dans `ressources/icone-lancement-512.png`). Les contrôles du kit passent tous à la dernière exécution (zone de sécurité de 80 % et contraste compris ; les 2 échecs signalés avant la v1.1 n'apparaissent plus) ; **validation du client toujours à obtenir** |
| Image de présentation 1024 × 500 | **Produite** par `build_playstore.py` (v2 : logo monochrome blanc, slogan, deux écrans de l'application ; la v1 de `build_visuels.py` est archivée dans `assets/archives/`) ; à faire valider |
| Captures téléphone 1080 × 1920 (8 produites, 2 minimum ; jeu v1.1 : fil, éducation, fiche, BD, alerte, profil à onglets, signalement, mode nuit) | **Produites** par `build_playstore.py` à partir de captures de l'application Flutter réelle **rendue en web (Chrome), PAS en natif Android** ; **à reprendre sur émulateur avant soumission si Google l'exige** (§5, `GUIDE_VISUELS_PLAY_STORE.md`). Logo arc-en-ciel visible dans l'application : variante discrète fournie (arbitrage client, §2) |
| Contrôles automatiques des visuels | `assets/rapport-controles.json` : voir le résultat de la dernière exécution de `build_playstore.py` (16/11/2026, jeu v1.1 : **132 sur 132** passés pour le jeu principal, **117 sur 117** pour la variante discrète, code de sortie 0) |
| Politique de confidentialité | Page publique `https://forum.ganho.app/privacy_policy` ; la section 9 « Application mobile » est rédigée dans le code (16/11/2026) mais **pas encore en ligne** : à déployer, puis à faire relire par le client et le juriste (écart n° 1, §12) |
| Suppression de compte | **Dans l'application** (Profil › Réglages › Supprimer mon compte, mot de passe requis, `DELETE me`, purge locale) **et** sur le site (`/settings/delete`, connexion requise). **Page web PUBLIQUE** (sans connexion) : `https://forum.ganho.app/supprimer-mon-compte`, créée côté forum, à déployer (écart n° 2, §12) |
| Signalement et blocage de contenu dans l'application | **Livrés dans l'application 1.1.0 et l'API v1.1** (menu « ⋯ » d'une publication et d'un profil, 7 motifs, Réglages › Personnes bloquées). **Reste : déployer l'API v1.1 sur le serveur** et tester sur appareil (écart n° 3 fermé côté code, §12) |
| Compte de test pour les examinateurs | **À fournir par le client** (§9) |
| Test fermé 12 testeurs / 14 jours | **À prévoir** si le compte est personnel et récent (§13) |

## 2. Choix de discrétion

Le public est vulnérable : une fiche Play reste dans l'historique du compte Google et son icône s'affiche sur l'écran d'accueil du téléphone.

1. **Nom visible neutre** : « GANHO Forum » (le libellé installé sur le téléphone est déjà `GANHO Forum`, `res/values/strings.xml`). Aucun mot stigmatisant, aucune mention de violences ou de sigle d'identité dans le nom, la description courte ou le premier paragraphe de la description longue.
2. **Aucun drapeau, aucun arc-en-ciel** dans l'image de présentation : logo monochrome blanc, fond nuit/violet de la charte. (Le logo couleur de GANXÔ contient un dégradé arc-en-ciel : il n'est volontairement pas utilisé sur la fiche. **À arbitrer par le client** : la discrétion contre la reconnaissance de la marque.)
3. **Aucun visage, aucune photo** de personnes (ni dans l'image de présentation, ni dans les captures : choisir des écrans sans avatar ni photo, voir §5). Les visages du site `/guest` sont des aperçus iStock sans licence : ne jamais les reprendre.
4. **Pas de promesse d'anonymat absolu.** Le texte dit que l'alerte peut se faire sans compte et que l'e-mail et le téléphone sont facultatifs ; il ne dit jamais « 100 % anonyme » ni « intraçable ». L'adresse IP est vue par le serveur, l'identifiant de l'appareil est transmis : voir `DATA_SAFETY.md`.
5. **Rappel utile sans formule interdite** : la description précise que l'application ne remplace pas les secours ni les services de protection locaux. La formule « n'est pas un service d'urgence » n'est employée **nulle part** (règle du client). Écrire « LGBTQ », jamais « LGBTQIA+ ».
6. **Écrans sensibles** : ne pas montrer dans les captures un texte d'alerte réel ; utiliser des données de démonstration fictives.

## 3. Identité de la fiche

| Champ | Valeur |
|---|---|
| Nom de l'application (30 caractères max) | <!--DEBUT:nom-->GANHO Forum<!--FIN:nom--> |
| Identifiant (`applicationId`) | `app.ganho.forum` (définitif une fois publié) |
| Version | **1.1.0, `versionCode` 2** (`version: 1.1.0+2` dans `pubspec.yaml` et `AppConfig.appVersion`). Rien n'a encore été envoyé à Google : le premier envoi peut rester `+2` (`SIGNATURE_ET_VERSIONS.md` §6) |
| Catégorie | **Réseaux sociaux** (repli : Style de vie). Éviter « Santé et remise en forme » (déclaration de santé plus lourde ; l'application informe et oriente, elle ne soigne pas) |
| Étiquettes (tags) | Communauté, Forum, Entraide (3 à 5 selon la console) |
| Tarif | **Gratuite**. Aucune publicité, aucun achat intégré |
| E-mail public de contact | `contact@ganho.app` (adresse déjà publiée dans la politique de confidentialité du site ; **à confirmer** comme adresse publique de la fiche : elle sera visible sur Google Play) |
| Site web | `https://forum.ganho.app/` (à confirmer ; alternative `https://ganho.app/`) |
| Téléphone | Facultatif ; laisser vide |
| Responsable / titulaire | Association Bénin Synergies PLUS (BESYP), Abomey-Calavi, Quartier DJADJO, Bénin (d'après les pages légales du site). **Nom légal exact, forme juridique, adresse postale complète : À FOURNIR par le client** (Google les demande et, pour les comptes organisation, les vérifie ; pour les comptes personnels non commerciaux l'adresse peut être affichée sur la fiche) |
| Politique de confidentialité (URL) | `https://forum.ganho.app/privacy_policy` (route vérifiée dans `forumganho/.htaccess` : `^privacy_policy(\/|)$ -> index.php?app=stat_pages&page=privacy_policy`). **À mettre à jour avant dépôt** (§12 écart n° 1) |
| URL de suppression de compte | `https://forum.ganho.app/supprimer-mon-compte` (page publique sans connexion, à déployer avant l'envoi ; `/settings/delete` reste le chemin connecté du site) |
| Pays de distribution | Bénin au minimum ; **choix final du client** (voir §11 : la distribution mondiale expose des personnes dans des pays où la loi est hostile) |
| Langue de la fiche | Français (France) ; ajouter le français (Bénin) n'est pas possible comme langue distincte dans la console : une seule fiche en français |

## 4. Textes de la fiche (français)

Les longueurs sont contrôlées par `build_fiche_docx.py` (le script échoue si une limite est dépassée).

### Nom (30 caractères max)

<!--DEBUT:nom2-->GANHO Forum<!--FIN:nom2-->

### Description courte (80 caractères max)

<!--DEBUT:court-->Forum GANHO : échanger, s'informer, lire des BD et envoyer une alerte VBG.<!--FIN:court-->

### Description longue (4 000 caractères max)

<!--DEBUT:long-->
GANHO Forum est l'application du forum de l'association GANHO (Bénin Synergies PLUS, Abomey-Calavi, Bénin). Elle vous permet de retrouver la communauté, de vous informer et, si vous le souhaitez, de signaler une situation de violence basée sur le genre (VBG), dans un cadre bienveillant et modéré. Toutes les personnes sont les bienvenues, quelle que soit leur identité ou leur orientation, y compris les personnes LGBTQ.

CE QUE VOUS POUVEZ FAIRE

• Suivre le fil du forum : lire les publications de la communauté (texte, images, vidéos, sondages), les ouvrir, y répondre, les aimer et en partager le lien.
• Publier : partager un message texte, dans le respect des règles du forum. Un système de mots interdits et une équipe de modération veillent à la bienveillance des échanges.
• Signaler et bloquer : signalez une publication ou un profil (harcèlement, haine, violence, contenu sexuel, spam, usurpation) depuis le menu « ⋯ », et bloquez une personne. Vous retrouvez et modifiez la liste des personnes bloquées dans les réglages.
• Découvrir : consulter des profils avec leurs publications, médias et mentions j'aime, voir les stories, rechercher des personnes et des publications.
• Vous informer : des fiches éducatives claires sur les droits, la santé, la sécurité numérique et le bien-être, avec une sélection « à la une », à lire quand vous voulez.
• Lire des bandes dessinées : des histoires courtes avec bulles de conversation (ce qui est dit, pensé et ressenti) pour comprendre des situations de violences numériques ou de harcèlement.
• Créer une alerte VBG : décrivez ce qui s'est passé et choisissez une catégorie. Un compte n'est pas nécessaire. L'adresse e-mail et le téléphone sont facultatifs, à donner seulement si vous voulez être recontacté·e.
• Suivre vos alertes : consultez les messages de l'équipe et répondez depuis l'application.
• Retrouver votre profil et vos notifications, et supprimer votre compte depuis l'application.

VOS DONNÉES, EN CLAIR

• La connexion se fait avec le compte que vous avez créé sur le site du forum (forum.ganho.app), où se fait aussi l'inscription. Vous pouvez supprimer votre compte à tout moment depuis l'application (Profil, Réglages, Supprimer mon compte) : vos publications, messages et données de compte sont alors effacés. Les alertes déjà transmises à l'équipe restent traitées par l'association selon sa politique de confidentialité.
• L'application ne contient ni publicité, ni achat intégré, ni outil de pistage ou de mesure d'audience tiers.
• Elle n'utilise ni votre position, ni votre appareil photo, ni vos fichiers, ni vos contacts. Le partage envoie seulement le lien public d'une publication à l'application que vous choisissez.
• Les échanges avec nos serveurs sont chiffrés (HTTPS). Votre session est conservée de façon chiffrée sur le téléphone.
• Un identifiant propre à l'application est généré sur votre téléphone pour faire fonctionner la session et le suivi de vos alertes ; ce n'est pas l'identifiant publicitaire de l'appareil.
• Soyez prudent·e : aucun outil numérique ne garantit un anonymat absolu. Votre adresse IP est visible de nos serveurs, et toute personne qui a accès à votre téléphone peut voir l'application. Pensez à verrouiller votre téléphone et à fermer votre session sur un appareil partagé.

IMPORTANT

GANHO Forum ne remplace ni les secours, ni les forces de l'ordre, ni les services de santé ou de protection de votre localité. Si vous êtes en danger immédiat, contactez en priorité les secours ou une personne de confiance près de vous. Les contenus éducatifs informent mais ne remplacent pas l'avis d'un·e professionnel·le.

À PROPOS

L'application est proposée gratuitement par l'association BESYP pour le projet GANHO. Elle s'adresse aux personnes de 18 ans et plus. Pour toute question : contact@ganho.app.
<!--FIN:long-->

### Notes de version (500 caractères max, version 1.1.0)

<!--DEBUT:notes-->
Signalez un message ou un profil, bloquez une personne, supprimez votre compte depuis l'application. Profils avec leurs publications, stories, recherche, partage de liens, et contenus éducatifs « à la une ».
<!--FIN:notes-->

Texte repris de `MAJ_APRES_V1_1.md` §5. **Aucune version 1.0.0 n'ayant été envoyée**, le premier envoi est publiquement la première version : si le client préfère des notes de lancement, utiliser à la place (314 caractères, à saisir à la main, non contrôlé par le script) : « Première version de GANHO Forum : fil du forum, profils, stories, recherche, signalement et blocage, fiches éducatives, bandes dessinées avec bulles, alertes VBG sans compte, liste de notifications. Suppression du compte depuis l'application. Connexion avec votre compte du forum (inscription sur forum.ganho.app). »

**Contrôles de contenu faits à la rédaction** : aucune occurrence de « service d'urgence », de « LGBTQIA+ », de « anonyme » sans nuance, de « sécurisé à 100 % ». Le terme « VBG » est explicité dans le corps du texte ; la description courte l'emploie car l'espace manque (à relire par le client : la mention de violences dans la description courte réduit la discrétion ; **variante plus discrète** : « Forum GANHO : échanger, s'informer, lire des BD et trouver de l'aide. »).

> Si une fonction annoncée (publier, aimer, répondre, signaler, bloquer, supprimer le compte, stories, recherche, partage, notifications, profil) n'existe pas dans la version envoyée à Google, **retirer la ligne correspondante** : Play sanctionne une fiche qui décrit des fonctions absentes. Relu avec le code de la version 1.1.0 (README du projet) : toutes les fonctions citées existent dans `lib/`, mais le partage natif, les stories (lecture seule) et la lecture des vidéos (ouverture dans le navigateur) n'ont pas été exercés sur Android.

## 5. Visuels

| Visuel | Dimensions et règles Play | État |
|---|---|---|
| Icône de la fiche | PNG 32 bits, **512 × 512**, 1 Mo max, carré plein sans coins arrondis ni ombre (Google applique son masque) | `assets/icon-512.png` (icône de lancement ; contrôles du kit tous passés, validation du client à obtenir) |
| Image de présentation (feature graphic) | PNG ou JPEG 24 bits, **1024 × 500**, 15 Mo max, sans transparence | `assets/feature-graphic-1024x500.png` (produite par `python build_playstore.py`) |
| Captures d'écran téléphone | **2 minimum, 8 maximum**, PNG ou JPEG 24 bits, côté court 320 px minimum, côté long 3840 px maximum, rapport côté long / côté court ≤ 2. Format recommandé : **1080 × 1920** (9:16) ; les 4 premières servent à la recommandation (promotion) sur les téléphones | `assets/screenshots/01-fil.png` à `08-nuit.png` (jeu v1.1, tableau ci-dessous) : **captures web, non natives, auteurs fictifs** ; à reprendre sur émulateur si Google l'exige (procédure ci-dessous) |
| Captures tablette 7 et 10 pouces | Facultatives (nécessaires pour être mis en avant sur tablette) | Non prévues en v1 |
| Vidéo promotionnelle | Facultative (URL YouTube) | Non prévue |

### Jeu de 8 captures (version 1.1.0)

| # | Fichier produit | Source (`sources/`) | Rôle dans le récit |
|---|---|---|---|
| 01 | `01-fil` | `04-accueil-fil` | Le fil de la communauté |
| 02 | `02-education` | `08-education-liste` | Des fiches pour comprendre |
| 03 | `03-fiche` | `09-education-fiche` | Lire à son rythme |
| 04 | `04-bd-bulles` | `11-bd-lecteur-bulles` | BD à bulles de conversation |
| 05 | `05-alerte` | `13-alerte-chat` | Alerte guidée |
| 06 | `06-profil` | `21-profil-onglets` | **Nouveau** : profil, onglets Publications / Médias / J'aime |
| 07 | `07-signaler` | `22-menu-signaler` | **Nouveau** : signaler et bloquer (récit « contenu généré par les utilisateurs » de la politique Play) |
| 08 | `08-nuit` | `10-bd-liste-nuit` | Mode nuit |

Retirées du jeu (conservées dans `assets/archives/`) : « Mes alertes » (écran vide, peu parlant) et « Pas à pas » (redondante avec la BD). Disponibles en réserve dans `sources/` : `22b-signalement-motifs` (7 motifs), `23-stories` (visionneuse), `24-education-a-la-une`, `15-mes-alertes`, `12-bd-pas-a-pas`. Ce sont comme les autres des rendus web avec personnages fictifs (aucune vraie donnée : vérifié, voir `GUIDE_VISUELS_PLAY_STORE.md` §1 bis).

### Procédure pour les captures natives (émulateur Android, avant soumission)

État actuel : 8 captures (jeu v1.1) produites par `build_playstore.py` (`GUIDE_VISUELS_PLAY_STORE.md`) depuis l'application Flutter compilée en web ; elles ne sont **pas** natives Android. Pour les remplacer : suivre les étapes ci-dessous, déposer les PNG dans `sources/` sous les mêmes noms, passer `barre_etat.mode` à `recouvrir` dans `visuels.json` et relancer `build_playstore.py`.

1. Installer l'application release sur un émulateur Pixel (1080 × 1920 ou plus) ou un téléphone : `adb install -r app-release.apk` (APK obtenu avec `flutter build apk --release`) ou installation depuis la piste de test interne.
2. Utiliser un **compte de démonstration** et des données fictives. Pas d'avatar réel, pas de texte d'alerte réel, pas de vrai nom.
3. Capture : `adb exec-out screencap -p > capture-01.png` (depuis PowerShell, préférer `cmd /c "adb exec-out screencap -p > capture-01.png"` pour éviter l'altération des octets par la redirection PowerShell). Sur l'émulateur : bouton appareil photo de la barre latérale.
4. Redimensionner à 1080 × 1920 sans déformer (recadrer ou ajouter des marges de la couleur du fond), enregistrer en PNG 24 bits (sans canal alpha).
5. Écrans suggérés (choisir ceux **sans visage** ni donnée personnelle) : fil du forum, fiche éducative, lecteur de bande dessinée avec bulles, création d'alerte (formulaire vide ou texte fictif), profil d'un compte de démonstration avec ses onglets, menu « Signaler / Bloquer » d'une publication fictive. Éviter d'afficher la barre d'état avec des notifications personnelles (activer le mode démo : `adb shell settings put global sysui_demo_allowed 1`).
6. Ranger les fichiers dans `docs/playstore/sources/` (le générateur produit `assets/screenshots/`) ; les textes alternatifs sont dans `visuels.json` et à saisir dans la console.

## 6. Distribution et public cible

| Sujet | Valeur proposée |
|---|---|
| Tranche d'âge cible | **18 ans et plus** (consigne ; **à confirmer avec le client**). Ne pas cocher de tranche « moins de 13 », « 13-17 » ou « enfants » : cela déclencherait la politique « Familles » |
| Appel aux enfants | Non : aucun contenu conçu pour attirer les enfants |
| Publicités | Aucune (cocher « Non » dans « Contient des annonces ») |
| Achats intégrés | Aucun |
| Applications gouvernementales | Non |
| Applications de santé | Non (voir §8) |
| Identifiant publicitaire (Advertising ID) | **Non utilisé** : décocher dans la déclaration ; aucun SDK publicitaire. La permission `com.google.android.gms.permission.AD_ID` ne doit pas apparaître dans le manifeste fusionné : à vérifier sur l'AAB (`PERMISSIONS.md` §4) |
| Fonctionnalités financières | Aucune |
| Applications de rencontre | Non |

## 7. Suppression de compte (exigence Play)

Règle Play : si l'application permet de **créer un compte** (dans l'application, ou par un parcours externe vers lequel elle renvoie), elle doit proposer la suppression **dans l'application** et fournir **une URL web** publique, accessible sans réinstaller l'application, expliquant comment demander la suppression du compte et des données associées (champ « Suppression de compte » de la console, section Sécurité des données).

Situation de GANHO Forum à la version 1.1.0 :
- **Dans l'application (livré)** : Profil › Réglages › **Supprimer mon compte** → informations (ce qui est supprimé, ce qui est conservé), mot de passe, case de confirmation, bouton rouge → `DELETE me` → purge locale complète (jeton, identifiant d'appareil, file d'attente, brouillons, préférences, cache d'images) → retour à l'accueil. Les comptes administrateur ne se suppriment pas depuis l'application (403 `admin_account`, message affiché).
- **Côté serveur (contrat v1.1 §3, à vérifier en production après déploiement)** : compte, publications, réponses, « j'aime », abonnements, messages privés, signets, notifications, signalements faits, blocages, sessions web, **et** jetons, appareils et suivi d'alertes (`cl_mobile_*`) du compte. L'ancien écart « `cl_delete_user_data` ne purge pas `cl_mobile_*` » est **fermé par le contrat v1.1** (**non vérifié sur le serveur de production**).
- **Alertes** : les alertes déjà remises à `ganhovbg` **restent côté association** (durée de conservation de la politique de confidentialité, section 5) : la fiche, la politique et la page de suppression doivent le dire ; une suppression d'alerte se demande à `contact@ganho.app` (**à confirmer** par le client).
- **Page web PUBLIQUE de suppression.** `https://forum.ganho.app/supprimer-mon-compte` est créée côté forum (sans connexion) : suppression depuis l'application ou le site, demande par e-mail à `contact@ganho.app` (réponse sous 48 h, sans pièce d'identité), données supprimées et conservées avec leur durée, lien vers la politique de confidentialité. C'est cette adresse qu'il faut saisir dans la console. `/settings/delete` exige une connexion (visiteur redirigé vers la 404) et reste le chemin connecté. **À faire** : déployer la page, la vérifier dans un navigateur privé ; **à confirmer** par le client : le délai de réponse de 48 h.

## 8. Déclarations de contenu

### 8.1 Classification du contenu (questionnaire IARC)

À remplir avec l'adresse e-mail du titulaire, catégorie « Réseau social ou communication » (l'application contient du contenu généré par les utilisateurs et des échanges). Réponses prévues, **à relire au moment de répondre car le questionnaire évolue** :

| Question | Réponse proposée | Justification |
|---|---|---|
| Violence | Oui, **évoquée à visée éducative** (fiches et bandes dessinées sur les VBG, harcèlement, chantage) ; pas de violence graphique ni réaliste | Contenus éducatifs |
| Contenu sexuel | Non (aucune nudité, aucun contenu sexuel ; la sextorsion est abordée sous l'angle de la prévention) | À confirmer en relisant tous les contenus |
| Langage grossier | Non pour le contenu éditorial ; **contenu généré par les utilisateurs possible** (modéré) | UGC |
| Substances | Non | |
| Jeux d'argent | Non | |
| Contenu généré par les utilisateurs / interaction entre utilisateurs | **Oui, avec signalement et blocage dans l'application** : publications publiques, messages d'alerte avec l'équipe ; modération par mots interdits et équipe | §8.2 |
| Partage de la position | Non | Aucune permission de localisation |
| Achats numériques | Non | |

Résultat attendu : une classification de type « adolescents / 12+ ou 16+ » selon le système régional, avec avertissement « Interactions entre utilisateurs ». Vérifier que la classification obtenue est compatible avec le public déclaré (18 ans et plus : pas de contradiction, une classification plus basse est acceptée).

### 8.2 Contenu généré par les utilisateurs (UGC)

Exigence Play : une application avec du contenu généré par les utilisateurs doit proposer, **dans l'application** : (1) des conditions d'utilisation interdisant le contenu répréhensible ; (2) une modération efficace ; (3) **un moyen de signaler** le contenu ou l'utilisateur ; (4) **un moyen de bloquer** un utilisateur ; (5) des mesures contre les abus.

| Exigence | Site web | Application 1.1.0 / API v1.1 |
|---|---|---|
| Conditions d'utilisation | Oui (`/terms_of_use`) | **Lien visible** sur l'écran de connexion et dans les Réglages (`/terms_of_use`, `/privacy_policy`, `/cookies_policy`). Vérifier que les conditions interdisent expressément le contenu répréhensible (relecture juridique du client) |
| Modération (mots interdits, file de signalements, sanctions) | Oui (panneau d'administration : `moderation_queue`, `banned_words`) | Mots interdits appliqués à la publication (`banned_word`) ; **les signalements mobiles alimentent la file « Modération »** de l'admin (`/admin_panel/moderation_queue`, motif en tête du commentaire). Modération humaine ; **délai de traitement : à confirmer par le client** (à indiquer dans le formulaire Play) |
| **Signalement dans l'application** | Oui (`report_profile`) | **Oui (livré)** : menu « ⋯ » sur chaque publication et chaque profil, feuille de 7 motifs (harcèlement, haine, violence, contenu sexuel, spam, usurpation d'identité, autre) + détails facultatifs (500 caractères) ; confirmation, cas « déjà signalé » géré, action absente sur son propre contenu ; la publication signalée disparaît des listes. `POST posts/{id}/report`, `POST users/{id}/report` |
| **Blocage d'un utilisateur** | Oui (paramètres : comptes bloqués) | **Oui (livré)** : « Bloquer » (avec confirmation) depuis la publication et le profil ; Profil › Réglages › **Personnes bloquées** pour débloquer ; effet dans les deux sens côté serveur, contenus retirés immédiatement de l'écran. `POST/DELETE users/{id}/block`, `GET me/blocks` |
| Limitation de débit anti-abus | Oui | Oui (20 publications / 10 min ; signalement 10 / h par compte ; blocage 40 / h ; suppression 5 / h) |

**Écart n° 3 : fermé côté application et API** (code livré et testé contre le forum local avec des comptes jetables, `docs/AUDIT_FIDELITE_MOBILE.md`). **Il reste à déployer l'API v1.1 sur le serveur de production et à tester sur appareil** : tant que ce n'est pas fait, l'application publiée appellerait des routes absentes. Réponses IARC : « contenu généré par les utilisateurs : **oui, avec signalement et blocage** ».

Le bloc « Alerte VBG » n'est pas du contenu public : il n'est visible que de l'équipe et de la personne ; il n'entre pas dans l'UGC publique.

### 8.3 Applications santé et sensibles

- **Déclaration « Applications de santé »** : répondre **« Non »** : l'application ne propose ni suivi médical, ni diagnostic, ni donnée de santé structurée, ni fonction de santé mentale réglementée. Les fiches éducatives (dont certaines sur la santé et les droits) sont informatives. **À re-confirmer** si une fiche ou une fonction devient une aide médicale.
- **Applications de crise ou d'aide aux victimes** : Play n'a pas de catégorie dédiée, mais examine avec attention les applications qui se présentent comme un recours en cas de danger. D'où la mention explicite que l'application ne remplace pas les secours locaux, et l'absence de bouton « SOS » ou d'appel à un tiers dans la version 1.
- **Contenu sensible** : thèmes de violences abordés à visée éducative, sans images explicites.

### 8.4 Accès de l'application et instructions pour les examinateurs

La connexion exige un compte. Dans « Contenu de l'application > Accès à l'application », choisir « Tout ou partie de mon application est limité » et fournir :

- **Identifiant de test** : **À FOURNIR par le client** (compte réel de démonstration créé sur `forum.ganho.app`, sans donnée personnelle, sans droits d'administration).
- **Mot de passe de test** : **À FOURNIR par le client. Ne jamais l'écrire dans ce dépôt ni dans un document partagé** ; le saisir uniquement dans le champ de la console.
- **Instructions** (texte proposé) : « L'application se connecte au forum GANHO. Connectez-vous avec le compte de test fourni (écran de connexion). Le fil, les fiches éducatives et les bandes dessinées s'ouvrent après connexion. La création d'une alerte VBG ne nécessite pas de compte : ouvrez l'onglet Alerte, choisissez une catégorie, saisissez un message fictif et envoyez. L'inscription se fait sur forum.ganho.app (lien dans l'écran de connexion). Signaler et bloquer : sur une publication ou un profil, touchez le menu « ⋯ », puis « Signaler » (7 motifs) ou « Bloquer » ; les personnes bloquées se gèrent dans Profil, Réglages, Personnes bloquées. Supprimer le compte : Profil, Réglages, Supprimer mon compte (le compte de test fourni peut être supprimé ; ne pas le faire avant la fin de l'examen). Prière de n'envoyer que des messages fictifs. »
- Avertir l'équipe GANHO **avant** la revue : toute alerte de test envoyée par un examinateur arrive dans le circuit réel (`ganhovbg`, via le proxy du forum) ; prévoir de la marquer comme test et de la supprimer. Option : un compte de test dont les alertes sont redirigées vers un tableau interne, **à décider côté serveur**.

## 9. Sécurité des données, permissions, signature

- Formulaire « Sécurité des données » : voir `DATA_SAFETY.md` (tableau par type de données).
- Permissions : voir `PERMISSIONS.md`. Aucun changement de permission en 1.1.0 ; `POST_NOTIFICATIONS` est déjà retirée du manifeste (`tools:node="remove"`) ; `share_plus` n'ajoute aucune permission (à vérifier dans le manifeste fusionné du vrai build).
- Signature (App Signing by Google Play, clé d'upload) et versions : voir `SIGNATURE_ET_VERSIONS.md`.
- Build du paquet : voir `BUILD_AAB_WINDOWS.md`.

## 10. Cible d'API (targetSdk)

| Sujet | Constat |
|---|---|
| `targetSdk` du projet | `flutter.targetSdkVersion` = **36** pour Flutter 3.50.0 (lu dans `packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt` de l'installation locale) |
| Exigence Play | Recherche web du 16/11/2026 : à partir du **31 août 2026**, les nouvelles applications et mises à jour doivent cibler **Android 16 (API 36) ou plus** ([page d'aide Play Console](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)) ; le niveau suivant (API 37) est attendu en août 2027 d'après des guides tiers. **Vérifier la page officielle le jour du dépôt.** |
| Conclusion | Le `targetSdk` actuel satisfait l'exigence. À re-tester sur Android 16 : retour prédictif, affichage bord à bord (edge-to-edge obligatoire à partir de l'API 35) |
| `compileSdk` | 36 ; SDK présent localement : plateformes android-34 à 37, build-tools 36.0.0 |
| `minSdk` | 24 (Android 7.0) |

## 11. Pays et risques

La distribution dans un pays est un choix du client. Points de vigilance :

- Dans certains pays, détenir une application associée à la communauté LGBTQ ou aux VBG peut exposer la personne. La discrétion (nom neutre, aucun drapeau) réduit ce risque sans l'annuler. Ne jamais promettre l'anonymat absolu.
- Les règles de protection des données (RGPD pour l'Union européenne, loi béninoise) peuvent s'appliquer selon les utilisateurs ; faire relire politique de confidentialité et déclarations par un conseil juridique.
- Google Play permet d'ajouter ou de retirer un pays sans nouvelle version : commencer par le Bénin et élargir ensuite est possible.
- Les durées de réponse et les contacts locaux ne valent que pour le Bénin.

## 12. Écarts constatés (à traiter avant le dépôt)

| N° | Écart | Gravité | Qui |
|---|---|---|---|
| 1 | **Rédigé, à déployer** : la section 9 « Application mobile » de `privacy_policy/src/source.phtml` (16/11/2026) couvre identifiant d'appareil, jeton de 30 jours, IP et limitation de débit, contenu et alertes, absence de SDK, notifications, signaler / bloquer, suppression du compte, âge minimal. **Pas encore en ligne** ; relecture par le client et le juriste (durées de la section 5). **Incohérence à trancher** : la section 9 (et la section 8) fixe l'âge minimal à **15 ans**, alors que la fiche déclare un public de **18 ans et plus** | Bloquant tant que la page n'est pas en ligne : Play compare la politique à la déclaration | Client + juriste, puis équipe forum |
| 2 | **Fermé côté code** : suppression dans l'application livrée, purge `cl_mobile_*` prévue par le contrat v1.1 (à vérifier en production) et page web publique `/supprimer-mon-compte` créée. **Reste : la déployer** | Bloquant pour le champ « URL de suppression » | Équipe forum |
| 3 | **Fermé côté application et API** (signalement, blocage, liste des personnes bloquées, v1.1). **Reste : déploiement serveur** (`DEPLOIEMENT.md`, annexe E bis), test sur appareil, relecture des conditions et délai de traitement des signalements | Bloquant jusqu'au déploiement | Équipe forum |
| 4 | **Corrigé** : `POST_NOTIFICATIONS` est retirée du manifeste (`tools:node="remove"`, constaté le 16/11/2026) ; aucun push, aucune demande à l'exécution | Fermé | Fait |
| 4 bis | **Corrigé** : `lib/core/config.dart` définit `deleteAccountUrl = $siteBase/settings/delete` (https://forum.ganho.app/settings/delete, lien « Supprimer le compte » des paramètres du site) ; l'URL publique à saisir dans la console est `https://forum.ganho.app/supprimer-mon-compte` ; `signUpUrl` et `forgotPasswordUrl` pointent sur `/guest` | Mineur | Fait (à confirmer par le client) |
| 5 | `ACCESS_NETWORK_STATE` : aucun plugin de connectivité dans `pubspec.yaml` ; la permission n'est utile que si le code vérifie l'état du réseau | Mineur | Développeur Flutter |
| 6 | Le build n'a pas été exécuté (licences Android non acceptées, `flutter doctor` non vérifié) ; l'application n'a jamais tourné sur Android | Bloquant pour produire l'AAB | Utilisateur : `flutter doctor --android-licenses` |
| 7 | L'API alerte transmet le texte à `ganho.app` (proxy) : la déclaration de partage de données doit mentionner que l'alerte est traitée par le même responsable (pas de partage avec un tiers) | À confirmer | Client |
| 8 | Marque : l'application s'appelle « GANHO Forum » mais le logo et les pages portent « GANXÔ » | Cohérence de la fiche | Client |
| 9 | Captures web (non natives), aucun compte de test, âge 18+ non confirmé (et contradictoire avec les 15 ans de la politique, écart n° 1) | À fournir | Client |

## 13. Compte développeur et test fermé

- **Compte** : inscription à la Play Console, **25 USD** (paiement unique), vérification d'identité (pièce, adresse, téléphone, e-mail). Type **personnel** ou **organisation** : pour une association, le compte **organisation** (numéro D-U-N-S, justificatifs) est plus approprié et **n'est pas soumis** à l'exigence de test fermé d'après les sources consultées ; il demande plus de justificatifs. **Choix du client.**
- **Test fermé (comptes personnels créés après le 13 novembre 2023)** : avant de pouvoir demander l'accès à la production, **12 testeurs** doivent avoir rejoint un test fermé et y rester **14 jours consécutifs** (une désinscription peut relancer le décompte : prévoir une marge de testeurs). Recherche web du 16/11/2026 : règle toujours en vigueur (passée de 20 à 12 testeurs en décembre 2024), d'après des sources tierces ; **non vérifié sur l'aide officielle Play Console** (à re-vérifier dans la console le jour de l'ouverture : « Tableau de bord > Passer en production »).
- Planning réaliste : création du compte et vérification (quelques jours), test interne (immédiat), test fermé (14 jours minimum), examen Google de la première version (quelques jours à plus d'une semaine pour une première soumission).
- Les testeurs reçoivent un lien d'invitation (liste d'adresses Gmail ou groupe Google) ; leur fournir le compte de test et les consignes de confidentialité (messages fictifs).

## 14. Liste de ce qui reste à fournir ou à confirmer par le client

1. Compte développeur Google Play (25 USD), type de compte, identité légale, adresse postale, e-mail et téléphone publics.
2. Nom légal exact de l'association (BESYP) et de son représentant.
3. Public cible : **18 ans et plus** à confirmer (la politique dit 15 ans : à harmoniser) ; pays de distribution.
4. Compte de test pour les examinateurs (identifiant et mot de passe, à saisir dans la console seulement).
5. Déploiement de la politique de confidentialité mise à jour (section 9) et de la **page publique de suppression de compte** `/supprimer-mon-compte` (sans connexion).
6. Déploiement de l'API v1.1 sur le serveur (`DEPLOIEMENT.md`, annexe E bis) ; délai de traitement des signalements à annoncer ; relecture juridique des conditions (interdiction expresse du contenu répréhensible).
7. Validation juridique des déclarations (Sécurité des données, UGC, politique).
8. Validation de l'icône, de l'image de présentation et des textes (dont la description courte et son niveau de discrétion).
9. Testeurs pour le test fermé (12 personnes) si compte personnel.
10. Sauvegarde du keystore et des mots de passe dans un coffre (voir `SIGNATURE_ET_VERSIONS.md`).

## 15. Fiche Word et PDF

`python build_fiche_docx.py` lit ce fichier et produit `Fiche-publication-Play-Store-GANHO-Forum.docx` (et un PDF si LibreOffice est disponible) ; il vérifie les longueurs des textes, intègre l'image de présentation et l'icône. Fichiers de ce dossier :

| Fichier | Contenu |
|---|---|
| `PUBLICATION_PLAY_STORE.md` | Ce dossier |
| `PERMISSIONS.md` | Permissions réelles et justification |
| `DATA_SAFETY.md` | Formulaire Sécurité des données |
| `SIGNATURE_ET_VERSIONS.md` | Signature, versions, perte de clé |
| `BUILD_AAB_WINDOWS.md` | Produire l'AAB sous Windows |
| `CHECKLIST_PUBLICATION.md` | Liste de contrôle pas à pas |
| `build_fiche_docx.py` | Génère la fiche Word (+ PDF) |
| `PUBLICATION_PLAY_STORE.pdf` | Ce dossier en PDF (`build_pdf.py`) |
| `GUIDE_VISUELS_PLAY_STORE.md` | Méthode des visuels, limites (captures web), discrétion |
| `visuels.json` | Configuration des visuels (titres, alt, couleurs, sources) |
| `build_playstore.py`, `kit/` | Générateur unique et contrôles (kit copié de Xomiton) |
| `capturer_ecrans.py` | Refait les captures de l'application (build web + Playwright) |
| `build_pdf.py` | Génère `PUBLICATION_PLAY_STORE.pdf` et contrôle les accents |
| `build_visuels.py` | Génère la v1 archivée de l'image de présentation |
| `sources/`, `ressources/` | Captures de l'application ; logo, police, icône |
| `assets/` | Visuels produits, `rapport-controles.json`, `alternatives/`, `archives/` |
| `LISEZMOI.md` | Index du dossier |
