#!/usr/bin/env python3
"""PDF du dossier de publication Google Play de GANHO Forum (comme `build_pdf.py` de Xomiton, adapté à Windows).

    PUBLICATION_PLAY_STORE.md --python-markdown (ou pandoc s'il est installé)--> HTML UTF-8 --Chrome/Playwright--> PUBLICATION_PLAY_STORE.pdf

La fiche Word (`Fiche-publication-Play-Store-GANHO-Forum.docx`) est produite par `build_fiche_docx.py` ; son PDF a été obtenu
par Word (automatisation COM) car LibreOffice est absent de ce poste : ce script ne le régénère pas, il le CONTRÔLE seulement.

Règles contre la corruption des accents : UTF-8 partout, <meta charset>, police Montserrat embarquée en base64
(ressources/Montserrat-latin-normal.woff2) ; le script ÉCHOUE (code 1) si un U+FFFD ou un motif de mojibake est trouvé dans
les .md, le .docx (word/document.xml) ou le texte extrait des PDF.

Usage :  python build_pdf.py [--verifier]      (--verifier : contrôles seulement)
Dépendances : pip install markdown playwright pymupdf (Chrome installé, ou variable PW_CHROMIUM = exécutable Chromium).
"""
from __future__ import annotations

import base64
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

os.environ.update({"PYTHONUTF8": "1"})

ICI = Path(__file__).resolve().parent
MD = ICI / "PUBLICATION_PLAY_STORE.md"
PDF_MD = ICI / "PUBLICATION_PLAY_STORE.pdf"
DOCX = ICI / "Fiche-publication-Play-Store-GANHO-Forum.docx"
PDF_DOCX = ICI / "Fiche-publication-Play-Store-GANHO-Forum.pdf"
POLICE = ICI / "ressources" / "Montserrat-latin-normal.woff2"

TITRE = "Publication Play Store — GANHO Forum"  # tiret cadratin, jamais en argument de commande

# Mojibake : séquences UTF-8 relues en Latin-1/CP1252 (la lettre A circonflexe seule est légitime : « Âge »).
MOJIBAKE = re.compile("�|Ã[-ÿ]|â€|â|Â[-¿]")

MODELE = """<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>@TITRE@</title>
<style>
@CSS@
</style>
</head>
<body>
<header class="page-titre"><p class="surtitre">Dossier de publication</p><p class="titre-doc">@TITRE@</p></header>
@BODY@
</body>
</html>
"""

CSS = """
@page { size: A4; margin: 20mm 18mm 22mm 18mm; }
:root { --primaire:#2B33C9; --texte:#1B1630; --attenue:#5B5670; --filet:#E4DCE6; --fond:#FBF7FA; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { font-family: "Montserrat", "Inter", "DejaVu Sans", sans-serif; font-size: 9.6pt; line-height: 1.55;
       color: var(--texte); font-weight: 400; text-rendering: optimizeLegibility; font-kerning: normal; }
.page-titre { border-bottom: 3px solid var(--primaire); margin-bottom: 14pt; padding-bottom: 8pt; text-align: left; }
.surtitre { margin: 0; font-size: 8pt; letter-spacing: .12em; text-transform: uppercase; color: var(--attenue); font-weight: 600; }
.titre-doc { margin: 2pt 0 0; font-size: 20pt; font-weight: 700; color: var(--primaire); line-height: 1.2; }
h1, h2, h3, h4 { font-family: "Montserrat", "Inter", sans-serif; text-align: left; hyphens: manual; break-after: avoid;
                 line-height: 1.25; text-wrap: balance; }
h1 { font-size: 15pt; margin: 14pt 0 8pt; }
h2 { font-size: 13pt; color: var(--primaire); margin: 20pt 0 8pt; padding-bottom: 3pt; border-bottom: 1px solid var(--filet); }
h3 { font-size: 10.8pt; margin: 14pt 0 5pt; }
h4 { font-size: 9.8pt; margin: 10pt 0 4pt; }
/* Paragraphes de contenu : justifiés avec césure française. */
p { margin: 0 0 7pt; text-align: justify; hyphens: auto; -webkit-hyphens: auto; text-wrap: pretty;
    orphans: 3; widows: 3; overflow-wrap: break-word; }
a, code { overflow-wrap: anywhere; word-break: normal; }
a { color: var(--primaire); text-decoration: none; }
code { font-family: "DejaVu Sans Mono", monospace; font-size: .84em; color: var(--primaire); background: #EEF0FB;
       padding: 0 2pt; border-radius: 2pt; hyphens: manual; }
pre { background: #F4F2F8; border: 1px solid var(--filet); border-radius: 4pt; padding: 7pt 9pt; text-align: left;
      white-space: pre-wrap; overflow-wrap: anywhere; break-inside: avoid; }
pre code { background: none; padding: 0; color: var(--texte); }
/* Listes courtes, tableaux, légendes : alignés à gauche. */
ul, ol { margin: 0 0 8pt; padding-left: 16pt; text-align: left; }
li { margin: 0 0 3pt; text-align: left; hyphens: manual; }
li p { text-align: left; }
table { border-collapse: collapse; width: 100%; margin: 6pt 0 12pt; font-size: 8.3pt; line-height: 1.4; text-align: left; }
th, td { border: 1px solid var(--filet); padding: 4pt 5pt; vertical-align: top; text-align: left; hyphens: manual;
         overflow-wrap: break-word; word-break: normal; }
td code { overflow-wrap: anywhere; font-size: .8em; }
th { background: var(--primaire); color: #fff; font-weight: 600; }
tr { break-inside: avoid; }
thead { display: table-header-group; }
tbody tr:nth-child(even) td { background: var(--fond); }
td p, th p { text-align: left; margin: 0; hyphens: manual; }
blockquote { margin: 8pt 0 10pt; padding: 7pt 11pt; border-left: 4px solid var(--primaire); background: #EEF0FF; break-inside: avoid; }
blockquote p { margin: 0 0 5pt; font-size: 9.2pt; }
blockquote p:last-child { margin-bottom: 0; }
figcaption, caption { text-align: left; font-size: 8pt; color: var(--attenue); }
input[type=checkbox] { margin: 0 5pt 0 0; vertical-align: -1pt; }
img { max-width: 100%; }
hr { border: 0; border-top: 1px solid var(--filet); margin: 12pt 0; }
"""


