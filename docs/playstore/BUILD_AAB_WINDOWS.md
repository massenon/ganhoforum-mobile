# GANHO Forum : produire l'AAB de publication sous Windows

Rédigé le 16 novembre 2026, sur le modèle de `BUILD_ANDROID_WINDOWS.md` de Xomiton. **Mis à jour pour l'application 1.1.0 (code 2)** : commandes et chemins inchangés ; la version à construire est `1.1.0+2` (`SIGNATURE_ET_VERSIONS.md` §6).

> **Honnêteté : ces étapes n'ont PAS été exécutées de bout en bout** (aucun `flutter build appbundle` n'a abouti à la rédaction ; les licences Android ne sont pas acceptées ; l'application n'a jamais tourné sur Android ; `lib/` est terminé pour la version 1.1.0 mais seuls `flutter analyze`, `flutter test` (90 tests), un build web dans une copie temporaire et un parcours de l'API contre le forum local ont été faits). Les commandes sont celles de la documentation Flutter et du modèle Xomiton, adaptées aux chemins constatés. Si une étape échoue, noter le message et corriger ce document.

## 1. Prérequis constatés sur le poste

| Élément | Constat |
|---|---|
| Flutter | 3.50.0 dans `C:\src\flutter` (`C:\src\flutter\bin` est dans le PATH) |
| Android SDK | `C:\Users\tempuser\AppData\Local\Android\Sdk` ; build-tools 36.0.0 ; plateformes android-34 à 37 ; dossiers `cmdline-tools`, `platform-tools`, `ndk`, `emulator` présents (un dossier `ndk-installation-interrompue-28.2.13676358` signale une installation de NDK interrompue : si le build réclame le NDK, le réinstaller depuis le SDK Manager) |
| JDK | **JDK 21** livré avec Android Studio : `C:\Program Files\Android\Android Studio\jbr` (keytool 21.0.10 vérifié). Le projet compile en Java 17 (`sourceCompatibility` 17) : le JDK 21 sait le faire |
| Gradle | Wrapper 9.5.0 (`android/gradle/wrapper/gradle-wrapper.properties`) : téléchargé au premier build (réseau requis) |
| Licences Android | **Non acceptées** : à faire par l'utilisateur (§2) |
| Keystore d'upload | `keystore\ganho-forum-upload.jks` + `android\key.properties` (voir `SIGNATURE_ET_VERSIONS.md` : vérifier la valeur de `storeFile`) |

## 2. Préparer la machine (une seule fois)

```powershell
# Indiquer à Flutter où sont le SDK et le JDK (si flutter doctor ne les trouve pas)
flutter config --android-sdk "C:\Users\tempuser\AppData\Local\Android\Sdk"
flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"

# Accepter les licences : répondre « y » à chaque question (action de l'UTILISATEUR, non faite)
flutter doctor --android-licenses

# Contrôle : la section « Android toolchain » doit être cochée
flutter doctor -v
```

Si `flutter doctor --android-licenses` se plaint de `cmdline-tools` manquant ou ancien : Android Studio > Settings > Languages & Frameworks > Android SDK > onglet SDK Tools > cocher « Android SDK Command-line Tools (latest) », Apply.

## 3. Préparer le projet

```powershell
cd C:\Projects\ganho\forumganho-mobile
flutter pub get
flutter analyze
flutter test
```

Ne pas continuer si `flutter analyze` ou `flutter test` échoue.

Vérifications avant chaque publication :

