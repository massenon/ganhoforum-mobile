# GANHO Forum : formulaire « Sécurité des données » (Play Console)

Rédigé le 16 novembre 2026, **mis à jour pour l'application 1.1.0 (code 2) et l'API v1.1** (`MAJ_APRES_V1_1.md` §3) d'après : `forumganho/core/apps/mobile_v1/` (`lib.php`, `routes.php`, `routes_v11.php`), `forumganho/docs/mobile/API_FORUM_MOBILE.md` et `API_FORUM_MOBILE_V1_1.md`, `AndroidManifest.xml`, `pubspec.yaml` (dio, flutter_secure_storage, shared_preferences, url_launcher, uuid, **share_plus** ; **aucun SDK d'analytique, de publicité, de plantage ou de notification**), `README.md` du projet et `docs/AUDIT_FIDELITE_MOBILE.md`. Appels de l'application : `status`, `devices`, `auth/login|logout`, `me` (dont `DELETE me`, `me/blocks`), `feed`, `posts` (dont `report`), `like`, `users/{id}` (profil, publications, `report`, `block`), `stories`, `search`, `notifications`, `education`, `comics`, `alerts` et messages d'alerte ; **aucun** appel `me/push-token` ; aucun domaine autre que `forum.ganho.app`. **Relire ce tableau avec le code final avant l'envoi** (le code Flutter n'a jamais tourné sur Android). Ce document ne remplace pas un avis juridique ; **la politique de confidentialité doit dire la même chose** (sa section 9 « Application mobile » est rédigée mais pas encore en ligne : écart n° 1 du dossier).

## 1. Réponses aux questions générales

| Question | Réponse |
|---|---|
| L'application collecte-t-elle ou partage-t-elle des types de données utilisateur obligatoires ? | **Oui** |
| Toutes les données collectées sont-elles chiffrées en transit ? | **Oui** : HTTPS uniquement (`usesCleartextTraffic=false`, `network_security_config.xml`) ; vérifier que `forum.ganho.app` a un certificat valide et que le serveur redirige vers HTTPS |
| Les utilisateurs peuvent-ils demander la suppression de leurs données ? | **Oui** : suppression du compte **dans l'application** (Profil › Réglages › Supprimer mon compte, mot de passe requis) **et** par URL web (§4) ; alertes déjà remises à l'association : sur demande à `contact@ganho.app` (**à confirmer**) |
| L'application suit-elle la politique Familles de Google Play ? | Non applicable (public 18 ans et plus) |
| Examen de sécurité indépendant (MASA) ? | Non |
| Partage de données avec des tiers ? | **Non** : les données restent chez l'association (forum `forum.ganho.app` et service d'alerte `ganho.app`). Les prestataires qui traitent les données **pour le compte** de l'association (hébergeur TrueHost, envoi d'e-mails) ne comptent pas comme « partage » selon la définition de Google (traitement par un prestataire de service) ; **à faire valider par le juriste** |

## 2. Tableau par type de données

Légende : « Collectée » = envoyée hors de l'appareil. « Partagée » = transférée à un tiers. « Obligatoire » = l'utilisateur ne peut pas refuser la collecte sans renoncer à la fonction.

