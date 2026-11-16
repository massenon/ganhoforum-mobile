# GANHO Forum : signature et versions

Constaté le 16 novembre 2026, **mis à jour pour l'application 1.1.0 (code 2)**. **Aucun build signé n'a encore été produit** : la signature décrite ici est configurée mais n'a pas été exercée de bout en bout.

## 1. Principe : App Signing by Google Play

- Google Play re-signe les applications avec une **clé de signature d'application** qu'il garde (créée ou importée à la première publication ; inscription à « Play App Signing » proposée par défaut et **obligatoire pour les AAB**).
- Vous signez l'AAB avec une **clé d'upload** : elle prouve à Google que le paquet vient de vous. Elle peut être **réinitialisée** si elle est perdue (§5) ; la clé de signature de Google, non.
- Conséquence : perdre la clé d'upload est gênant mais **récupérable** ; ne jamais publier avec la clé de debug.

## 2. Keystore d'upload existant

| Élément | Valeur |
|---|---|
| Fichier | `C:\Projects\ganho\forumganho-mobile\keystore\ganho-forum-upload.jks` |
| Alias | `upload` |
| Algorithme | RSA 4096, format PKCS12, validité 10 000 jours |
| Empreinte SHA-256 (certificat d'upload) | `93:D8:48:0D:F9:49:11:9D:CF:36:2F:41:14:5B:2C:48:45:72:3D:92:AD:E1:F4:6A:1A:0C:A7:B2:2C:72:17:88` (fournie par la personne qui a créé la clé ; **à re-vérifier** avec la commande du §3) |
| Mots de passe | Dans `android/key.properties` (ignoré par git). **Ils ne sont écrits dans aucun document** |
| Git | `.gitignore` exclut `key.properties`, `*.jks`, `*.keystore` et `/keystore/` |

### Sauvegarde (à faire maintenant)

1. Copier le fichier `.jks` **hors du poste** : coffre de mots de passe qui accepte les pièces jointes, ou clé USB chiffrée gardée ailleurs, plus une seconde copie chez un second responsable de l'association.
2. Enregistrer **séparément** (dans le coffre) : mot de passe du magasin, mot de passe de la clé, alias `upload`, empreinte SHA-256, date de création.
3. Ne jamais envoyer le `.jks` ni `key.properties` par e-mail, messagerie, dépôt git ou dossier de partage public.
4. Tester la restauration : copier le fichier de sauvegarde ailleurs et exécuter la commande du §3 dessus.

## 3. Commandes de vérification (PowerShell)

`keytool` se trouve dans le JDK d'Android Studio (`C:\Program Files\Android\Android Studio\jbr\bin`). Le mot de passe est **demandé à l'écran** : ne le passez jamais en argument (`-storepass`) pour ne pas le laisser dans l'historique.

```powershell
$keytool = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"

# Contenu et empreintes du keystore (SHA-256 à comparer avec le §2)
& $keytool -list -v -keystore C:\Projects\ganho\forumganho-mobile\keystore\ganho-forum-upload.jks -alias upload

# Certificat public d'upload à fournir au support Play en cas de perte de clé (§5)
& $keytool -export -rfc -keystore C:\Projects\ganho\forumganho-mobile\keystore\ganho-forum-upload.jks -alias upload -file C:\Projects\ganho\forumganho-mobile\keystore\upload_certificate.pem
```

Le fichier `upload_certificate.pem` est **public** (pas un secret) mais le dossier `keystore/` est ignoré par git : le conserver aussi dans le coffre.

## 4. `key.properties`

Fichier `android/key.properties` (déjà présent, non lu pour ce dossier). Modèle `android/key.properties.example` :

```properties
storePassword=changez-moi
keyPassword=changez-moi
keyAlias=upload
storeFile=../../keystore/ganho-forum-upload.jks
```

**Point à vérifier** : `app/build.gradle.kts` résout `storeFile` avec `rootProject.file(...)`, c'est-à-dire **relativement au dossier `android/`**. Depuis `android/`, `../../keystore/...` pointe sur `C:\Projects\ganho\keystore\...` (inexistant), alors que le keystore est dans `C:\Projects\ganho\forumganho-mobile\keystore\`. Le chemin correct relatif est **`../keystore/ganho-forum-upload.jks`** (ou un chemin absolu avec barres obliques : `C:/Projects/ganho/forumganho-mobile/keystore/ganho-forum-upload.jks`). Vérifier la ligne du vrai fichier sans afficher les mots de passe :

```powershell
Select-String -Path C:\Projects\ganho\forumganho-mobile\android\key.properties -Pattern '^storeFile|^keyAlias'
```

Si `key.properties` est absent, `build.gradle.kts` retombe **sans erreur** sur la clé de debug (un avertissement apparaît) : l'AAB produit serait **refusé par Play**. Toujours contrôler la signature (§7).

## 5. Perte de la clé d'upload

1. Ne pas paniquer : la clé de signature de Google est intacte, l'application reste installable et mettable à jour.
2. Générer **une nouvelle clé d'upload** (nouveau `.jks`) avec `keytool -genkeypair -v -keystore <nouveau>.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000` (le mot de passe est demandé à l'écran).
3. Exporter son certificat public (`keytool -export -rfc … -file upload_certificate.pem`).
4. Play Console > l'application > **Configuration > Intégrité de l'application > Signature d'application > Demander une réinitialisation de la clé d'upload** (formulaire d'aide « Perte ou compromission de la clé d'upload » du support Play), y joindre le certificat PEM. Seul le **propriétaire du compte** peut le demander. Délai de traitement : quelques jours ; la nouvelle clé est valable après un délai que Google indique.
5. Mettre à jour `key.properties` avec la nouvelle clé et sauvegarder le nouveau keystore (§2).
6. En cas de **compromission** (clé volée) : même procédure, immédiatement.

