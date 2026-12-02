<p align="center"><img src="docs/social-preview.png" alt="GANXÔ Forum, application mobile : le logo, le slogan et trois captures sur téléphone (fil, bande dessinée à bulles, alerte VBG en chat)" width="100%"></p>

# GANXÔ · Forum (application mobile)

**L'application Android du forum GANXÔ**, l'espace d'entraide pour la communauté LGBTQ au Bénin et les personnes concernées par les violences basées sur le genre (VBG). Fil de discussion sous pseudonyme, contenus éducatifs, bandes dessinées interactives et alerte VBG en chat, depuis un téléphone.

En ligne : **[forum.ganho.app](https://forum.ganho.app)**. Le forum web est dans le dépôt [ganhoforum](https://github.com/massenon/ganhoforum), l'application d'alerte associée dans [ganhovbg](https://github.com/massenon/ganhovbg).

---

## Le projet

Application Flutter qui reprend l'esprit du forum web : interface en français, design system Ganho, accessibilité WCAG AA visée (cibles tactiles de 48 px, libellés pour les lecteurs d'écran, texte agrandissable jusqu'à 160 %), mode clair et nuit. Elle parle uniquement à l'API mobile du forum, sans jamais lire de cookie de navigateur.

La règle de conception reste la même : **un espace sûr, où l'on peut parler sans se mettre en danger**.

## Fonctionnalités

### Sans compte
| | |
|---|---|
| **Accueil** | Écran de lancement et carrousel de quatre photos, ignorable |
| **Contenus éducatifs** | Fiches structurées (droits, santé, sécurité numérique), filtres par thème, carte « À la une » |
| **Bandes dessinées** | BD en cinq cases avec **bulles de conversation** (« dit », « pense », « ressent »), calques, révélation pas à pas, légende des couleurs |
| **Alerte VBG en chat** | Création d'une alerte sans compte, bouton SOS à maintenir 2 secondes, suivi et réponses dans « Mes alertes » |

### Avec un compte
| | |
|---|---|
| **Fil** | Publications, réponses, « j'aime », filtres par type (texte, images, vidéos, GIF, audio, sondages), médias, liens, stories, recherche de personnes et de publications |
| **Profils** | Onglets Publications, Médias et J'aime, pour soi et pour les autres |
| **Notifications** | Dates relatives, état lu et non lu |
| **Partage** | Du lien public d'une publication |
| **Réglages** | Mode nuit, personnes bloquées, suppression du compte |

### Sécurité et modération
| | |
|---|---|
| **Signaler** | Une publication ou un profil, avec sept motifs et un détail facultatif |
| **Bloquer** | Retire aussitôt les contenus de la personne du fil, des profils, de la recherche et des réponses |
| **Supprimer son compte** | Depuis l'application, avec mot de passe et confirmation, puis effacement complet des données sur l'appareil |

## Sécurité et vie privée

- Session par jeton, conservé dans le stockage chiffré de l'appareil et haché côté serveur ; révocable, 30 jours glissants.
- Identifiant d'appareil généré par l'application, jamais l'identifiant publicitaire.
- Aucune permission sensible : ni localisation, ni caméra, ni contacts, ni stockage. Seulement l'accès à Internet et à l'état du réseau.
- Aucun pistage, aucune publicité, aucun outil de mesure d'audience.
- Trafic chiffré uniquement (HTTPS), sauvegardes Android désactivées.
- Alertes envoyées avec une clé d'idempotence : une coupure de réseau ne crée jamais de doublon.
- Une alerte préparée hors connexion est conservée chiffrée, puis renvoyée.

## Technologies

| Couche | Choix |
|---|---|
| Application | Flutter, Dart |
| État et navigation | Riverpod, go_router |
| Réseau | Dio, API mobile v1 du forum |
| Stockage sécurisé | flutter_secure_storage, shared_preferences |
| Android | applicationId `app.ganho.forum`, minSdk 24, signature de publication, R8 |

## Structure du dépôt

```
forumganho-mobile/
├── lib/
│   ├── app/            Application, navigation, thème Ganho clair et nuit
│   ├── core/           Client API, modèles, stockage, composants communs
│   └── features/       Onboarding, connexion, fil, profils, éducation, BD, alerte, notifications, réglages
├── test/               Tests du client API, des modèles, des bulles, des écrans
├── android/            Projet Android (signature, permissions, règles R8)
├── assets/             Images, polices Montserrat
├── tool/               Génération des icônes, images et de l'aperçu du dépôt
└── docs/               Aperçu, audit de fidélité, dossier de publication Google Play
```

## Licence

Voir le fichier [LICENSE](LICENSE) s'il est présent. Les photos du carrousel viennent de Pexels.
