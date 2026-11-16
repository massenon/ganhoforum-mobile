# Mise à jour du dossier Play Store après l'API v1.1 (application 1.1.0, versionCode 2)

Rédigé le 16 novembre 2026. L'application consomme désormais l'API v1.1 (`forumganho/docs/mobile/API_FORUM_MOBILE_V1_1.md`). Ce fichier liste **ce que la fiche, la Sécurité des données, les permissions et le guide doivent refléter**. Les documents d'origine (`PUBLICATION_PLAY_STORE.md`, `DATA_SAFETY.md`, `PERMISSIONS.md`, `CHECKLIST_PUBLICATION.md`, fiche et guide Word/PDF) n'ont **pas** été réécrits ici : à reporter par la personne qui prépare la soumission.

> **Report effectué le 16 novembre 2026** dans `PUBLICATION_PLAY_STORE.md`, `DATA_SAFETY.md`, `PERMISSIONS.md`, `SIGNATURE_ET_VERSIONS.md`, `CHECKLIST_PUBLICATION.md`, `BUILD_AAB_WINDOWS.md`, `GUIDE_VISUELS_PLAY_STORE.md`, `visuels.json` (jeu de 8 captures v1.1), la fiche Word/PDF, le dossier PDF et le guide Word/PDF. Restent les points du §7.

## 1. Contenu généré par les utilisateurs (UGC) : écart n° 3 fermé côté application

| Exigence Play | Dans l'application 1.1.0 |
|---|---|
| Moyen de **signaler** un contenu | Menu « ⋯ » sur chaque publication et sur chaque profil → feuille avec 7 motifs (harcèlement, haine, violence, contenu sexuel, spam, usurpation d'identité, autre) + détails facultatifs (500 caractères). Confirmation claire, cas « déjà signalé » géré, action absente sur son propre contenu. La publication signalée disparaît des listes de la personne. |
| Moyen de **bloquer** | « Bloquer » (avec confirmation) depuis la publication et depuis le profil ; **Profil › Réglages › Personnes bloquées** pour débloquer. Effet dans les deux sens côté serveur ; contenus retirés immédiatement de l'écran. |
| Modération effective | File « Modération » de l'admin du forum (`/admin_panel/moderation_queue`) alimentée par les signalements mobiles, motif en tête du commentaire. À rappeler dans le formulaire Play (« modération humaine, délai de traitement : à confirmer par le client »). |
| Conditions d'utilisation | Lien visible sur l'écran de connexion et dans Réglages (`/terms_of_use`, `/privacy_policy`, `/cookies_policy`). Vérifier que les conditions interdisent expressément le contenu répréhensible (relecture juridique du client). |

À mettre à jour dans les documents : `PUBLICATION_PLAY_STORE.md` §8.2 et tableau d'écarts (ligne 3 → « fermé »), `CHECKLIST_PUBLICATION.md` (case signalement/blocage), description longue de la fiche (ajouter une phrase : « Signalez un message ou un profil, bloquez une personne, supprimez votre compte depuis l'application »), questionnaire de classification IARC (UGC : oui, avec signalement et blocage).

## 2. Suppression de compte dans l'application