## 6. Versions : versionName et versionCode

- Source unique : `pubspec.yaml`, ligne `version: 1.1.0+2` (aussi `AppConfig.appVersion` = `1.1.0`). `1.1.0` = `versionName` (visible), `+2` = `versionCode` (entier unique, **strictement croissant**). `build.gradle.kts` les lit via `flutter.versionName` et `flutter.versionCode`.
- **À chaque téléversement dans la Play Console, incrémenter le nombre après le `+`** (même pour un test interne). Play refuse un `versionCode` déjà utilisé, y compris par un brouillon.
- **État v1.1.0** : le projet est passé de `1.0.0+1` à **`1.1.0+2`** (signalement, blocage, suppression du compte, profils, stories, recherche, partage). **Rien n'a jamais été envoyé à Google** (ni test interne, ni brouillon) : le code 1 n'a donc jamais été utilisé et **le premier envoi peut rester `+2`** (inutile de revenir à `+1`, et inutile de monter à `+3`). Si un AAB 1.0.0 (code 1) avait finalement été téléversé, même en test interne, le code 2 reste correct. En cas de doute : Play Console > Test et publication > Bundle Explorer.
- Convention pour la suite : `1.1.0+2` (premier AAB), `1.1.0+3` (corrections avant publication), `1.1.1+4` (correctif), `1.2.0+5` (fonctionnalités). Le `versionCode` ne redescend jamais. Maximum 2 100 000 000.
- Surcharge ponctuelle sans toucher à `pubspec.yaml` : `flutter build appbundle --release --build-name=1.1.0 --build-number=2`.
- La version minimale côté serveur (`GET status` expose une version minimale) doit rester compatible : ne pas monter la version minimale avant que la nouvelle application soit publiée.

## 7. Vérifier la signature d'un AAB

Après `flutter build appbundle --release` (voir `BUILD_AAB_WINDOWS.md`) :

```powershell
# 1) Signature JAR de l'AAB : doit afficher « jar verified. » et le certificat d'upload
& "C:\Program Files\Android\Android Studio\jbr\bin\jarsigner.exe" -verify -verbose -certs C:\Projects\ganho\forumganho-mobile\build\app\outputs\bundle\release\app-release.aab

# 2) Empreinte du certificat réellement utilisée (à comparer avec le §2 ; si elle correspond à « Android Debug », la clé de debug a servi : REFUSÉ par Play)
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -printcert -jarfile C:\Projects\ganho\forumganho-mobile\build\app\outputs\bundle\release\app-release.aab

# 3) (facultatif) bundletool : manifeste et validation du paquet
java -jar bundletool.jar validate --bundle=build\app\outputs\bundle\release\app-release.aab
java -jar bundletool.jar dump manifest --bundle=build\app\outputs\bundle\release\app-release.aab
```

`bundletool.jar` se télécharge depuis `https://github.com/google/bundletool/releases` (non présent sur le poste à la rédaction). Attention : `jarsigner` signale « This jar contains entries whose certificate chain is invalid » ou « not signed by a trusted CA » pour un certificat auto-signé : c'est **normal** ; ce qui compte est la mention « jar verified » et l'empreinte du §2.

## 8. Fichiers à conserver pour chaque version publiée

| Fichier | Où | Pourquoi |
|---|---|---|
| `mapping.txt` (R8 : `isMinifyEnabled` et `isShrinkResources` sont actifs) | `build\app\outputs\mapping\release\mapping.txt` | Désobfusquer les piles d'erreurs Java/Kotlin ; **à téléverser** dans Play Console (Application > Télécharger > Fichier de désobfuscation) ; Flutter l'ajoute souvent automatiquement à l'AAB, vérifier l'avertissement de la console |
| Symboles de débogage Dart | dossier donné à `--split-debug-info` (ex. `build\symbols`) | Lire les piles Dart d'un build obfusqué ; **les garder à côté de l'AAB** (sans eux les rapports de plantage Play restent illisibles) |
| Symboles natifs | Dans l'AAB si le NDK est installé ; sinon Play Console affiche un avertissement non bloquant (« aucun symbole de débogage ») | Plantages natifs du moteur Flutter |
| AAB et empreinte SHA-256 du fichier (`Get-FileHash app-release.aab`) | Archive de versions | Traçabilité |

## 9. Build obfusqué (option recommandée pour la publication)

```powershell
flutter build appbundle --release --obfuscate --split-debug-info=build\symbols
```

Garder `build\symbols` pour **chaque** `versionCode` (un dossier par version, par exemple `symbols\1.1.0+2`). Sans l'option, le code Dart n'est pas obfusqué (acceptable : pas de secret dans le code, l'API est protégée par les jetons).
