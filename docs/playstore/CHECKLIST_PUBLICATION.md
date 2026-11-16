# GANHO Forum : checklist de publication Google Play

État au 16 novembre 2026, **mis à jour pour l'application 1.1.0 (code 2)**. Case cochée = fait et vérifié ; case vide = à faire. Rien n'a été envoyé à Google. Les cases cochées « côté application » ont été vérifiées contre le forum local (jamais sur Android).

## A. Avant le build (équipe technique)

- [ ] `flutter doctor --android-licenses` accepté par l'utilisateur ; `flutter doctor -v` sans erreur Android
- [x] Code Flutter terminé pour la 1.1.0 ; `flutter analyze` et `flutter test` (90 tests) verts selon le README du projet (à relancer sur le poste de build)
- [x] **Signalement d'une publication / d'un profil et blocage d'un utilisateur** livrés (API v1.1 + application, Profil › Réglages › Personnes bloquées), exigence Play UGC : **côté code seulement**
- [ ] **API v1.1 déployée sur le serveur** (`DEPLOIEMENT.md`, annexe E bis : `mobile_v1.php`, `routes_v11.php`, `lib.php`, `routes.php`, `privacy_policy`) ; test jetable : signaler, bloquer, supprimer ; `DELETE me` répond 401 (sinon 405/404 : `POST me/delete`)
- [x] **Suppression de compte dans l'application** (Profil › Réglages › Supprimer mon compte) ; purge `cl_mobile_*` prévue par le contrat v1.1 (**à vérifier en production**)
- [ ] **Page web PUBLIQUE de suppression de compte** (sans connexion) : `https://forum.ganho.app/supprimer-mon-compte` (créée côté forum, à déployer puis à vérifier dans un navigateur privé) ; la saisir dans la console ; `/settings/delete` reste le chemin connecté
- [ ] **Politique de confidentialité mise à jour** : section 9 « Application mobile » rédigée (16/11/2026), **à déployer** sur `https://forum.ganho.app/privacy_policy` et à faire relire ; **âge minimal : 15 ans dans la politique, 18 ans et plus dans la fiche : à harmoniser**
- [x] `POST_NOTIFICATIONS` retirée du manifeste (`tools:node="remove"`)
- [ ] `ACCESS_NETWORK_STATE` : utilisée ou retirée
- [ ] API de production déployée et testée : `curl https://forum.ganho.app/api/mobile/v1/status` ; en-tête `Authorization` bien reçu par PHP (hébergeur mutualisé : voir `API_FORUM_MOBILE.md` §6)
- [ ] Certificat HTTPS actif sur `forum.ganho.app` et `ganho.app`
- [ ] Aucun domaine local ni donnée de test dans `lib/`
- [x] `version: 1.1.0+2` (rien envoyé : le code 2 peut rester pour le premier envoi) ; à incrémenter à chaque envoi suivant

## B. Clé et build

