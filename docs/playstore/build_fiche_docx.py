#!/usr/bin/env python3
"""Fiche de publication Google Play de GANHO Forum au format Word (DOCX), + PDF si possible.

Lit PUBLICATION_PLAY_STORE.md (source de vérité) et produit
Fiche-publication-Play-Store-GANHO-Forum.docx avec python-docx : page de titre, titres,
tableaux à en-tête coloré, listes, citations, code, pied de page, puis les visuels.
Contrôle les longueurs des textes (balises DEBUT/FIN du .md) : le script ÉCHOUE
(code 1) si une limite Play est dépassée ou si une formule interdite apparaît.
PDF : tentative via LibreOffice (soffice) puis Microsoft Word (docx2pdf) ; sinon ignoré.

Usage : python build_fiche_docx.py        Dépendances : pip install python-docx pillow [docx2pdf]
"""
from __future__ import annotations

import re
import shutil
import subprocess
import sys
from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

ICI = Path(__file__).resolve().parent
SOURCE = ICI / "PUBLICATION_PLAY_STORE.md"
SORTIE = ICI / "Fiche-publication-Play-Store-GANHO-Forum.docx"
ASSETS = ICI / "assets"

PRIMAIRE, TEXTE, ATTENUE, FILET, FOND_CODE = "2B33C9", "17132B", "55506B", "E6DFF0", "F4F1FA"
LIMITES = {"nom": 30, "nom2": 30, "court": 80, "long": 4000, "notes": 500}
INTERDITS = ["service d'urgence", "service d\u2019urgence", "LGBTQIA", "anonymat total"]
BALISE = re.compile(r"<!--DEBUT:(\w+)-->(.*?)<!--FIN:\1-->", re.S)


def lire_textes(md: str) -> dict:
    return {m.group(1): m.group(2).strip() for m in BALISE.finditer(md)}


def controler(textes: dict) -> list:
    erreurs = []
    for cle, lim in LIMITES.items():
        if cle not in textes:
            erreurs.append("texte manquant : " + cle)
            continue
        n = len(textes[cle])
        print("  %-6s %5d / %d caractères" % (cle, n, lim))
        if n > lim:
            erreurs.append("%s dépasse la limite (%d > %d)" % (cle, n, lim))
    for cle, t in textes.items():
        for bad in INTERDITS:
            if bad.lower() in t.lower():
                erreurs.append("formule interdite dans %s : %s" % (cle, bad))
    if textes.get("nom") != textes.get("nom2"):
        erreurs.append("les deux champs nom diffèrent")
    return erreurs


def police(run, nom="Arial", taille=None, couleur=None, gras=None, italique=None):
    run.font.name = nom
    rpr = run._r.get_or_add_rPr()
    rf = rpr.find(qn("w:rFonts"))
    if rf is None:
        rf = OxmlElement("w:rFonts")
        rpr.append(rf)
    for a in ("w:ascii", "w:hAnsi", "w:cs", "w:eastAsia"):
        rf.set(qn(a), nom)
    if taille:
        run.font.size = Pt(taille)
    if couleur:
        run.font.color.rgb = RGBColor.from_string(couleur)
    if gras is not None:
        run.font.bold = gras
    if italique is not None:
        run.font.italic = italique


def fond(cell, hexa):
    pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), hexa)
    pr.append(shd)


def bordures(table):
    pr = table._tbl.tblPr
    b = OxmlElement("w:tblBorders")
    for n in ("top", "left", "bottom", "right", "insideH", "insideV"):
        e = OxmlElement("w:" + n)
        e.set(qn("w:val"), "single")
        e.set(qn("w:sz"), "4")
        e.set(qn("w:space"), "0")
        e.set(qn("w:color"), FILET)
        b.append(e)
    pr.append(b)


def entete_repete(row):
    pr = row._tr.get_or_add_trPr()
    e = OxmlElement("w:tblHeader")
    e.set(qn("w:val"), "true")
    pr.append(e)


JETONS = re.compile(r"(\*\*.+?\*\*|`[^`]+`|\[[^\]]+\]\([^)]+\))")


def inline(par, texte, taille=10, couleur=TEXTE, gras=False):
    texte = re.sub(r"<!--.*?-->", "", texte)
    for morceau in JETONS.split(texte):
        if not morceau:
            continue
        if morceau.startswith("**") and morceau.endswith("**"):
            police(par.add_run(morceau[2:-2]), taille=taille, couleur=couleur, gras=True)
        elif morceau.startswith("`") and morceau.endswith("`"):
            police(par.add_run(morceau[1:-1]), "Consolas", taille - 0.5, "7A1F5C", gras)
        elif morceau.startswith("["):
            m = re.match(r"\[([^\]]+)\]\(([^)]+)\)", morceau)
            police(par.add_run("%s (%s)" % (m.group(1), m.group(2))), taille=taille, couleur=PRIMAIRE, gras=gras)
        else:
            police(par.add_run(morceau), taille=taille, couleur=couleur, gras=gras)