| Catégorie Play / type | Collectée | Partagée | Éphémère | Obligatoire / facultative | Finalités à cocher | Commentaire (source dans le code) |
|---|---|---|---|---|---|---|
| **Informations personnelles > Adresse e-mail** | Oui | Non | Non | Compte : obligatoire (créé sur le site ; l'application l'utilise comme identifiant de connexion) ; alerte : **facultative** | Fonctionnalités de l'application ; Gestion de compte ; Communications du développeur (réponse à l'alerte) | `POST auth/login {identifier}` ; `POST alerts {email?}` ; une alerte sans e-mail utilise une adresse technique `*.invalid` créée côté serveur |
| **Informations personnelles > Nom** (pseudo, nom affiché) | Oui | Non | Non | Obligatoire pour le compte | Fonctionnalités ; Gestion de compte | `GET me` renvoie pseudo et nom, visibles des autres membres selon la confidentialité choisie |
| **Informations personnelles > Numéro de téléphone** | Oui, **seulement si l'utilisateur le saisit** dans une alerte | Non | Non | **Facultative** | Fonctionnalités (permettre à l'équipe de rappeler) | `POST alerts {phone?}` |
| **Informations personnelles > Identifiants utilisateur** (identifiant de compte, pseudo) | Oui | Non | Non | Obligatoire pour le compte | Fonctionnalités ; Gestion de compte ; Sécurité, prévention de la fraude | Jeton lié à `user_id` (`cl_mobile_tokens`) |
| **Mot de passe** | Oui (envoyé à la connexion ; stocké **haché** côté site, jamais en clair ; **non conservé** dans l'application) | Non | **Oui** pour l'application (non stockée sur le téléphone) | Obligatoire pour le compte | Gestion de compte ; Sécurité | Play n'a pas de ligne dédiée aux mots de passe ; les déclarer sous « Informations personnelles > Autres informations » ou les couvrir par « Identifiants utilisateur » : **à trancher** (la plupart des applications le font via Identifiants utilisateur) |
| **Messages > Autres messages dans l'application** | Oui | Non | Non | Facultative (échanges d'alerte) | Fonctionnalités | `POST alerts` (texte de l'alerte), `POST alerts/{ticket}/messages` ; traité par l'équipe du service d'alerte `ganho.app` |
| **Activité dans l'application > Autre contenu généré par les utilisateurs** | Oui | Non (visible des autres membres : voir note) | Non | Facultative | Fonctionnalités ; **Sécurité, modération** (v1.1) | `POST posts` (publications et réponses, visibles publiquement ou selon la confidentialité) ; **v1.1 : signalements** `POST posts/{id}/report` et `POST users/{id}/report` : identifiant de la publication ou du compte, **motif choisi dans une liste fermée de 7** et détails libres facultatifs (500 caractères), stockés par le forum pour la modération (file « Modération » de l'admin). Note : la visibilité publique d'un message publié n'est pas un « partage avec un tiers » au sens Play, mais la politique doit l'expliquer |
| **Activité dans l'application > Interactions avec l'application** | Oui | Non | Non | Facultative | Fonctionnalités ; Sécurité, modération | « J'aime » (`POST posts/{id}/like`), consultation du fil, des profils et des stories ; **v1.1 : liste des comptes bloqués** (`POST/DELETE users/{id}/block`, `GET me/blocks`), stockée côté serveur, liée au compte (même catégorie : activité dans l'application) |
| **Appareil ou autres identifiants > ID de l'appareil** | Oui | Non | Non | Obligatoire (session et suivi des alertes) | Fonctionnalités ; Sécurité, prévention de la fraude | **UUID généré par l'application** (`uuid`), envoyé en `X-Device-Id`, stocké en table `cl_mobile_devices`. **Ce n'est ni l'identifiant publicitaire ni un identifiant matériel** (Play le classe néanmoins ici : le déclarer) |
| **Appareil ou autres identifiants > adresse IP** | Oui, côté serveur (non envoyée volontairement par l'application) | Non | Non | Obligatoire (inhérent à toute requête réseau) | Sécurité, prévention de la fraude (limitation de débit, journaux) | `mv1_ip()` ; limites 30 / 15 min par IP à la connexion, 15 / h par IP pour les alertes ; durée de conservation des journaux : 12 mois selon la politique actuelle. **Play range l'IP selon les cas sous « Appareil ou autres identifiants » ; le déclarer par prudence** |
| Informations personnelles > Adresse, race ou origine ethnique, orientation sexuelle ou autre, croyances | **Non collectées de façon structurée.** Attention : un message libre peut contenir ces informations ; ne pas les déclarer comme « collectées » mais l'indiquer dans la politique (le texte libre d'une alerte ou d'une publication relève de la responsabilité de la personne) | Non | | | | À faire valider par le juriste (la question « orientation sexuelle » porte sur la collecte **demandée** ou **déduite** par l'application ; ici aucun champ ne la demande) |
| Informations financières, santé et forme physique | Non | | | | | Aucun champ ni capteur de santé |
| **Partage de lien** (v1.1, `share_plus`) | **Non** (rien n'est envoyé à GANHO ni à un tiers par l'application) | Non | | | | L'action « Partager » transmet seulement l'adresse publique d'une publication (`url`, jamais pour une publication non publique) à l'application choisie par la personne via la feuille de partage du système ; elle n'ajoute aucune permission Android. Ce n'est pas un « partage de données » au sens du formulaire Play, mais la politique peut le mentionner |
| Position (approximative, précise) | **Non** | | | | | Permissions retirées du manifeste |
| Contacts | Non | | | | | |
| Photos et vidéos, fichiers et documents, enregistrements audio | **Non** (aucun envoi de média : l'API ne le permet pas) | | | | | L'application **affiche** des images, des affiches de vidéo et des liens audio et vidéo ; les vidéos et l'audio s'ouvrent dans le navigateur (`url_launcher`) : aucune permission média |
| Historique de navigation web | Non | | | | | |
| **Activité dans l'application > Historique des recherches dans l'application** (v1.1) | **Oui, par prudence** : le texte cherché (2 à 80 caractères, `GET search?q=`) est envoyé au serveur | Non | **Oui** si le serveur ne le conserve pas | Facultative (fonction de recherche) | Fonctionnalités | **Aucun historique local** (l'application ne mémorise pas les recherches). **À vérifier côté serveur** : le contrat v1.1 n'indique pas si le journal conserve la requête ; si oui, déclarer « non éphémère » et le dire dans la politique |
| Informations sur l'application et ses performances (plantages, diagnostics) | **Non** : aucun SDK de rapport de plantage (pas de Firebase Crashlytics) | | | | | À re-déclarer si Crashlytics est ajouté |
| Autres données collectées automatiquement | Version de l'application et plateforme (`POST devices {platform, app_version}`) | Non | Non | Obligatoire | Fonctionnalités ; Analytique **non** (usage technique : compatibilité, version minimale) | À rattacher à « Appareil ou autres identifiants » ou « Informations sur l'application » : **à trancher** |
| Jeton de notification (FCM) | **Non** (aucun push en 1.1.0) | | | | | La route `POST me/push-token` existe mais n'est pas utilisée par l'application tant que Firebase n'est pas intégré |

## 3. Pratiques de sécurité à cocher

| Pratique | Valeur |
|---|---|
| Données chiffrées en transit | Oui |
| Possibilité de demander la suppression des données | Oui |
| Données collectées uniquement chez nous, jamais vendues, jamais utilisées pour la publicité, l'analytique ou le profilage | Oui (aucun nouveau SDK en 1.1.0 ; `share_plus` n'est ni analytique ni publicitaire ; à re-vérifier avant l'envoi) |
| Stockage sur l'appareil | Jeton de session dans le stockage sécurisé (`flutter_secure_storage` : Android Keystore) **ainsi que l'UUID d'appareil** (`lib/core/storage/session_store.dart`, clés `gn_token`, `gn_token_exp`, `gn_device_id`) ; préférences non sensibles (par exemple `device_registered`) dans `shared_preferences` ; pas de sauvegarde cloud (`allowBackup=false`) |
| Jeton côté serveur | Haché (SHA-256), 30 jours glissants, révocable ; connexion verrouillée par appareil (`X-Device-Id`) |

## 4. Suppression des données (champ de la console)

- **Dans l'application (livré en 1.1.0)** : Profil › Réglages › **Supprimer mon compte** (informations, mot de passe, confirmation, `DELETE me`, purge locale complète). Réponse « Oui » à la suppression à la demande : **in-app + URL web**.
- **URL à saisir** : `https://forum.ganho.app/supprimer-mon-compte` (page publique, sans connexion, créée côté forum ; à déployer avant l'envoi). `/settings/delete` exige une connexion (visiteur redirigé vers la 404, vérifié le 16/11/2026) : ne pas la saisir dans la console.
- **Deux types de suppression** à décrire : compte (immédiat, depuis l'application avec mot de passe, ou sur le site) et alertes déjà remises à l'association (**elles restent côté association** selon la durée de conservation de la politique, demande de suppression à `contact@ganho.app`, **à confirmer** ; conservation légale éventuelle).
- **Supprimé côté serveur** (contrat v1.1 §3) : compte, publications, réponses, « j'aime », abonnements, messages privés, signets, notifications, signalements faits, blocages, sessions web, **ainsi que jetons, appareils et suivi d'alertes (`cl_mobile_*`)**. L'ancien écart « les tables `cl_mobile_*` ne sont pas purgées » est **fermé par le contrat v1.1 ; à vérifier sur le serveur de production** après déploiement. **Conservés** : les éventuelles traces de modération strictement nécessaires à la sécurité et les passages cités par d'autres membres (politique, section 9).
- Les comptes administrateur ne se suppriment pas depuis l'application (403 `admin_account`).
- Option Play « supprimer certaines données sans supprimer le compte » : non proposée.

## 5. Cohérence à vérifier avant l'envoi

1. La politique de confidentialité mentionne : identifiant d'appareil, jeton, adresse IP (journaux), alerte (texte, e-mail, téléphone facultatifs), durée de conservation du jeton, contact, suppression.
2. L'AAB ne contient pas d'ID publicitaire (voir `PERMISSIONS.md` §4).
3. Le code Flutter final n'appelle aucun domaine autre que `forum.ganho.app` (recherche des URL dans `lib/`).
4. **Signalement (livré en 1.1.0)** : il envoie l'identifiant de la publication ou du compte, un motif d'une liste fermée et un texte libre facultatif (500 caractères) ; rien de nouveau comme type de données (déjà « contenu généré » et « identifiants »), mais **les finalités incluent « sécurité, modération »**. Le blocage (liste côté serveur) relève de « activité dans l'application ». La **recherche** (§2) est à re-vérifier côté serveur. Le **partage** n'envoie rien à GANHO.
5. Toute mise à jour qui change la collecte exige de **mettre à jour ce formulaire avant** de publier la version.
