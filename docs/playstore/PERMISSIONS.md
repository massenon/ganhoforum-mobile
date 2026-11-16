# GANHO Forum : permissions Android

Constaté le 16 novembre 2026 dans `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml` et `lib/`. **Mis à jour pour l'application 1.1.0 (code 2)** selon `MAJ_APRES_V1_1.md` §4 : **aucun changement de permission** ; le manifeste d'application n'a pas été modifié par la v1.1. Le manifeste *fusionné* d'un vrai build Android **n'a jamais été vérifié** (pas de SDK exécutable ici : voir §4).

## 1. Permissions déclarées dans le manifeste

| Permission | Niveau | Utilisée en v1 ? | Pourquoi / verdict |
|---|---|---|---|
| `android.permission.INTERNET` | Normale (accordée à l'installation) | **Oui** | Tous les appels vers l'API `https://forum.ganho.app/api/mobile/v1/*` |
| `android.permission.ACCESS_NETWORK_STATE` | Normale | **Aucune preuve d'usage** : aucun plugin de connectivité dans `pubspec.yaml` (dio, flutter_secure_storage, shared_preferences, url_launcher, uuid, share_plus) | Inoffensive et fréquente ; utile seulement si le code teste l'état du réseau pour afficher « hors ligne ». **Garder si le code Flutter la teste, sinon la retirer** (moins il y a de permissions, mieux c'est pour la confiance du public) |
| `android.permission.POST_NOTIFICATIONS` | **Plus déclarée** : le manifeste la place en `tools:node="remove"` (constaté le 16/11/2026) | **Non** | Recommandation du §3 **appliquée** |

Retirées explicitement du manifeste fusionné (`tools:node="remove"`), au cas où un plugin les ajouterait : notifications (`POST_NOTIFICATIONS`), localisation (fine, grossière, arrière-plan), caméra, micro, stockage (lecture, écriture, médias images et vidéos), contacts, état du téléphone, démarrage automatique.

Autres réglages du manifeste utiles pour le formulaire Play : `allowBackup="false"` et règles d'extraction qui excluent tout (aucune sauvegarde cloud ni transfert d'appareil des données de l'application) ; `usesCleartextTraffic="false"` et `network_security_config.xml` (HTTPS seulement, autorités système) ; aucun composant exporté autre que l'activité de lancement.

## 1 bis. Version 1.1.0 : `share_plus` (partage de lien) et nouvelles fonctions

- **Aucune permission ajoutée.** `share_plus` 13.3.1 : son manifeste de bibliothèque ne contient **aucune** `uses-permission` ; il ajoute seulement un `FileProvider` (`ShareFileProvider`, `exported="false"`) et un récepteur interne (`SharePlusPendingIntent`, `exported="false"`), sans effet pour la fiche. L'application ne partage que du **texte** (l'adresse publique d'une publication), jamais de fichier.
- Signalement, blocage, suppression du compte, profils, stories (lecture seule) et recherche n'utilisent que `INTERNET`.
- Les vidéos et les fichiers audio des publications ne sont pas lus dans l'application : ils s'ouvrent dans le navigateur (`url_launcher`), donc aucune permission média.
- **Non vérifié** : le manifeste *fusionné* d'un vrai build (voir §4). Si une autre permission que `INTERNET` et `ACCESS_NETWORK_STATE` apparaît, retirer `share_plus` : le code retombe sur « copier le lien » (il suffit de supprimer l'appel dans `lib/core/share.dart`).

## 2. Permissions que l'application ne demande pas (et qu'il ne faut pas ajouter sans mise à jour du dossier)

Position, appareil photo, micro, fichiers et photos, contacts, téléphone, SMS, calendrier, capteurs corporels, Bluetooth, **identifiant publicitaire** (`com.google.android.gms.permission.AD_ID`, ajoutée automatiquement par certaines bibliothèques Google : à vérifier dans l'AAB, §4), `FOREGROUND_SERVICE`, `SCHEDULE_EXACT_ALARM`, `REQUEST_INSTALL_PACKAGES`, `QUERY_ALL_PACKAGES`.

Conséquence : la v1 ne permet pas d'envoyer une image ou une vidéo ni de joindre un fichier à une alerte (l'API v1 ne les livre pas non plus). L'ajout de médias demandera de réviser ce document, la fiche et la Sécurité des données.

## 3. POST_NOTIFICATIONS : retrait (appliqué)

Constat initial (16/11/2026, avant la v1.1) : la permission était déclarée alors qu'aucune notification n'était utilisée (ni Firebase ni plugin de notification dans `pubspec.yaml`, aucun push émis par l'API), avec un commentaire de manifeste inexact. **Le manifeste actuel la déclare en `tools:node="remove"`** : aucune demande à l'exécution, rien dans la liste de permissions de la fiche, cohérent avec la Sécurité des données (« aucun jeton de notification collecté ») et la politique de confidentialité (« la version actuelle n'envoie aucune notification »).

À rétablir (et à déclarer : jeton de notification collecté, politique à mettre à jour) seulement le jour où les notifications seront réellement livrées (Firebase Cloud Messaging ou autre canal). Ne pas appeler la route `POST me/push-token` en attendant.

## 4. Vérifier le manifeste final de l'AAB

Après le build (voir `BUILD_AAB_WINDOWS.md`) :

```powershell
# Manifeste fusionné de la version release, avant empaquetage
type build\app\intermediates\merged_manifests\release\processReleaseManifest\AndroidManifest.xml | findstr /i "uses-permission"

# Permissions de l'AAB final avec bundletool (bundletool.jar à télécharger depuis github.com/google/bundletool/releases)
java -jar bundletool.jar dump manifest --bundle=build\app\outputs\bundle\release\app-release.aab | findstr /i "uses-permission"
```

Autre outil (SDK Android) : `aapt2 dump permissions app-release.aab` (ou l'écran « Analyser l'APK » d'Android Studio, `build/app/outputs/` > `merged_manifests`). Attendu : seulement `INTERNET` et, si conservée, `ACCESS_NETWORK_STATE` (plus `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` de la bibliothèque AndroidX, propre à l'application, sans effet pour l'utilisateur et sans à déclarer). Toute autre permission est un défaut à corriger. **Cette vérification n'a pas été faite** : l'AAB n'existe pas encore (c'est le point à contrôler en priorité pour la version 1.1.0 : `share_plus`, aucune permission attendue).

## 5. À relire à la fin du développement Flutter

- Le code appelle-t-il `Connectivity` ou équivalent ? (sinon retirer `ACCESS_NETWORK_STATE`)
- Une dépendance a-t-elle ajouté une permission ? (lancer la commande du §4)
- Le texte de la fiche et `DATA_SAFETY.md` restent-ils exacts ? (en particulier : médias, notifications, recherche conservée ou non par le serveur)
- `share_plus` : le manifeste fusionné ne contient-il bien aucune permission en plus ?
