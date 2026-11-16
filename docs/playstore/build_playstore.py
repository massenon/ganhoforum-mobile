#!/usr/bin/env python3
"""Générateur unique des visuels Google Play de GANHO Forum (comme `docs/playstore/build_playstore.py` de Xomiton).

Il prépare les sources, puis délègue la composition et les contrôles au kit générique `kit/build_playstore.py`
(copie du kit `tools/playstore-kit/` de Xomiton, un seul ajout : `feature_graphic.ecrans_images`).

Entrées  : `visuels.json` (textes, couleurs, mise en page), `sources/*.png` (captures RÉELLES de l'application Flutter rendue
           en WEB 360x640 x3, voir `capturer_ecrans.py` : PAS des captures natives Android), `ressources/` (logo blanc, police).
Sorties  : `assets/feature-graphic-1024x500.png`, `assets/screenshots/01-….png` à `08-….png` (1080x1920, RVB sans alpha),
           `assets/icon-512.png`, `assets/rapport-controles.json`
           + variante discrète (sans logo arc-en-ciel ni filet) dans `assets/alternatives/discret/` et son propre rapport.

    python build_playstore.py                      # préparer, produire (principal + variante discrète), vérifier
    python build_playstore.py --verifier           # vérifier seulement les PNG déjà produits
    python build_playstore.py --seulement 04-bd-bulles feature-graphic icone
    python build_playstore.py --sans-variante      # ne pas produire la variante discrète
    python build_playstore.py --regles             # règles Google codées et date de leur relecture

Code de sortie : 0 tout est conforme ; 1 au moins un contrôle échoue ; 2 configuration invalide.
Dépendances : pip install playwright pillow (Chrome ou Chromium ; variable PW_CHROMIUM pour indiquer l'exécutable).
Aucune étape ne lit de mot de passe ni de fichier de signature.
"""
from __future__ import annotations

import copy
import json
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ICI = Path(__file__).resolve().parent
sys.path.insert(0, str(ICI / "kit"))
import build_playstore as kit  # noqa: E402

CONFIG = ICI / "visuels.json"
CACHE = ICI / ".cache"
CONFIG_DISCRET = ICI / ".visuels-discret.json"          # généré, ignoré par Git
SORTIE_DISCRET = "assets/alternatives/discret"

# Identifiant de capture du dossier -> capture source prise sur l'application (dans sources/)
CHOIX = {
    "01-fil": "04-accueil-fil",
    "02-education": "08-education-liste",
    "03-fiche": "09-education-fiche",
    "04-bd-bulles": "11-bd-lecteur-bulles",
    "05-alerte": "13-alerte-chat",
    "06-profil": "21-profil-onglets",          # v1.1 : profil avec onglets (remplace « Mes alertes »)
    "07-signaler": "22-menu-signaler",         # v1.1 : menu Signaler / Bloquer (remplace « Pas à pas »)
    "08-nuit": "10-bd-liste-nuit",
}
# Captures v1.1 disponibles dans sources/ mais hors du jeu de 8 (réserve) :
#   22b-signalement-motifs (7 motifs), 23-stories (visionneuse), 24-education-a-la-une (carte « À la une »),
#   15-mes-alertes et 12-bd-pas-a-pas (retirées du jeu en v1.1).
INDIGO = (43, 51, 201)


def _dist(a, b) -> int:
    return max(abs(a[i] - b[i]) for i in range(3))


