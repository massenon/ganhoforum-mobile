#!/usr/bin/env python3
"""Produit l'image de présentation Google Play (1024 x 500) de GANHO Forum.

Sources : design-system/logo (logo lettres blanches), jetons design-system/tokens/tokens.css.
Aucune photo, aucun visage, aucun drapeau ni arc-en-ciel (logo monochrome blanc) (discrétion : voir PUBLICATION_PLAY_STORE.md §2).
GÉNÉRATEUR DE LA VERSION v1 (ARCHIVÉE) : l'image de présentation et l'icône actuelles sont produites par
build_playstore.py (kit). Ce script ne touche plus à assets/feature-graphic-1024x500.png : il régénère la v1 dans
assets/archives/v1-2026-11-16-build_visuels/ (voir assets/archives/LISEZMOI.md) et laisse l'icône à build_playstore.py.
Sortie : assets/archives/v1-2026-11-16-build_visuels/feature-graphic-1024x500.png (24 bits, sans transparence)
Usage : python build_visuels.py     Dépendance : pip install pillow
"""
from __future__ import annotations
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ICI = Path(__file__).resolve().parent
RACINE = ICI.parents[2]            # C:\Projects\ganho
LOGO = RACINE / "design-system" / "logo"
OUT = ICI / "assets" / "archives" / "v1-2026-11-16-build_visuels"
OUT.mkdir(parents=True, exist_ok=True)

INK = (11, 11, 20); INK2 = (23, 19, 43); VIOLET = (91, 43, 184); INDIGO = (43, 51, 201)
SPECTRE = [(91, 43, 184), (43, 51, 201), (10, 102, 232), (15, 139, 109)]  # violet > indigo > bleu > turquoise : pas d'arc-en-ciel (discrétion)
W, H = 1024, 500

def police(taille, gras=False):
    for nom in (("segoeuib.ttf" if gras else "segoeui.ttf"), ("arialbd.ttf" if gras else "arial.ttf"), "DejaVuSans.ttf"):
        for dossier in ("C:/Windows/Fonts/", ""):
            try:
                return ImageFont.truetype(dossier + nom, taille)
            except OSError:
                pass
    return ImageFont.load_default()

def degrade():
    img = Image.new("RGB", (W, H), INK)
    px = img.load()
    for y in range(H):
        for x in range(W):
            t = min(1.0, max(0.0, (x / W) * 0.7 + (y / H) * 0.3))
            a, b = INK2, VIOLET
            u = t ** 1.6
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * u * 0.85) for i in range(3))
    return img

def main():
    img = degrade()
    d = ImageDraw.Draw(img)
    # filet fin en bas, tons froids de la charte (volontairement sans arc-en-ciel)
    seg = W / len(SPECTRE)
    for i, c in enumerate(SPECTRE):
        d.rectangle([int(i * seg), H - 10, int((i + 1) * seg), H], fill=c)
    # cercles décoratifs doux
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0)); od = ImageDraw.Draw(ov)
    od.ellipse([640, -120, 1160, 400], fill=(255, 255, 255, 18))
    od.ellipse([760, 160, 1100, 500], fill=(143, 162, 255, 28))
    img = Image.alpha_composite(img.convert("RGBA"), ov)
    # logo
    logo = Image.open(LOGO / "logo-mono-blanc-832w.png").convert("RGBA")
    lw = 420; lh = int(logo.height * lw / logo.width)
    logo = logo.resize((lw, lh), Image.LANCZOS)
    img.alpha_composite(logo, (72, 96))
    d = ImageDraw.Draw(img)
    d.text((72, 96 + lh + 34), "Forum, ressources et alerte", font=police(40, True), fill=(255, 255, 255))
    d.text((72, 96 + lh + 90), "S'informer, échanger, être écouté·e", font=police(27), fill=(185, 180, 208))
    # symbole G à droite
    sym = Image.open(LOGO / "symbole-g-blanc.png").convert("RGBA")
    sym = sym.resize((300, 300), Image.LANCZOS)
    alpha = sym.getchannel("A").point(lambda v: int(v * 0.92))
    sym.putalpha(alpha)
    img.alpha_composite(sym, (W - 300 - 90, 100))
    img.convert("RGB").save(OUT / "feature-graphic-1024x500.png", optimize=True)
    for f in ("feature-graphic-1024x500.png",):
        im = Image.open(OUT / f); print(f, im.size, im.mode, (OUT / f).stat().st_size // 1024, "Ko")

if __name__ == "__main__":
    main()
