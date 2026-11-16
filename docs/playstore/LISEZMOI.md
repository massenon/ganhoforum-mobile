# Dossier de publication Google Play : GANHO Forum

Index du dossier `docs/playstore/` (une ligne par fichier). Point de départ : `PUBLICATION_PLAY_STORE.md`.

## Documents

| Fichier | Contenu |
|---|---|
| `PUBLICATION_PLAY_STORE.md` | Dossier principal : état, discrétion, identité, textes de la fiche, visuels, déclarations, écarts, reste à fournir |
| `PUBLICATION_PLAY_STORE.pdf` | Le même dossier en PDF (généré par `build_pdf.py`) |
| `Fiche-publication-Play-Store-GANHO-Forum.docx` / `.pdf` | Fiche Word à remettre au client (générée par `build_fiche_docx.py`, PDF par Word) |
| `PERMISSIONS.md` | Permissions Android réelles et justification |
| `DATA_SAFETY.md` | Formulaire « Sécurité des données » |
| `SIGNATURE_ET_VERSIONS.md` | Clé d'upload, signature, versions, perte de clé |
| `BUILD_AAB_WINDOWS.md` | Produire l'AAB signé sous Windows |
| `CHECKLIST_PUBLICATION.md` | Liste de contrôle pas à pas avant l'envoi |
| `GUIDE_VISUELS_PLAY_STORE.md` | Méthode des visuels, règles Google, **limite : captures web et non natives**, discrétion |
| `MAJ_APRES_V1_1.md` | Ce que la version 1.1.0 (code 2) change pour la fiche, la Sécurité des données, les permissions et le guide (**reporté dans tous les documents le 16/11/2026**) |
| `Guide-publication-Google-Play-GANHO-Forum.docx` / `.pdf` | Guide pas à pas pour le client (généré par `build_guide_word.py`) |
| `LISEZMOI.md` | Cet index |

## Scripts et configuration

| Fichier | Rôle |
|---|---|
| `build_playstore.py` | Générateur unique des visuels : prépare, compose, vérifie (code 1 si un contrôle échoue) |
| `visuels.json` | Configuration : textes, textes alternatifs, couleurs, mise en page, sélection des 8 captures |
| `kit/` | Kit générique de visuels (copie de `xomiton-final/tools/playstore-kit/`, un ajout : `ecrans_images`) et règles Google (`google_rules.json`) |
| `capturer_ecrans.py` | Refait les captures de `sources/` (build web dans une copie temporaire, Playwright, filtre de personnages fictifs) |
| `build_pdf.py` | PDF de `PUBLICATION_PLAY_STORE.md` et contrôle des accents (.md, .docx, PDF) |
| `build_fiche_docx.py` | Fiche Word (contrôle des longueurs des textes) |
| `build_visuels.py` | Génère la v1 archivée de l'image de présentation (historique) |
| `.gitignore` | Ignore `.cache/`, `__pycache__/`, fichiers temporaires |

## Données et résultats

| Dossier | Contenu |
|---|---|
| `sources/` | 43 captures de l'application, 1080 × 1920 (rendu web, clair, nuit, états ; `21` à `24` ajoutées en v1.1) |
| `ressources/` | Logo monochrome blanc et encre, police Montserrat, icône de lancement 512 (copies de `design-system/` et de `tool/make_assets.py`) |
| `assets/feature-graphic-1024x500.png`, `assets/icon-512.png` | Image de présentation (v2) et icône |
| `assets/screenshots/` | 8 captures composées `01-fil.png` à `08-nuit.png` (jeu v1.1 : profil à onglets et signalement ajoutés) |
| `assets/rapport-controles.json` | Rapport des contrôles automatiques |
| `assets/alternatives/` | Variante discrète (sans logo arc-en-ciel) + `LISEZMOI.md` |
| `assets/archives/` | Anciens jeux de visuels (v1) + `LISEZMOI.md` |

## Commandes rapides

```bash
python build_playstore.py          # visuels + contrôles
python build_pdf.py                # PDF du dossier
python build_fiche_docx.py         # fiche Word (+ PDF via Word si disponible)
```