def para(doc, texte, taille=10, espace=4, style=None):
    p = doc.add_paragraph(style=style)
    p.paragraph_format.space_after = Pt(espace)
    inline(p, texte, taille)
    return p


def cellules(ligne):
    ligne = ligne.strip().strip("|")
    return [c.strip() for c in re.split(r"(?<!\\)\|", ligne)]


def tableau(doc, lignes):
    tete = cellules(lignes[0])
    corps = [cellules(l) for l in lignes[2:]]
    n = len(tete)
    t = doc.add_table(rows=1, cols=n)
    bordures(t)
    for i, h in enumerate(tete):
        c = t.rows[0].cells[i]
        fond(c, PRIMAIRE)
        c.paragraphs[0].text = ""
        police(c.paragraphs[0].add_run(re.sub(r"`|\*\*", "", h)), taille=9, couleur="FFFFFF", gras=True)
    entete_repete(t.rows[0])
    for r in corps:
        row = t.add_row()
        for i in range(n):
            txt = r[i] if i < len(r) else ""
            row.cells[i].paragraphs[0].text = ""
            inline(row.cells[i].paragraphs[0], txt, taille=8.5)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)


def pied(doc):
    p = doc.sections[0].footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    police(p.add_run("GANHO Forum · dossier de publication Google Play · page "), taille=8, couleur=ATTENUE)
    r = p.add_run()
    police(r, taille=8, couleur=ATTENUE)
    for typ, txt in (("begin", None), (None, "PAGE"), ("end", None)):
        if typ:
            e = OxmlElement("w:fldChar")
            e.set(qn("w:fldCharType"), typ)
        else:
            e = OxmlElement("w:instrText")
            e.set(qn("xml:space"), "preserve")
            e.text = txt
        r._r.append(e)


def boite(doc, lignes, mono=False, gabarit=False):
    t = doc.add_table(rows=1, cols=1)
    bordures(t)
    c = t.rows[0].cells[0]
    fond(c, FOND_CODE)
    for k, ligne in enumerate(lignes):
        par = c.paragraphs[0] if k == 0 else c.add_paragraph()
        par.text = ""
        par.paragraph_format.space_after = Pt(0 if mono else 2)
        if mono:
            police(par.add_run(ligne), "Consolas", 8, TEXTE)
        else:
            inline(par, ligne, 9.5)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)