1. `pubspec.yaml` : `version: 1.1.0+2` pour le **premier envoi** (rien n'a été envoyé : le code 2 convient) ; **N incrémenté** à chaque envoi suivant (voir `SIGNATURE_ET_VERSIONS.md` §6).
2. L'adresse de l'API se définit dans `lib/core/config.dart` : valeur par défaut `https://forum.ganho.app/api/mobile/v1` (HTTPS, production), surchargeable par `--dart-define=API_BASE=...`. **Ne pas passer `API_BASE` pour la publication** (ou la fixer à l'adresse HTTPS de production) ; un `http://10.0.2.2:...` de test doit être refusé par le réseau (`usesCleartextTraffic=false`) mais ne doit de toute façon jamais être compilé dans l'AAB.
3. `android/key.properties` existe et pointe sur le bon keystore (sinon le build est signé avec la clé de debug : refusé par Play).
4. Manifeste **fusionné** : `INTERNET` seule (et `ACCESS_NETWORK_STATE`) : voir `PERMISSIONS.md` §4. **Contrôle propre à la 1.1.0** : `share_plus` ne doit ajouter aucune permission (`aapt2 dump permissions` ou bundletool sur l'AAB).
5. Aucune donnée de test ni URL locale (`localhost`, `127.0.0.1`, `.localhost`, `10.0.2.2`) dans `lib/` : `Select-String -Path lib\*.dart -Pattern 'localhost|127\.0\.0\.1|10\.0\.2\.2' -Recurse`.

## 4. Construire l'AAB signé

```powershell
cd C:\Projects\ganho\forumganho-mobile
flutter build appbundle --release
```

Sortie : `build\app\outputs\bundle\release\app-release.aab`.

Variante recommandée (obfuscation du code Dart + symboles de débogage conservés) :

```powershell
flutter build appbundle --release --obfuscate --split-debug-info=build\symbols\1.1.0+2
```

Aucun `--dart-define` n'est nécessaire : `API_BASE` vaut par défaut l'API de production (`lib/core/config.dart`). Si le défaut change, l'imposer ici : `--dart-define=API_BASE=https://forum.ganho.app/api/mobile/v1`.

Le build release active R8 (`isMinifyEnabled`, `isShrinkResources`, règles `android/app/proguard-rules.pro`). Fichier de correspondance : `build\app\outputs\mapping\release\mapping.txt`.

Durée : plusieurs minutes au premier build (téléchargement de Gradle et des dépendances).

## 5. Contrôler le résultat

```powershell
# Existence, taille et empreinte du fichier
Get-Item build\app\outputs\bundle\release\app-release.aab | Select-Object FullName, Length, LastWriteTime
Get-FileHash build\app\outputs\bundle\release\app-release.aab -Algorithm SHA256

# Signature : voir SIGNATURE_ET_VERSIONS.md §7 (jarsigner -verify, keytool -printcert -jarfile)
# Permissions finales : voir PERMISSIONS.md §4
```

Contrôles attendus : « jar verified » ; empreinte du certificat = celle de l'upload (SHA-256 `93:D8:48:…:17:88`) ; taille raisonnable (quelques dizaines de Mo au plus) ; `versionCode` attendu (`bundletool dump manifest`).

## 6. Tester avant d'envoyer

Un AAB ne s'installe pas directement. Pour tester le vrai comportement release (R8, HTTPS) :

```powershell
flutter build apk --release
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

Contrôler à la main : connexion avec un compte de test, fil, fiche éducative, bande dessinée, création d'une alerte (message fictif), liste des alertes, **signaler une publication, bloquer puis débloquer un compte (Profil › Réglages › Personnes bloquées), profil à onglets, stories, recherche, partage d'un lien, ouverture d'une vidéo (navigateur), suppression d'un compte JETABLE (Profil › Réglages › Supprimer mon compte)**, déconnexion, comportement sans réseau, Android 13 et plus (retour par geste), rotation, mode sombre. **Rien de cela n'a encore été fait.**

## 7. Envoyer à Google

1. Play Console > l'application > **Test et publication > Tests > Test interne > Créer une version**, téléverser `app-release.aab`.
2. Au premier envoi, accepter **Play App Signing** (Google garde la clé de signature ; la clé d'upload est votre `.jks`).
3. Téléverser `mapping.txt` si la console le demande, conserver `build\symbols`.
4. Remplir la fiche et les déclarations (`PUBLICATION_PLAY_STORE.md`, `DATA_SAFETY.md`) puis suivre `CHECKLIST_PUBLICATION.md`.

## 8. Problèmes fréquents

| Symptôme | Cause probable | Remède |
|---|---|---|
| `Android sdkmanager not found` / licences | `cmdline-tools` absent ou licences non acceptées | §2 |
| `Unable to locate Android SDK` | Chemin SDK non configuré | `flutter config --android-sdk ...` |
| Build très lent ou blocage au téléchargement de Gradle | Pas de réseau, antivirus, proxy | Relancer ; vérifier le pare-feu ; Gradle va dans `%USERPROFILE%\.gradle` |
| `Keystore file ... not found` | `storeFile` de `key.properties` mal résolu (relatif à `android\`) | `SIGNATURE_ET_VERSIONS.md` §4 |
| `key.properties absent` (avertissement) | Fichier absent : signature debug | Le créer ; ne pas envoyer cet AAB |
| Play : « Le versionCode 1 a déjà été utilisé » | Version déjà téléversée | Incrémenter `+N` dans `pubspec.yaml` |
| Play : « Vous avez signé avec la clé de debug » | Pas de `key.properties` au build | Rebâtir correctement |
| Play : « Cible l'API 35 ou moins » | `targetSdk` trop bas | `flutter.targetSdkVersion` vaut 36 avec Flutter 3.50.0 ; ne pas le baisser |
| Erreur Gradle sur la version de Java | JDK du PATH différent (8, 11) | `flutter config --jdk-dir` vers le JBR d'Android Studio |
| NDK introuvable | Installation du NDK interrompue (dossier `ndk-installation-interrompue-…`) | SDK Manager > SDK Tools > NDK (Side by side) |