def police_css() -> str:
    if not POLICE.is_file():
        print("Avertissement : police Montserrat absente, repli sur les polices système.", file=sys.stderr)
        return ""
    donnees = base64.b64encode(POLICE.read_bytes()).decode("ascii")
    return ('@font-face { font-family: "Montserrat"; font-style: normal; font-weight: 100 900; '
            f'src: url(data:font/woff2;base64,{donnees}) format("woff2"); }}\n')


def md_vers_html(texte: str) -> str:
    if shutil.which("pandoc"):
        r = subprocess.run(["pandoc", "-f", "gfm+hard_line_breaks", "-t", "html5", "--wrap=none"], input=texte,
                           capture_output=True, text=True, encoding="utf-8", env={**os.environ, "PYTHONUTF8": "1"})
        if r.returncode == 0:
            return r.stdout
    import markdown  # noqa: PLC0415

    return markdown.markdown(texte, extensions=["tables", "fenced_code", "sane_lists", "nl2br"], output_format="html5")


def navigateur(pw):
    exe = os.environ.get("PW_CHROMIUM") or os.environ.get("XM_CHROMIUM")
    if exe and Path(exe).is_file():
        return pw.chromium.launch(executable_path=exe, args=["--lang=fr-FR"])
    try:
        return pw.chromium.launch(channel="chrome", args=["--lang=fr-FR"])
    except Exception:  # noqa: BLE001
        return pw.chromium.launch(args=["--lang=fr-FR"])


def md_vers_pdf(travail: Path) -> None:
    from playwright.sync_api import sync_playwright

    corps = md_vers_html(MD.read_text(encoding="utf-8"))
    contenu = MODELE.replace("@TITRE@", TITRE).replace("@CSS@", police_css() + CSS).replace("@BODY@", corps)
    html = travail / "dossier.html"
    html.write_text(contenu, encoding="utf-8")
    pied = ('<div style="width:100%;font-size:7.5pt;font-family:Arial,sans-serif;color:#5B5670;padding:0 18mm;'
            'display:flex;justify-content:space-between;"><span>GANHO Forum · Publication Play Store</span>'
            '<span>Page <span class="pageNumber"></span> sur <span class="totalPages"></span></span></div>')
    with sync_playwright() as pw:
        nav = navigateur(pw)
        page = nav.new_page()
        page.goto(html.as_uri(), wait_until="load")
        page.evaluate("document.fonts.ready")
        page.emulate_media(media="print")
        page.pdf(path=str(PDF_MD), format="A4", print_background=True, prefer_css_page_size=True,
                 display_header_footer=True, header_template="<span></span>", footer_template=pied,
                 margin={"top": "20mm", "bottom": "22mm", "left": "18mm", "right": "18mm"})
        nav.close()
    print(f"OK : {PDF_MD.name}")


def anomalies(texte: str, origine: str) -> list[str]:
    return [f"{origine} : ligne {n} : {m.group(0)!r} dans « {l.strip()[:70]} »"
            for n, l in enumerate(texte.splitlines(), 1) for m in [MOJIBAKE.search(l)] if m]


def texte_pdf(chemin: Path) -> str:
    import pymupdf

    with pymupdf.open(chemin) as doc:
        return "\n".join(p.get_text() for p in doc)


def verifier() -> int:
    problemes: list[str] = []
    for md in sorted(ICI.glob("*.md")):
        problemes += anomalies(md.read_text(encoding="utf-8"), md.name)
    if DOCX.is_file():
        with zipfile.ZipFile(DOCX) as z:
            problemes += anomalies(z.read("word/document.xml").decode("utf-8"), f"{DOCX.name}:word/document.xml")
    for pdf in (PDF_MD, PDF_DOCX):
        if not pdf.is_file():
            problemes.append(f"{pdf.name} : absent")
            continue
        texte = texte_pdf(pdf)
        problemes += anomalies(texte, pdf.name)
        for attendu in ("é", "è", "à"):
            if attendu not in texte:
                problemes.append(f"{pdf.name} : caractère {attendu!r} absent du texte extrait")
    if PDF_MD.is_file() and TITRE not in texte_pdf(PDF_MD)[:600]:
        problemes.append(f"{PDF_MD.name} : titre attendu absent")
    if problemes:
        print("ÉCHEC : caractères corrompus ou fichier manquant :", file=sys.stderr)
        print("\n".join(problemes[:40]), file=sys.stderr)
        return 1
    print("Contrôles OK : aucun U+FFFD ni mojibake (.md, .docx, 2 PDF) ; titre avec tiret cadratin intact.")
    return 0


def main() -> int:
    if "--verifier" not in sys.argv:
        with tempfile.TemporaryDirectory(prefix="gh-pdf-") as t:
            md_vers_pdf(Path(t))
    return verifier()


if __name__ == "__main__":
    sys.exit(main())