def _lum(c) -> float:
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def effacer_bandeau(im: Image.Image) -> Image.Image:
    """Retire le SnackBar « Alerte préparée… » resté affiché en bas de « Mes alertes » (notification transitoire :
    Google demande des captures sans notification). Le fond y est uni ; zone cherchée par différence avec ce fond."""
    px = im.load()
    w, h = im.size
    fond = px[w // 2, h - 400]
    ys = [y for y in range(h - 400, h) if any(_dist(px[x, y], fond) > 6 for x in range(40, w - 40, 4))]
    if not ys:
        return im
    d = ImageDraw.Draw(im)
    d.rectangle([0, min(ys) - 4, w, h], fill=fond)
    return im


def _boite(im: Image.Image, zone, fond, seuil=30):
    px = im.load()
    x0, y0, x1, y1 = zone
    pts = [(x, y) for y in range(y0, y1) for x in range(x0, x1) if _dist(px[x, y], fond) > seuil]
    if not pts:
        return None
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


def rendre_discret(im: Image.Image, emoji: bool = False) -> Image.Image:
    """Variante discrète : sans l'arc-en-ciel du logo d'en-tête ni le filet du haut (remplacés par le logo monochrome
    de la charte et un filet indigo). Reste visible : pastille « G » de l'assistant, illustrations des BD, émojis
    éventuels des publications fictives (l'émoji arc-en-ciel du fil est effacé s'il est détecté)."""
    im = im.convert("RGB")
    px = im.load()
    w, h = im.size
    # 1. filet : les 12 premières lignes, s'il est coloré (au moins 3 teintes distinctes)
    if len({px[x, 3] for x in range(0, w, 90)}) >= 3 and max(px[10, 3]) - min(px[10, 3]) > 40:
        ImageDraw.Draw(im).rectangle([0, 0, w, 11], fill=INDIGO)
    # 2. pastille du logo en en-tête (à droite, sous le filet)
    fond = px[w - 8, 100]
    zone = (w - 330, 14, w - 20, 170)
    b = _boite(im, zone, fond, 40)
    if b and 200 <= (b[2] - b[0]) <= 290 and 50 <= (b[3] - b[1]) <= 110:   # forme de la pastille (évite texte et illustrations)
        x0, y0, x1, y1 = b[0] - 4, b[1] - 4, b[2] + 4, b[3] + 4
        ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fond)
        nom = "logo-mono-blanc-832w.png" if _lum(fond) < 110 else "logo-mono-encre-832w.png"
        logo = Image.open(ICI / "ressources" / nom).convert("RGBA")
        bb = logo.getbbox()
        logo = logo.crop(bb)
        lw = x1 - x0 - 10
        logo = logo.resize((lw, round(logo.height * lw / logo.width)), Image.LANCZOS)
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        im.paste(logo, (cx - logo.width // 2, cy - logo.height // 2), logo)
    # 3. émoji arc-en-ciel d'un texte du fil (zone de la première publication)
    bgp = px[w - 20, 780]
    for (zx0, zy0, zx1, zy1) in ([(330, 740, 700, 830)] if emoji else []):
        sat = [(x, y) for y in range(zy0, zy1) for x in range(zx0, zx1)
               if max(px[x, y]) - min(px[x, y]) > 110 and _dist(px[x, y], bgp) > 60]
        if len(sat) > 150:
            xs, ys = [p[0] for p in sat], [p[1] for p in sat]
            ImageDraw.Draw(im).rectangle([min(xs) - 6, min(ys) - 6, max(xs) + 6, max(ys) + 6], fill=bgp)
    return im


def discret_profil(im: Image.Image) -> Image.Image:
    """Profil (v1.1) : remplace la bannière arc-en-ciel par un aplat indigo (l'avatar rond est restitué à l'identique)
    et efface l'émoji arc-en-ciel de la publication fictive."""
    orig = im.copy()
    px = im.load()
    w, h = im.size
    lignes = [y for y in range(100, 500) if len({px[x, y] for x in (500, 700, 900, 1000)}) >= 3
              and max(px[1000, y]) - min(px[1000, y]) > 100]
    if lignes:
        d = ImageDraw.Draw(im)
        d.rectangle([0, lignes[0], w, lignes[-1]], fill=INDIGO)
        masque = Image.new("L", im.size, 0)
        ImageDraw.Draw(masque).ellipse([174 - 118, 442 - 118, 174 + 118, 442 + 118], fill=255)
        im.paste(orig, (0, 0), masque)
    fond = px[w - 20, 1700]
    zone = (700, 1740, 830, 1840)
    sat = [(x, y) for y in range(zone[1], zone[3]) for x in range(zone[0], zone[2])
           if max(px[x, y]) - min(px[x, y]) > 110 and _dist(px[x, y], fond) > 60]
    if len(sat) > 150:
        xs, ys = [p[0] for p in sat], [p[1] for p in sat]
        ImageDraw.Draw(im).rectangle([min(xs) - 6, min(ys) - 6, max(xs) + 6, max(ys) + 6], fill=fond)
    return im


def preparer_sources() -> None:
    (CACHE / "src").mkdir(parents=True, exist_ok=True)
    (CACHE / "discret").mkdir(parents=True, exist_ok=True)
    for cid, nom in CHOIX.items():
        src = ICI / "sources" / f"{nom}.png"
        if not src.is_file():
            sys.exit(f"Source manquante : {src}")
        im = Image.open(src).convert("RGB")
        if cid == "06-mes-alertes":
            im = effacer_bandeau(im)
        im.save(CACHE / "src" / f"{cid}.png")
        d = rendre_discret(im.copy(), emoji=(cid == '01-fil'))
        if cid == "06-profil":
            d = discret_profil(d)
        d.save(CACHE / "discret" / f"{cid}.png")


def ecrire_config_discret() -> None:
    cfg = json.loads(CONFIG.read_text(encoding="utf-8"))
    cfg = copy.deepcopy(cfg)
    cfg["sortie"] = SORTIE_DISCRET
    cfg["cache"] = ".cache/kit-discret"
    for c in cfg["captures"]:
        c["source"]["image"] = f".cache/discret/{c['id']}.png"
    cfg["feature_graphic"]["fichier"] = "feature-graphic-1024x500.png"
    cfg.pop("icone", None)
    cfg.pop("fiche", None)
    CONFIG_DISCRET.write_text(json.dumps(cfg, ensure_ascii=False, indent=2), encoding="utf-8")


def main(argv: list[str]) -> int:
    sans_variante = "--sans-variante" in argv
    argv = [a for a in argv if a != "--sans-variante"]
    lecture_seule = any(a in argv for a in ("--verifier", "--regles", "--init"))
    if not lecture_seule:
        preparer_sources()
        ecrire_config_discret()
    args = list(argv)
    if "--config" not in args and "--init" not in args:
        args = ["--config", str(CONFIG), *args]
    code = kit.main(args)
    if not sans_variante and "--regles" not in argv and "--init" not in argv and "--seulement" not in argv:
        if not CONFIG_DISCRET.is_file():
            ecrire_config_discret()
        a2 = ["--config", str(CONFIG_DISCRET)] + (["--verifier"] if "--verifier" in argv else [])
        print("\n=== Variante discrète (assets/alternatives/discret/) ===")
        code = max(code or 0, kit.main(a2) or 0)
    return code or 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