- Chemin : **Profil › Réglages › Supprimer mon compte** → informations (ce qui est supprimé / conservé), mot de passe, case de confirmation, bouton rouge → `DELETE me` → purge locale complète (jeton, identifiant d'appareil, file d'attente, brouillons, préférences, cache d'images) → retour à l'accueil.
- Le lien « Ouvrir la page web de suppression » de cet écran doit pointer vers la page publique `https://forum.ganho.app/supprimer-mon-compte`, à saisir aussi dans le champ « URL de suppression de compte » de la console (la page existe côté forum, à déployer ; `/settings/delete` reste le chemin connecté).
- Ce qui est supprimé côté serveur : compte, publications, réponses, « j'aime », abonnements, messages privés, signets, notifications, signalements faits, blocages, sessions web, **et** jetons, appareils et suivi d'alertes (`cl_mobile_*`) du compte. **Les alertes déjà remises à `ganhovbg` restent côté association** (durée de conservation de la politique de confidentialité) : le dire dans la fiche et la politique.
- Les comptes administrateur ne se suppriment pas depuis l'application (403 `admin_account`) : message affiché.

`DATA_SAFETY.md` §1 et §4 : réponse « Oui » à la suppression à la demande, **in-app + URL web** ; l'écart « `cl_delete_user_data` ne purge pas `cl_mobile_*` » est fermé par le contrat v1.1 §3 (à vérifier sur le serveur de production).

## 3. Sécurité des données : changements de déclaration

À relire avec le code final (`DATA_SAFETY.md` §5 point 4) :
- **Contenu de l'utilisateur** : le signalement envoie l'identifiant de la publication ou du compte, un motif choisi dans une liste et un texte libre facultatif (500 caractères). Il est stocké par le forum pour la modération. Rien de nouveau comme **type de données collectées** (déjà : « messages / contenu » et « identifiants »), mais les finalités doivent inclure « sécurité, modération ».
- **Blocage** : la liste des comptes bloqués est stockée côté serveur, liée au compte. Même catégorie (« activité dans l'application »).
- **Recherche** : le texte recherché (2 à 80 caractères) est envoyé au serveur ; non conservé par l'application (pas d'historique local). À mentionner dans la politique si le journal serveur le conserve (le contrat ne l'indique pas : **à vérifier**).
- **Partage** : l'action « Partager » transmet seulement l'adresse publique de la publication à l'application choisie par la personne ; aucune donnée n'est envoyée à GANHO ni à un tiers par l'application.
- **Aucun nouveau SDK** d'analytique, de publicité ou de plantage. Nouvelle dépendance Flutter : `share_plus` (feuille de partage du système).
- Chiffrement en transit : inchangé (HTTPS). Suppression : voir §2.

## 4. Permissions : aucun changement

- Le manifeste d'application n'a pas été modifié : `INTERNET` et `ACCESS_NETWORK_STATE` restent les seules permissions déclarées ; les `tools:node="remove"` existants sont conservés.
- `share_plus` 13.3.1 : son manifeste de bibliothèque ne contient **aucune** `uses-permission` ; il ajoute seulement un `FileProvider` (`ShareFileProvider`, `exported="false"`) et un récepteur interne (`SharePlusPendingIntent`, `exported="false"`), sans effet pour la fiche. Application : le partage ne transmet que du texte (un lien), jamais de fichier.
- **Non vérifié** : le manifeste *fusionné* d'un vrai build Android (pas de SDK Android ici). À contrôler avant l'envoi : `aapt2 dump permissions app-release.aab` ou l'écran « Analyser l'APK » d'Android Studio (`build/app/outputs/` → `merged_manifests`) ; il ne doit lister que `INTERNET` et `ACCESS_NETWORK_STATE`. Si une autre permission apparaît, retirer `share_plus` (le code retombe alors sur « copier le lien », il suffit de supprimer l'appel dans `lib/core/share.dart`).
- Les vidéos et fichiers audio des publications ne sont pas lus dans l'application : ils s'ouvrent dans le navigateur (`url_launcher`), donc aucune permission média.

## 5. Fiche et visuels

- Captures à ajouter à la galerie (voir `docs/playstore/sources/`, clair, 1080x1920) : `21-profil-onglets`, `22-menu-signaler`, `22b-signalement-motifs`, `23-stories`, `24-education-a-la-une`. Comme les précédentes, ce sont des rendus **web** de l'application avec des auteurs fictifs (voir `docs/AUDIT_FIDELITE_MOBILE.md`) : à refaire sur émulateur Android si Google l'exige.
- Texte « Quoi de neuf » (version 1.1.0) : « Signalez un message ou un profil, bloquez une personne, supprimez votre compte depuis l'application. Profils avec leurs publications, stories, recherche, partage de liens, et contenus éducatifs « à la une ». »
- Numéro de version : `1.1.0+2` (`pubspec.yaml`, `AppConfig.appVersion`). Si une version 1.0.0 a déjà été envoyée en test, le versionCode 2 est correct ; sinon laisser tel quel.

## 6. Guide de publication (Word / PDF)

Reporter : §UGC (écart fermé, voir §1), §suppression de compte (voir §2), §permissions (aucune nouvelle ; contrôle du manifeste fusionné), liste de contrôle (cases signalement/blocage et suppression dans l'application). Les captures de la galerie (§5).

## 7. Reste à faire avant soumission (hors application)

1. Page publique de suppression de compte (`/supprimer-mon-compte`, sans connexion) : créée côté forum, à déployer.
2. Politique de confidentialité à compléter pour l'application (écart n° 1, inchangé), et pour la recherche / signalement.
3. Relecture juridique des conditions (interdiction du contenu répréhensible) et de la durée de traitement des signalements annoncée.
4. Test sur appareil / émulateur Android : partage natif, ouverture des vidéos, comportement du retour système, manifeste fusionné.