- [ ] Keystore d'upload **sauvegardé hors du poste** et testé (`keytool -list` sur la copie) ; mots de passe dans un coffre
- [ ] `android/key.properties` : `storeFile` vérifié (`../keystore/ganho-forum-upload.jks`, relatif à `android/`)
- [ ] `flutter build appbundle --release` (option : `--obfuscate --split-debug-info=build\symbols\<version>`) réussi
- [ ] `jarsigner -verify` : « jar verified » ; empreinte SHA-256 = celle de l'upload (`93:D8:48:…:17:88`), **pas** « Android Debug »
- [ ] Permissions de l'AAB contrôlées (`PERMISSIONS.md` §4) : **seules `INTERNET` et `ACCESS_NETWORK_STATE`**, pas d'`AD_ID`, **rien venant de `share_plus`**
- [ ] APK release testé sur un vrai téléphone (connexion, fil, éducation, BD, alerte fictive, sans réseau, **signaler, bloquer, profil, stories, recherche, partage natif, suppression d'un compte jetable puis vérification web**)
- [ ] `mapping.txt` et `build\symbols\<version>` archivés avec l'AAB

## C. Compte et fiche (client)

- [ ] Compte développeur Play créé (25 USD), identité vérifiée, type de compte décidé
- [ ] Nom légal, adresse postale, e-mail public (`contact@ganho.app` à confirmer), site web (`https://forum.ganho.app/` à confirmer)
- [ ] Application créée : nom `GANHO Forum`, langue par défaut français, application (pas jeu), **gratuite**
- [ ] Description courte (≤ 80), description longue (≤ 4 000) : textes de `PUBLICATION_PLAY_STORE.md` §4, relus et validés
- [ ] Catégorie : Réseaux sociaux (repli : Style de vie) ; étiquettes
- [ ] Icône 512 × 512 validée ; image de présentation 1024 × 500 validée
- [ ] **Au moins 2 captures téléphone réelles** (1080 × 1920), sans visage ni donnée personnelle (jeu v1.1 de 8 captures produit : fil, éducation, fiche, BD, alerte, profil à onglets, signalement, mode nuit)
- [ ] Captures actuelles = rendu WEB de l'application (non natif) : reprises sur émulateur Android si Google l'exige (`GUIDE_VISUELS_PLAY_STORE.md` §0 et §5)
- [ ] Arbitrage client : captures fidèles (logo arc-en-ciel) ou variante discrète (`assets/alternatives/discret/`)
- [ ] Notes de version (≤ 500) saisies (texte « Signalez un message ou un profil… », version 1.1.0)

## D. Contenu de l'application (déclarations)

- [ ] Politique de confidentialité : URL saisie et page accessible sans connexion
- [ ] Accès à l'application : « limité », instructions + **compte de test** saisis dans la console (jamais dans un fichier du dépôt)
- [ ] Annonces : **non**
- [ ] Public cible : **18 ans et plus** (à confirmer) ; pas d'appel aux enfants
- [ ] Classification du contenu (IARC) remplie : UGC, violence évoquée à visée éducative
- [ ] Sécurité des données remplie d'après `DATA_SAFETY.md` (finalités « sécurité, modération » ; recherche ; suppression « in-app + URL web ») ; URL de suppression des données saisie (page publique)
- [ ] ID publicitaire : **non utilisé**
- [ ] Applications de santé : **non**
- [ ] Applications gouvernementales : non ; fonctionnalités financières : aucune ; actualités : non
- [ ] Contenu généré par les utilisateurs : signalement et blocage **opérationnels dans l'application (livrés, à tester sur appareil)** ; réponse IARC « UGC : oui, avec signalement et blocage » ; délai de traitement des signalements confirmé par le client ; conditions relues (interdiction du contenu répréhensible)
- [ ] Pays de distribution choisis (voir `PUBLICATION_PLAY_STORE.md` §11)
- [ ] Tarif : gratuit

## E. Tests et mise en production

- [ ] Version envoyée en **test interne** (immédiat), installée par 1 à 2 personnes
- [ ] Si compte personnel créé après le 13 novembre 2023 : **test fermé avec 12 testeurs pendant 14 jours consécutifs** (règle à re-vérifier dans la console), puis demande d'accès à la production
- [ ] Rapport « avant lancement » de Play examiné (compatibilité, accessibilité, sécurité)
- [ ] Équipe GANHO prévenue : alertes de test des examinateurs et des testeurs à repérer et supprimer
- [ ] Envoi pour examen ; réponse de Google lue (corriger si refus : motifs probables : UGC sans signalement, politique de confidentialité incomplète, suppression de compte, permission inutile)
- [ ] Publication échelonnée (par exemple 20 % puis 100 %) ; surveillance des retours à `contact@ganho.app`

## F. Après publication

- [ ] Archive : AAB, empreinte SHA-256, `mapping.txt`, symboles, captures, textes de la fiche
- [ ] Incrémenter `versionCode` avant la prochaine version ; re-vérifier `DATA_SAFETY.md` à chaque changement de collecte
- [ ] Re-vérifier chaque année l'exigence de `targetSdk` (API 36 depuis le 31 août 2026 ; API 37 attendue en août 2027)
