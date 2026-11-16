# Variantes conservées des visuels

| Dossier | Description | Remarque |
|---|---|---|
| `discret/screenshots/01-fil.png` à `08-pas-a-pas.png` | Les 8 captures de `assets/screenshots/` avec le **logo d'en-tête arc-en-ciel remplacé par le logo monochrome** de la charte (blanc ou encre selon le fond), le **filet arc-en-ciel du haut remplacé par un filet indigo** et l'**émoji arc-en-ciel** du fil effacé (capture 01). | **Retouche des captures** : le logo n'est plus celui que l'application affiche. Restent visibles : pastille « G » de l'assistant (05), rayures arc-en-ciel des illustrations de BD (04, 07, 08). À proposer au client si la discrétion prime ; à déclarer comme retouche si Google ou une revue l'interroge. Générée par `build_playstore.py` (fonction `rendre_discret`). |
| `discret/feature-graphic-1024x500.png` | Image de présentation composée avec les mêmes écrans discrets (identique à la principale, dont les écrans latéraux sont déjà discrets). | |
| `discret/rapport-controles.json` | Rapport de contrôles de cette variante (117 contrôles). | Produit à chaque exécution de `build_playstore.py` ; échec = code de sortie 1. |

Contrairement aux variantes de Xomiton, celles-ci **sont contrôlées** par `build_playstore.py` (`--verifier` les relit aussi). Version retenue par défaut pour la fiche : `../screenshots/` (fidèle à l'application), sauf décision contraire du client.