def construire(md: str, textes: dict) -> Document:
    doc = Document()
    sec = doc.sections[0]
    sec.page_width, sec.page_height = Cm(21), Cm(29.7)
    sec.left_margin = sec.right_margin = Cm(2)
    sec.top_margin = sec.bottom_margin = Cm(2)
    doc.styles["Normal"].font.name = "Arial"
    for s, taille in (("Heading 1", 18), ("Heading 2", 13), ("Heading 3", 11)):
        st = doc.styles[s]
        st.font.name = "Arial"
        st.font.size = Pt(taille)
        st.font.bold = True
        st.font.color.rgb = RGBColor.from_string(PRIMAIRE if s != "Heading 3" else TEXTE)
    pied(doc)
    for _ in range(4):
        doc.add_paragraph()
    p = doc.add_paragraph()
    police(p.add_run("Dossier de publication Google Play"), taille=12, couleur=ATTENUE, gras=True)
    p = doc.add_paragraph()
    police(p.add_run("GANHO Forum"), taille=34, couleur=PRIMAIRE, gras=True)
    p = doc.add_paragraph()
    police(p.add_run("app.ganho.forum · version 1.1.0 (code 2) · minSdk 24"), taille=12, couleur=TEXTE)
    p = doc.add_paragraph()
    police(p.add_run("Association Bénin Synergies PLUS (BESYP) · projet GANHO"), taille=11, couleur=ATTENUE)
    p = doc.add_paragraph()
    police(p.add_run("Document généré à partir de PUBLICATION_PLAY_STORE.md. Il ne remplace pas un avis juridique ; "
                     "les points « À FOURNIR » et « À CONFIRMER » ne sont pas réglés."),
           taille=9, couleur=ATTENUE, italique=True)
    f = ASSETS / "feature-graphic-1024x500.png"
    if f.exists():
        doc.add_paragraph()
        doc.add_picture(str(f), width=Cm(14))
    doc.add_paragraph().add_run().add_break(WD_BREAK.PAGE)

    lignes = md.splitlines()
    i = 0
    premier_titre = True
    while i < len(lignes):
        l = lignes[i]
        if l.startswith("```"):
            code = []
            i += 1
            while i < len(lignes) and not lignes[i].startswith("```"):
                code.append(lignes[i])
                i += 1
            i += 1
            boite(doc, code, mono=True)
            continue
        if l.startswith("# "):
            if premier_titre:
                premier_titre = False
            else:
                doc.add_heading(l[2:], 1)
        elif l.startswith("## "):
            doc.add_heading(l[3:].replace("`", ""), 2)
        elif l.startswith("### "):
            doc.add_heading(l[4:].replace("`", ""), 3)
        elif l.startswith("|"):
            blk = []
            while i < len(lignes) and lignes[i].startswith("|"):
                blk.append(lignes[i])
                i += 1
            tableau(doc, blk)
            continue
        elif l.startswith("> "):
            p = doc.add_paragraph()
            p.paragraph_format.left_indent = Cm(0.6)
            p.paragraph_format.space_after = Pt(6)
            inline(p, l[2:], 9.5, ATTENUE)
        elif re.match(r"^\s*[-•] ", l):
            para(doc, re.sub(r"^\s*[-•] ", "", l), style="List Bullet", espace=2)
        elif re.match(r"^\d+\. ", l):
            para(doc, re.sub(r"^\d+\. ", "", l), style="List Number", espace=2)
        elif l.strip().startswith("<!--DEBUT:"):
            cle = re.search(r"DEBUT:(\w+)", l).group(1)
            if "<!--FIN:" in l:
                txt = re.sub(r"<!--.*?-->", "", l).strip()
            else:
                bloc = []
                i += 1
                while "<!--FIN:" not in lignes[i]:
                    bloc.append(lignes[i])
                    i += 1
                txt = "\n".join(bloc).strip()
            boite(doc, txt.split("\n"))
            p = doc.add_paragraph()
            police(p.add_run("%d caractères (limite %d)" % (len(textes[cle]), LIMITES[cle])),
                   taille=8, couleur=ATTENUE, italique=True)
        elif l.strip():
            para(doc, l)
        i += 1
    doc.add_page_break()
    doc.add_heading("Annexe : visuels produits", 1)
    for img, larg, leg in (("feature-graphic-1024x500.png", 15, "Image de présentation 1024 × 500 (build_playstore.py)"),
                           ("icon-512.png", 4, "Icône 512 × 512 (icône de lancement, à valider)")):
        f = ASSETS / img
        if f.exists():
            doc.add_picture(str(f), width=Cm(larg))
            p = doc.add_paragraph()
            police(p.add_run(leg), taille=8.5, couleur=ATTENUE, italique=True)
    return doc


def pdf() -> bool:
    soffice = shutil.which("soffice") or next(
        (p for p in (r"C:\Program Files\LibreOffice\program\soffice.exe",
                     r"C:\Program Files (x86)\LibreOffice\program\soffice.exe") if Path(p).exists()), None)
    cible = ICI / (SORTIE.stem + ".pdf")
    if soffice:
        subprocess.run([soffice, "--headless", "--convert-to", "pdf", "--outdir", str(ICI), str(SORTIE)], check=False)
        return cible.exists()
    # Repli : Microsoft Word par COM (PowerShell), sans module Python supplémentaire.
    script = ("$w=New-Object -ComObject Word.Application;$w.Visible=$false;try{"
              "$d=$w.Documents.Open('%s');$d.SaveAs([ref]'%s',[ref]17);$d.Close()}finally{$w.Quit()}"
              % (SORTIE, cible))
    try:
        subprocess.run(["powershell", "-NoProfile", "-Command", script], check=False, capture_output=True, timeout=180)
    except Exception as e:  # noqa: BLE001
        print("PDF non produit :", type(e).__name__, str(e)[:120])
    return cible.exists()


def main():
    md = SOURCE.read_text(encoding="utf-8")
    textes = lire_textes(md)
    print("Contrôle des longueurs :")
    err = controler(textes)
    if err:
        print("ERREURS :")
        for e in err:
            print(" -", e)
        sys.exit(1)
    construire(md, textes).save(SORTIE)
    print("OK :", SORTIE.name, SORTIE.stat().st_size // 1024, "Ko")
    print("PDF :", "produit" if pdf() else "non produit (docx seulement)")


if __name__ == "__main__":
    main()
