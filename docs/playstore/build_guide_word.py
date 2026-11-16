#!/usr/bin/env python3
"""Guide pas a pas de PUBLICATION de GANHO Forum sur Google Play (Word, + PDF par Word COM).

Sortie : Guide-publication-Google-Play-GANHO-Forum.docx (+ .pdf).
Les textes de la fiche (nom, descriptions, notes) sont LUS dans PUBLICATION_PLAY_STORE.md
(balises DEBUT/FIN) pour rester identiques a la source ; les limites Play sont controlees.
Aucun mot de passe, aucun secret n'est ecrit ici. key.properties n'est jamais lu.

Usage : python build_guide_word.py        Dependances : pip install python-docx
"""
from __future__ import annotations

import re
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
SORTIE = ICI / "Guide-publication-Google-Play-GANHO-Forum.docx"
ASSETS = ICI / "assets"

PRIMAIRE, TEXTE, ATTENUE, FILET, FOND_CODE = "2B33C9", "17132B", "55506B", "E6DFF0", "F4F1FA"
FOND_ATT, BORD_ATT = "FFF1DC", "C26A00"
FOND_INFO, BORD_INFO = "E8ECFF", "2B33C9"
FOND_OK, BORD_OK = "E3F5EA", "1F7A47"
LIMITES = {"nom": 30, "court": 80, "long": 4000, "notes": 500}
BALISE = re.compile(r"<!--DEBUT:(\w+)-->(.*?)<!--FIN:\1-->", re.S)
INTERDITS = ["service d'urgence", "service d\u2019urgence", "LGBTQIA"]


# ----------------------------------------------------------------- outils Word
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


def bordures(table, couleur=FILET, gauche=None):
    pr = table._tbl.tblPr
    b = OxmlElement("w:tblBorders")
    for n in ("top", "left", "bottom", "right", "insideH", "insideV"):
        e = OxmlElement("w:" + n)
        e.set(qn("w:val"), "single")
        e.set(qn("w:sz"), "12" if (n == "left" and gauche) else "4")
        e.set(qn("w:space"), "0")
        e.set(qn("w:color"), gauche if (n == "left" and gauche) else couleur)
        b.append(e)
    pr.append(b)


def largeurs(table, cms):
    table.autofit = False
    for row in table.rows:
        for i, w in enumerate(cms):
            if i < len(row.cells):
                row.cells[i].width = Cm(w)


def entete_repete(row):
    pr = row._tr.get_or_add_trPr()
    e = OxmlElement("w:tblHeader")
    e.set(qn("w:val"), "true")
    pr.append(e)


def pas_couper(row):
    pr = row._tr.get_or_add_trPr()
    e = OxmlElement("w:cantSplit")
    e.set(qn("w:val"), "true")
    pr.append(e)


JETONS = re.compile(r"(\*\*.+?\*\*|`[^`]+`)")


def inline(par, texte, taille=10, couleur=TEXTE, gras=False):
    for morceau in JETONS.split(texte):
        if not morceau:
            continue
        if morceau.startswith("**") and morceau.endswith("**"):
            police(par.add_run(morceau[2:-2]), taille=taille, couleur=couleur, gras=True)
        elif morceau.startswith("`") and morceau.endswith("`"):
            police(par.add_run(morceau[1:-1]), "Consolas", taille - 0.5, "7A1F5C", gras)
        else:
            police(par.add_run(morceau), taille=taille, couleur=couleur, gras=gras)


class G:
    """Constructeur du document."""

    def __init__(self):
        self.doc = Document()
        d = self.doc
        s = d.sections[0]
        s.page_width, s.page_height = Cm(21), Cm(29.7)
        s.left_margin = s.right_margin = Cm(2)
        s.top_margin = s.bottom_margin = Cm(2)
        d.styles["Normal"].font.name = "Arial"
        for nom, t in (("Heading 1", 18), ("Heading 2", 13), ("Heading 3", 11)):
            st = d.styles[nom]
            st.font.name = "Arial"
            st.font.size = Pt(t)
            st.font.bold = True
            st.font.color.rgb = RGBColor.from_string(PRIMAIRE if nom != "Heading 3" else TEXTE)
        self.nb_h1 = self.nb_h2 = self.nb_tab = self.nb_etapes = 0

    # texte
    def p(self, texte, taille=10, espace=4, couleur=TEXTE, italique=False):
        par = self.doc.add_paragraph()
        par.paragraph_format.space_after = Pt(espace)
        inline(par, texte, taille, couleur)
        if italique:
            for r in par.runs:
                r.font.italic = True
        return par

    def puces(self, items, numerote=False):
        for it in items:
            par = self.doc.add_paragraph(style="List Number" if numerote else "List Bullet")
            par.paragraph_format.space_after = Pt(2)
            inline(par, it, 10)
        self.doc.add_paragraph().paragraph_format.space_after = Pt(0)

    def h1(self, titre, saut=True):
        if saut and self.nb_h1 > 0:
            self.doc.add_page_break()
        self.nb_h1 += 1
        self.doc.add_heading(titre, 1)

    def h2(self, titre):
        self.nb_h2 += 1
        self.doc.add_heading(titre, 2)

    def h3(self, titre):
        self.doc.add_heading(titre, 3)

    # boites
    def encadre(self, genre, titre, lignes):
        fonds = {"attention": (FOND_ATT, BORD_ATT), "info": (FOND_INFO, BORD_INFO), "ok": (FOND_OK, BORD_OK)}
        f, b = fonds[genre]
        t = self.doc.add_table(rows=1, cols=1)
        bordures(t, FILET, gauche=b)
        c = t.rows[0].cells[0]
        fond(c, f)
        pas_couper(t.rows[0])
        par = c.paragraphs[0]
        par.paragraph_format.space_after = Pt(2)
        police(par.add_run(titre), taille=10, couleur=b, gras=True)
        for l in lignes:
            q = c.add_paragraph()
            q.paragraph_format.space_after = Pt(2)
            inline(q, l, 9.5)
        self.doc.add_paragraph().paragraph_format.space_after = Pt(2)

    def attention(self, lignes, titre="ATTENTION"):
        self.encadre("attention", titre, lignes)

    def info(self, lignes, titre="À SAVOIR"):
        self.encadre("info", titre, lignes)

    def ok(self, lignes, titre="RÉSULTAT ATTENDU"):
        self.encadre("ok", titre, lignes)

    def code(self, lignes):
        t = self.doc.add_table(rows=1, cols=1)
        bordures(t)
        c = t.rows[0].cells[0]
        fond(c, FOND_CODE)
        for k, l in enumerate(lignes):
            par = c.paragraphs[0] if k == 0 else c.add_paragraph()
            par.paragraph_format.space_after = Pt(0)
            police(par.add_run(l), "Consolas", 8, TEXTE)
        self.doc.add_paragraph().paragraph_format.space_after = Pt(2)

    def copier(self, titre, texte, limite=None):
        """Texte a copier-coller dans la console, avec compteur."""
        self.p("**%s**" % titre, 9.5, 2)
        t = self.doc.add_table(rows=1, cols=1)
        bordures(t, BORD_INFO)
        c = t.rows[0].cells[0]
        fond(c, FOND_CODE)
        for k, l in enumerate(texte.split("\n")):
            par = c.paragraphs[0] if k == 0 else c.add_paragraph()
            par.paragraph_format.space_after = Pt(2)
            police(par.add_run(l), taille=9, couleur=TEXTE)
        if limite:
            par = self.doc.add_paragraph()
            police(par.add_run("%d caractères sur %d autorisés" % (len(texte), limite)),
                   taille=8, couleur=ATTENUE, italique=True)
        else:
            self.doc.add_paragraph().paragraph_format.space_after = Pt(2)

    # tableaux
    def tableau(self, tete, lignes, cms=None, taille=8.5):
        self.nb_tab += 1
        t = self.doc.add_table(rows=1, cols=len(tete))
        bordures(t)
        for i, h in enumerate(tete):
            c = t.rows[0].cells[i]
            fond(c, PRIMAIRE)
            police(c.paragraphs[0].add_run(h), taille=9, couleur="FFFFFF", gras=True)
        entete_repete(t.rows[0])
        for r in lignes:
            row = t.add_row()
            pas_couper(row)
            for i in range(len(tete)):
                row.cells[i].paragraphs[0].text = ""
                inline(row.cells[i].paragraphs[0], r[i] if i < len(r) else "", taille)
        if cms:
            largeurs(t, cms)
        self.doc.add_paragraph().paragraph_format.space_after = Pt(2)

    def etape(self, num, titre, qui, ou=None, quoi=None, resultat=None, erreurs=None):
        """Bloc d'etape : en-tete colore + lignes Ou / Quoi / Resultat / Erreurs."""
        self.nb_etapes += 1
        self.nb_tab += 1
        t = self.doc.add_table(rows=1, cols=2)
        bordures(t)
        tete = t.rows[0]
        m = tete.cells[0].merge(tete.cells[1])
        fond(m, PRIMAIRE)
        par = m.paragraphs[0]
        police(par.add_run("Étape %s · %s" % (num, titre)), taille=10.5, couleur="FFFFFF", gras=True)
        police(par.add_run("      Qui : %s" % qui), taille=9, couleur="FFE9A8", gras=True)
        pas_couper(tete)
        for etiquette, contenu, fd in (("Où cliquer", ou, None), ("Quoi faire / saisir", quoi, None),
                                       ("Résultat attendu", resultat, "EEF8F1"),
                                       ("Erreurs fréquentes", erreurs, "FFF6EA")):
            if not contenu:
                continue
            row = t.add_row()
            c0, c1 = row.cells
            fond(c0, fd or FOND_CODE)
            if fd:
                fond(c1, fd)
            police(c0.paragraphs[0].add_run(etiquette), taille=8.5, couleur=ATTENUE, gras=True)
            items = contenu if isinstance(contenu, list) else [contenu]
            for k, it in enumerate(items):
                q = c1.paragraphs[0] if k == 0 else c1.add_paragraph()
                q.paragraph_format.space_after = Pt(2)
                if it.startswith("$ "):
                    police(q.add_run(it[2:]), "Consolas", 8, TEXTE)
                else:
                    inline(q, ("• " if len(items) > 1 else "") + it, 9)
        largeurs(t, [3.2, 13.8])
        self.doc.add_paragraph().paragraph_format.space_after = Pt(4)


def champ(par, code):
    r = par.add_run()
    police(r, taille=8, couleur=ATTENUE)
    for typ, txt in (("begin", None), (None, code), ("separate", None), (None, "1"), ("end", None)):
        if typ:
            e = OxmlElement("w:fldChar")
            e.set(qn("w:fldCharType"), typ)
        elif txt == "1":
            e = OxmlElement("w:t")
            e.text = "1"
        else:
            e = OxmlElement("w:instrText")
            e.set(qn("xml:space"), "preserve")
            e.text = txt
        r._r.append(e)


def pied(doc):
    p = doc.sections[0].footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    police(p.add_run("GANHO Forum · guide de publication Google Play · page "), taille=8, couleur=ATTENUE)
    champ(p, "PAGE")
    police(p.add_run(" sur "), taille=8, couleur=ATTENUE)
    champ(p, "NUMPAGES")


def sommaire(doc):
    p = doc.add_paragraph()
    police(p.add_run("Sommaire"), taille=18, couleur=PRIMAIRE, gras=True)
    par = doc.add_paragraph()
    r = par.add_run()
    for typ, txt in (("begin", None), (None, ' TOC \\o "1-2" \\h \\z \\u '), ("separate", None),
                     (None, "Clic droit > Mettre à jour le champ pour afficher le sommaire."), ("end", None)):
        if typ:
            e = OxmlElement("w:fldChar")
            e.set(qn("w:fldCharType"), typ)
        elif txt.startswith("Clic"):
            e = OxmlElement("w:t")
            e.text = txt
        else:
            e = OxmlElement("w:instrText")
            e.set(qn("xml:space"), "preserve")
            e.text = txt
        r._r.append(e)
    # demande a Word de mettre a jour les champs a l'ouverture
    s = doc.settings.element
    u = OxmlElement("w:updateFields")
    u.set(qn("w:val"), "true")
    s.append(u)


# ------------------------------------------------------------------ contenu
def lire_textes():
    md = SOURCE.read_text(encoding="utf-8")
    t = {m.group(1): m.group(2).strip() for m in BALISE.finditer(md)}
    err = []
    for k, lim in LIMITES.items():
        if k not in t:
            err.append("texte manquant : " + k)
        elif len(t[k]) > lim:
            err.append("%s depasse %d" % (k, lim))
        else:
            print("  %-6s %5d / %d" % (k, len(t[k]), lim))
    for k, v in t.items():
        for bad in INTERDITS:
            if bad.lower() in v.lower():
                err.append("formule interdite dans %s : %s" % (k, bad))
    if err:
        print("ERREURS :", *err, sep="\n - ")
        sys.exit(1)
    return t


def page_garde(g: G):
    d = g.doc
    for _ in range(3):
        d.add_paragraph()
    police(d.add_paragraph().add_run("Guide pas à pas"), taille=12, couleur=ATTENUE, gras=True)
    police(d.add_paragraph().add_run("Publier GANHO Forum sur Google Play"), taille=30, couleur=PRIMAIRE, gras=True)
    police(d.add_paragraph().add_run("Application Android app.ganho.forum · version 1.1.0 (code 2) · minSdk 24"),
           taille=12, couleur=TEXTE)
    police(d.add_paragraph().add_run("Pour l'association Bénin Synergies PLUS (BESYP) · projet GANHO"),
           taille=11, couleur=ATTENUE)
    d.add_paragraph()
    f = ASSETS / "feature-graphic-1024x500.png"
    if f.exists():
        d.add_picture(str(f), width=Cm(13))
    d.add_paragraph()
    g.attention([
        "**Date de rédaction : 16 novembre 2026.** Les écrans et les libellés de la Google Play Console changent souvent : "
        "si un bouton n'a plus exactement le nom écrit ici, cherchez le plus proche. Les exigences de Google (âge de la "
        "cible, nombre de testeurs, formulaires) évoluent aussi : relisez la page officielle citée avant d'agir.",
        "**État réel du projet (mise à jour version 1.1.0, 16 novembre 2026).** Le code de l'application est écrit "
        "(signalement, blocage, suppression du compte, profils, stories, recherche, partage), mais elle n'a PAS encore "
        "été compilée en paquet AAB sur ce poste (les licences Android ne sont pas acceptées) et n'a PAS été testée sur "
        "un téléphone ou un émulateur Android. Le serveur v1.1 et la politique de confidentialité à jour ne sont pas "
        "encore en ligne (§4.5). Les commandes viennent de la documentation Flutter et du dossier du projet : si l'une "
        "échoue, notez le message exact.",
        "**Pas de captures de la Play Console** : aucune n'a pu être obtenue légitimement (il faut un compte "
        "développeur). Les écrans sont décrits par leurs libellés. Rien n'est inventé : ce qui n'a pas pu être "
        "vérifié est signalé « à confirmer ».",
        "Ce guide ne remplace pas un avis juridique."], "À LIRE AVANT TOUT")
    d.add_page_break()


def construire(tx: dict) -> Document:
    g = G()
    doc = g.doc
    pied(doc)
    page_garde(g)
    sommaire(doc)
    doc.add_page_break()

    # ---------------------------------------------------------------- 0
    g.h1("0. Avant de commencer", saut=False)
    g.p("Ce guide explique, étape par étape, comment mettre l'application **GANHO Forum** (identifiant "
        "`app.ganho.forum`) à disposition du public sur Google Play. Chaque étape dit **qui** agit, **où** cliquer, "
        "**quoi** saisir, **quel résultat** attendre et **quelles erreurs** sont fréquentes.")
    g.h2("0.1 Qui fait quoi")
    g.tableau(["Rôle", "Qui", "Ce qu'il fait"], [
        ["**Client**", "Personne de l'association BESYP qui peut engager l'association", "Crée et possède le compte développeur Google Play, paie les 25 USD, prouve son identité, valide les textes et les déclarations, fournit le compte de test, choisit les pays"],
        ["**Développeur**", "Personne technique qui a le projet Flutter", "Prépare le poste, compile le paquet AAB signé, garde la clé de signature, téléverse le paquet, corrige les erreurs"],
        ["**Développeur + Client**", "Les deux ensemble", "Étapes de la console : le Client est propriétaire du compte, le Développeur peut être invité comme utilisateur"],
    ], [3.2, 5.3, 8.5])
    g.h2("0.2 Combien ça coûte, combien de temps ça prend")
    g.tableau(["Poste", "Valeur", "Source / remarque"], [
        ["Compte développeur", "**25 USD, une seule fois**", "Page officielle « Create a Play Console developer account » (support.google.com/googleplay/android-developer/answer/6112435). Carte Mastercard, Visa, American Express (Discover aux États-Unis seulement, Visa Electron hors États-Unis) ; **les cartes prépayées ne sont pas acceptées**"],
        ["Publication, mises à jour", "Gratuit", "Aucun autre frais Google pour une application gratuite sans achat intégré"],
        ["Vérification d'identité", "Environ 3 jours ouvrés d'après l'aide Google (résumé de recherche) ; la page de création du compte ne donne pas de durée", "À confirmer dans la console"],
        ["Test fermé (compte personnel récent)", "**14 jours consécutifs, 12 testeurs au moins**", "Page officielle answer/14151465, voir §14"],
        ["Examen d'une première version", "De quelques heures à environ 7 jours, parfois plus ; Google conseille de prévoir **au moins une semaine** de marge", "Page officielle « Publishing overview » (answer/9859654)"],
    ], [4.2, 5.4, 7.4])
    g.p("**Durée totale réaliste** : compte personnel = environ **5 à 8 semaines** (compte et vérification : quelques jours ; "
        "préparation : une à deux semaines ; test fermé : 14 jours minimum ; demande de production puis examen : jusqu'à une semaine ou plus). "
        "Compte organisation (sans test fermé obligatoire d'après les sources consultées) : surtout le temps de la vérification de l'organisation.")
    g.h2("0.3 Comment lire ce guide")
    g.tableau(["Signe", "Signification"], [
        ["Bandeau violet « Étape X.Y »", "Une action à faire, avec « Qui » en jaune"],
        ["Encadré orange « ATTENTION »", "Risque d'erreur grave ou de perte : à lire avant de cliquer"],
        ["Encadré bleu « À SAVOIR »", "Explication utile ou point non confirmé"],
        ["Encadré vert « RÉSULTAT ATTENDU »", "Ce que vous devez voir si tout va bien"],
        ["Fond gris, police à chasse fixe", "Commande à copier dans **PowerShell** (touche Windows, taper PowerShell), ou texte à coller tel quel"],
    ], [5.5, 11.5])
    g.h2("0.4 Où en est-on au 16 novembre 2026 (tableau Fait / À faire)")
    g.tableau(["Élément", "État", "Qui"], [
        ["Code de l'application (`lib/`) version 1.1.0+2", "FAIT : signalement, blocage, suppression du compte dans l'application, profils, stories, recherche, partage (README : 90 tests) ; jamais exécuté sur Android", "Développeur"],
        ["Clé d'upload (keystore)", "FAIT : `keystore\\ganho-forum-upload.jks`, alias `upload`. Sauvegarde hors poste : à vérifier", "Développeur"],
        ["Licences Android acceptées", "À FAIRE : `flutter doctor --android-licenses`", "Développeur"],
        ["Paquet AAB signé", "À FAIRE : jamais compilé", "Développeur"],
        ["Test sur téléphone Android", "À FAIRE : jamais testé sur Android", "Développeur"],
        ["Textes de la fiche", "FAIT (contrôlés par script) ; à faire relire", "Client"],
        ["Icône 512 et image de présentation 1024 x 500", "FAIT ; 2 contrôles de l'icône échouent : à valider", "Client"],
        ["Captures d'écran (8, jeu v1.1 : profil à onglets et signalement ajoutés)", "FAIT mais ce sont des rendus WEB, pas natifs Android, avec des personnages fictifs ; à reprendre sur émulateur si Google l'exige", "Développeur"],
        ["Compte développeur Google Play", "À FAIRE", "Client"],
        ["Politique de confidentialité à jour (mentionne l'application)", "RÉDIGÉE (section 9, 16/11/2026) ; À DÉPLOYER en ligne puis à faire relire (âge : 15 ans dans la politique, 18 ans et plus dans la fiche : à harmoniser)", "Client + équipe forum"],
        ["Page publique de suppression de compte (sans connexion)", "FAIT côté forum : `/supprimer-mon-compte` (sans connexion, à déployer, voir DEPLOIEMENT.md annexe E bis). `/settings/delete` reste le chemin connecté (visiteur redirigé vers la 404, vérifié). La suppression DANS l'application est faite", "Équipe forum"],
        ["Signalement et blocage dans l'application", "FAIT côté application et API v1.1 ; À TESTER sur appareil", "Équipe forum + Développeur"],
        ["Numéro de version", "1.1.0+2 : rien n'a été envoyé à Google, le premier envoi peut rester +2 (§6)", "Développeur"],
        ["Compte de test pour l'examinateur Google", "À FOURNIR", "Client"],
        ["12 testeurs pour le test fermé", "À FOURNIR (compte personnel)", "Client"],
        ["API de production déployée et testée (v1.1 comprise)", "À FAIRE : déployer la v1.1 puis tester (§4.5)", "Développeur"],
    ], [5.4, 9.2, 2.4])
    g.attention([
        "**Ne jamais ajouter au dépôt, envoyer par e-mail ou coller dans un document** : `android/key.properties`, le fichier `.jks`, un mot de passe, le compte de test.",
        "**Ne jamais perdre la clé d'upload** (voir §5).",
        "**Public vulnérable** : nom neutre « GANHO Forum », pas de drapeau ni d'arc-en-ciel sur la fiche, pas de visage dans les captures, jamais « anonymat total ». Respectez les règles de rédaction du client (voir `PUBLICATION_PLAY_STORE.md` §2, points 4 et 5) : écrire « LGBTQ » comme dans le dossier, et reprendre les formulations de la fiche sans les réécrire."])

    # ---------------------------------------------------------------- 1
    g.h1("1. Créer le compte développeur Google Play")
    g.p("Responsable : le **Client**. Le compte appartient à celui qui le crée : choisissez bien la personne.")
    g.h2("1.1 Personnel ou organisation : choisir avant de payer")
    g.tableau(["", "Compte personnel", "Compte organisation"], [
        ["Pour qui", "Une personne physique", "Une entité : l'association BESYP"],
        ["Numéro D-U-N-S", "Non", "**Oui** : la page officielle « Required information » cite « D-U-N-S number, if registering as an organization » et demande que les informations de l'organisation correspondent au profil Dun & Bradstreet"],
        ["Test fermé obligatoire avant la production", "**Oui** pour les comptes personnels créés après le 13 novembre 2023 : 12 testeurs, 14 jours consécutifs", "Non d'après les sources consultées (à confirmer dans la console)"],
        ["Appareil Android à vérifier", "Oui : le propriétaire vérifie l'accès à un appareil Android avec l'application mobile Play Console (page officielle answer/6112435)", "À confirmer"],
        ["Adresse sur la fiche", "L'adresse peut devenir visible publiquement", "Adresse de l'organisation"],
        ["Changer plus tard", "Google ne convertit pas un compte en l'autre (source tierce) : il faudrait un nouveau compte et de nouveaux 25 USD", "Idem"],
    ], [3.4, 6.8, 6.8])
    g.info(["Google impose le type **organisation** à certains services : finance, **applications de santé**, VPN, applications gouvernementales (page officielle « Required information »). GANHO Forum déclare ne PAS être une application de santé (voir §11) ; si une fonction devient une aide médicale, la question du type de compte se repose.",
            "**Recommandation du dossier du projet** : pour une association, le compte organisation est plus approprié, mais il demande plus de justificatifs et un numéro D-U-N-S (délai et coût de l'obtention : non confirmés ici). **C'est le Client qui décide.**"])
    g.etape("1.2", "Préparer un compte Google dédié", "Client",
            ou="Sur Internet : accounts.google.com, « Créer un compte ».",
            quoi=["Créez une adresse Gmail réservée à l'association (par exemple une adresse générique de l'association), pas une adresse personnelle.",
                  "Activez la validation en deux étapes (Sécurité du compte Google).",
                  "Notez l'adresse et le mot de passe dans le coffre de mots de passe de l'association (jamais dans un fichier du projet)."],
            resultat="Vous pouvez vous connecter à ce compte et il demande un second code.",
            erreurs="Utiliser le Gmail privé d'une personne : si elle part, l'association perd l'accès. Perdre l'accès au téléphone de la validation en deux étapes.")
    g.etape("1.3", "Ouvrir l'inscription à la Play Console", "Client",
            ou="Navigateur, adresse play.google.com/console/signup, connecté avec le compte de l'étape 1.2.",
            quoi=["Choisissez le type de compte (§1.1).",
                  "Saisissez le nom du développeur : c'est le nom **visible sur la fiche** de l'application. Proposition : « BESYP » ou « Association BESYP » (à décider ; il ne doit pas évoquer les violences ni l'identité).",
                  "Renseignez nom légal, adresse, e-mail de contact et téléphone demandés. Pour une organisation : numéro D-U-N-S."],
            resultat="Le formulaire passe à l'étape du paiement.",
            erreurs="Nom légal différent de celui de la pièce d'identité (la vérification échouera). Adresse incomplète.")
    g.etape("1.4", "Payer les 25 USD", "Client",
            ou="Étape « Paiement » du formulaire d'inscription.",
            quoi="Payez avec une carte Visa, Mastercard ou American Express **non prépayée**, au nom du titulaire.",
            resultat="Un reçu est envoyé à l'adresse du compte. Le paiement est unique.",
            erreurs=["Carte prépayée refusée.",
                     "Si les informations sont jugées invalides, les frais ne sont pas remboursés (page officielle answer/6112435)."])
    g.etape("1.5", "Vérifier l'identité", "Client",
            ou="La console affiche une demande de vérification après l'inscription (libellés à confirmer).",
            quoi=["Téléversez une pièce d'identité officielle valide au nom légal, en photo nette.",
                  "Suivez les demandes (pour une organisation : documents de l'organisation)."],
            resultat="Statut « vérifié ». Environ 3 jours ouvrés d'après l'aide Google (non confirmé par la page de création du compte). Tant que ce n'est pas fini, on ne peut pas publier.",
            erreurs="Photo floue, pièce expirée, nom différent. Répondre aux e-mails de Google : ils partent à l'adresse du compte.")
    g.etape("1.6", "Vérifier l'accès à un appareil Android (compte personnel)", "Client",
            ou="Sur un téléphone Android : installer l'application « Google Play Console » depuis Google Play.",
            quoi="Connectez-vous avec le compte développeur et suivez la demande de vérification d'appareil.",
            resultat="La console considère l'appareil vérifié. La page officielle indique que le propriétaire d'un compte personnel doit faire cette vérification avant de publier.",
            erreurs="Faire la vérification avec un autre compte Google.")
    g.etape("1.7", "Inviter le développeur", "Client",
            ou="Play Console > Utilisateurs et autorisations (libellé à confirmer) > Inviter de nouveaux utilisateurs.",
            quoi="Saisissez l'e-mail du Développeur. Donnez des droits limités : publier des versions, sans accès aux paiements ni aux informations du compte.",
            resultat="Le Développeur reçoit une invitation à accepter.",
            erreurs="Donner tous les droits « administrateur » à tout le monde.")
    g.etape("1.8", "Enregistrer le nom de package (vérification des développeurs Android)", "Développeur + Client",
            ou="Play Console : suivre l'invitation « Android developer verification » si elle apparaît (libellé à confirmer).",
            quoi="Enregistrez le nom de package `app.ganho.forum` (la page officielle dit : « Register your app package names via Play Console to comply with Android developer verification requirements »).",
            resultat="Le nom de package est associé au compte.",
            erreurs="Ne pas le faire : après le début de l'application du programme, les téléphones certifiés pourraient refuser l'installation.")
    g.info(["**Vérification des développeurs Android** : d'après le guide officiel developer.android.com/developer-verification/guides, la protection démarre le 30 septembre 2026 au Brésil, en Indonésie, à Singapour et en Thaïlande ; d'autres sources parlent d'un déploiement mondial en 2027. Les dates et le détail varient selon les sources : **à confirmer le jour de l'inscription**."])

    # ---------------------------------------------------------------- 2
    g.h1("2. Préparer l'ordinateur de compilation")
    g.p("Responsable : le **Développeur**. Une seule fois par ordinateur. Source : `docs/playstore/BUILD_AAB_WINDOWS.md` et, comme modèle, `C:\\Projects\\xomiton\\xomiton-final\\docs\\BUILD_ANDROID_WINDOWS.md`.")
    g.tableau(["Outil", "Constat sur le poste du 16 nov. 2026"], [
        ["Flutter", "3.50.0 dans `C:\\src\\flutter` (`C:\\src\\flutter\\bin` dans le PATH)"],
        ["Kit Android (SDK)", "`C:\\Users\\tempuser\\AppData\\Local\\Android\\Sdk` ; build-tools 36.0.0 ; plateformes android-34 à 37"],
        ["JDK", "JDK 21 d'Android Studio : `C:\\Program Files\\Android\\Android Studio\\jbr`"],
        ["Gradle", "Wrapper 9.5.0, téléchargé au premier build (Internet nécessaire)"],
        ["Licences Android", "**Non acceptées**"],
        ["NDK", "Installation interrompue (dossier `ndk-installation-interrompue-28.2.13676358`) : le réinstaller si le build le réclame"],
    ], [4.0, 13.0])
    g.etape("2.1", "Installer Android Studio (s'il manque)", "Développeur",
            ou="developer.android.com/studio, bouton de téléchargement pour Windows.",
            quoi="Installez avec les options par défaut. Au premier lancement, laissez l'assistant installer le SDK.",
            resultat="Android Studio s'ouvre. Le dossier `...\\Android Studio\\jbr` existe.",
            erreurs="Installer dans un chemin avec accents ou espaces pour Flutter (mettre Flutter dans `C:\\src\\flutter`).")
    g.etape("2.2", "Ajouter les outils en ligne de commande du SDK", "Développeur",
            ou="Android Studio > Settings > Languages & Frameworks > Android SDK > onglet SDK Tools.",
            quoi="Cochez « Android SDK Command-line Tools (latest) » (et NDK (Side by side) si le build le demande). Cliquez Apply.",
            resultat="Le dossier `Sdk\\cmdline-tools\\latest` existe.",
            erreurs="`flutter doctor --android-licenses` se plaint de `cmdline-tools` manquant : c'est cette case.")
    g.etape("2.3", "Indiquer à Flutter le SDK et le JDK", "Développeur",
            ou="Fenêtre PowerShell.",
            quoi=['$ flutter config --android-sdk "C:\\Users\\tempuser\\AppData\\Local\\Android\\Sdk"',
                  '$ flutter config --jdk-dir "C:\\Program Files\\Android\\Android Studio\\jbr"'],
            resultat="Flutter affiche « Settings changed ».",
            erreurs="Erreur Gradle sur la version de Java : le JDK du PATH est un ancien JDK 8 ou 11 ; refaire cette étape.")
    g.etape("2.4", "Accepter les licences Android", "Développeur",
            ou="PowerShell.",
            quoi=["$ flutter doctor --android-licenses", "Répondez **y** puis Entrée à chaque question."],
            resultat="Message « All SDK package licenses accepted ».",
            erreurs="C'est le point bloquant actuel : tant que les licences ne sont pas acceptées, aucun AAB ne se construit.")
    g.etape("2.5", "Contrôler l'installation", "Développeur",
            ou="PowerShell.",
            quoi="$ flutter doctor -v",
            resultat="La ligne « Android toolchain » est cochée (aucune croix rouge).",
            erreurs="« Unable to locate Android SDK » : refaire l'étape 2.3.")

    # ---------------------------------------------------------------- 3
    g.h1("3. Récupérer le code et le vérifier")
    g.etape("3.1", "Ouvrir le projet", "Développeur",
            ou="PowerShell.",
            quoi=["$ cd C:\\Projects\\ganho\\forumganho-mobile", "$ flutter pub get"],
            resultat="« Got dependencies! » sans erreur.",
            erreurs="Pas de réseau : relancer. Le dossier n'est pas un dépôt git : on travaille sur la copie du poste ; faites une sauvegarde avant de modifier.")
    g.etape("3.2", "Analyser puis tester le code", "Développeur",
            ou="PowerShell, même dossier.",
            quoi=["$ flutter analyze", "$ flutter test"],
            resultat="« No issues found » puis « All tests passed » (le README annonce 90 tests pour la version 1.1.0).",
            erreurs="**Ne continuez pas** si l'un des deux échoue : corrigez d'abord.")
    g.etape("3.3", "Chercher les adresses locales oubliées", "Développeur",
            ou="PowerShell.",
            quoi="$ Select-String -Path lib\\*.dart -Pattern 'localhost|127\\.0\\.0\\.1|10\\.0\\.2\\.2' -Recurse",
            resultat="Aucune ligne affichée (ou seulement des commentaires).",
            erreurs="Une adresse locale compilée dans l'AAB : l'application ne marcherait pas chez le public.")
    g.info(["Les nouvelles fonctions de la version 1.1.0 (signalement, blocage, suppression de compte, profils, stories, recherche, partage) sont **dans le code** (README du projet). Elles n'ont été exercées que dans un rendu web contre le forum local : la recette de l'étape 8 sur un vrai appareil reste à faire."])

    # ---------------------------------------------------------------- 4
    g.h1("4. L'adresse de l'API de production et le serveur")
    g.p("L'application ne parle qu'au forum : `https://forum.ganho.app/api/mobile/v1` (valeur par défaut de `lib/core/config.dart`). Sans serveur de production prêt, l'application publiée afficherait des erreurs. Source : `forumganho/docs/mobile/API_FORUM_MOBILE.md` §6.")
    g.etape("4.1", "Ne pas passer d'adresse de test à la compilation", "Développeur",
            ou="Commande de build (§7).",
            quoi="Ne mettez **pas** `--dart-define=API_BASE=...` pour la publication (sauf pour imposer `https://forum.ganho.app/api/mobile/v1`).",
            resultat="L'application compilée vise la production.",
            erreurs="Laisser une adresse `http://10.0.2.2:...` : le trafic non chiffré est interdit dans l'application (`usesCleartextTraffic=false`).")
    g.etape("4.2", "Vérifier que le serveur répond", "Développeur",
            ou="PowerShell (curl.exe existe sous Windows 10/11 ; écrire `curl.exe`).",
            quoi=["$ curl.exe -s https://forum.ganho.app/api/mobile/v1/status",
                  "$ curl.exe -s -H \"Authorization: Bearer 0000000000000000000000000000000000000000000000000000000000000000\" https://forum.ganho.app/api/mobile/v1/me"],
            resultat=["La première renvoie une réponse d'état (JSON) : le serveur est en ligne en HTTPS.",
                      "La seconde renvoie **401** (jeton inventé refusé) : c'est le bon résultat."],
            erreurs=["Page d'erreur HTML ou 404 : les fichiers de l'API (`mobile_v1.php`, `core/apps/mobile_v1/`, `.htaccess`) ne sont pas en ligne : suivre §6 de `API_FORUM_MOBILE.md`.",
                     "Certificat HTTPS invalide : à régler chez l'hébergeur avant tout."])
    g.etape("4.3", "Vérifier que l'en-tête Authorization arrive à PHP", "Développeur (+ hébergeur)",
            ou="Après une vraie connexion (avec le compte de test), appeler `GET me`.",
            quoi="Refaites l'appel `me` avec le vrai jeton obtenu à la connexion (jamais le coller dans un document).",
            resultat="Réponse **200**.",
            erreurs=["Réponse 401 alors que le jeton est bon : l'hébergeur supprime l'en-tête. Ajouter dans `.htaccess` `SetEnvIf Authorization \"(.*)\" HTTP_AUTHORIZATION=$1` ou demander son activation à l'hébergeur (API_FORUM_MOBILE.md §6, point 4)."])
    g.etape("4.4", "Vérifier le secret entre forum et service d'alerte", "Développeur",
            ou="Fichiers de configuration du forum (`core/settings.php`) et de `ganhovbg` (`.env`).",
            quoi="Le secret `$ganho_api_secret` du forum doit être **identique** à `FORUM_ALERT_SECRET` de `ganhovbg`, et `$ganho_api_url` doit valoir `https://ganho.app/api`. Ne recopiez le secret nulle part.",
            resultat="Une alerte de test créée depuis l'application arrive dans l'administration de `ganhovbg`.",
            erreurs="Secret de test gardé en production. Pensez à supprimer ensuite l'alerte de test.")

    g.etape("4.5", "Déployer le serveur v1.1 (signalement, blocage, suppression du compte)", "Développeur (+ équipe forum)",
            ou="Hébergeur du forum (TrueHost) ; procédure complète : `DEPLOIEMENT.md`, annexe E bis (à la racine de `C:\\Projects\\ganho`).",
            quoi=["**Avant tout : sauvegarder la base du forum.**",
                  "Envoyer, en plus des fichiers de l'annexe E : `mobile_v1.php` (il charge maintenant `routes_v11.php`), `core/apps/mobile_v1/lib.php`, `core/apps/mobile_v1/routes.php`, `core/apps/mobile_v1/routes_v11.php` (nouveau) et `themes/default/apps/privacy_policy/src/source.phtml` (section 9 « Application mobile »). **Aucune migration** : la v1.1 réutilise `cl_pub_reports`, `cl_profile_reports`, `cl_blocks`.",
                  "Contrôler : `curl.exe -s https://forum.ganho.app/api/mobile/v1/status` ; `curl.exe -i -X DELETE https://forum.ganho.app/api/mobile/v1/me` doit répondre **401** (si 405 ou 404 : l'hébergeur bloque DELETE, l'application peut utiliser `POST /me/delete`, déjà prévu) ; la page `https://forum.ganho.app/privacy_policy` affiche la section 9.",
                  "Avec un **compte jetable** (jamais un compte réel) : signaler une publication, bloquer puis débloquer un compte, supprimer le compte jetable par l'API.",
                  "Prévenir l'équipe de modération : les signalements de l'application arrivent dans `/admin_panel/moderation_queue`, le motif est écrit en tête du commentaire (par exemple « [Harcèlement] … »).",
                  "Déployer la **page web publique de suppression de compte** `/supprimer-mon-compte` (sans connexion) ; `/settings/delete` reste le chemin connecté. Voir §11.4."],
            resultat="Les routes v1.1 répondent ; la politique en ligne contient la section 9 ; une page publique de suppression est accessible sans connexion.",
            erreurs=["Application publiée avant ce déploiement : les boutons Signaler, Bloquer et Supprimer le compte appelleraient des routes absentes.",
                     "Tester avec un vrai compte : ne jamais supprimer un compte réel pour la recette."])

    # ---------------------------------------------------------------- 5
    g.h1("5. La clé de signature (keystore d'upload)")
    g.p("Google Play utilise **deux clés**. La **clé de signature** de l'application est gardée par Google (App Signing by Google Play). La **clé d'upload**, la vôtre, prouve que le paquet vient de vous. Si vous perdez la clé d'upload, on peut la réinitialiser ; la clé de Google, non. Source : `SIGNATURE_ET_VERSIONS.md`.")
    g.attention(["**Jamais** dans git, par e-mail, dans une messagerie ou un dossier partagé public : `android/key.properties`, le fichier `.jks`, les mots de passe. Le `.gitignore` les exclut déjà.",
                 "Ne **publiez jamais** avec la clé de debug : Google refuse le paquet.",
                 "Ce guide n'écrit aucun mot de passe et le fichier `android/key.properties` n'a pas été lu pour le rédiger."])
    g.tableau(["Élément", "Valeur"], [
        ["Fichier", "`C:\\Projects\\ganho\\forumganho-mobile\\keystore\\ganho-forum-upload.jks`"],
        ["Alias", "`upload`"],
        ["Type", "RSA 4096, PKCS12, valable 10 000 jours"],
        ["Empreinte SHA-256 attendue", "`93:D8:48:0D:F9:49:11:9D:CF:36:2F:41:14:5B:2C:48:45:72:3D:92:AD:E1:F4:6A:1A:0C:A7:B2:2C:72:17:88` (à re-vérifier à l'étape 5.1)"],
        ["Mots de passe", "Dans `android\\key.properties` (fichier ignoré par git) et dans le coffre ; **jamais écrits dans un document**"],
        ["Modèle", "`android\\key.properties.example` (valeurs factices `changez-moi`)"],
    ], [4.5, 12.5])
    g.etape("5.1", "Vérifier l'empreinte de la clé", "Développeur",
            ou="PowerShell. Le mot de passe est demandé à l'écran : ne l'écrivez jamais dans la commande (pas de `-storepass`).",
            quoi=['$ $keytool = "C:\\Program Files\\Android\\Android Studio\\jbr\\bin\\keytool.exe"',
                  "$ & $keytool -list -v -keystore C:\\Projects\\ganho\\forumganho-mobile\\keystore\\ganho-forum-upload.jks -alias upload"],
            resultat="La ligne « SHA256 » est identique à l'empreinte du tableau.",
            erreurs="Empreinte différente : ce n'est pas la bonne clé ; ne publiez rien avant d'avoir compris.")
    g.etape("5.2", "Vérifier la ligne storeFile (sans afficher les mots de passe)", "Développeur",
            ou="PowerShell.",
            quoi=["$ Select-String -Path C:\\Projects\\ganho\\forumganho-mobile\\android\\key.properties -Pattern '^storeFile|^keyAlias'",
                  "Le chemin doit être `../keystore/ganho-forum-upload.jks` (relatif au dossier `android\\`) ou un chemin absolu avec barres obliques."],
            resultat="Deux lignes seulement : `storeFile=...` et `keyAlias=upload`.",
            erreurs=["Le modèle `key.properties.example` indique `../../keystore/...`, qui pointerait vers `C:\\Projects\\ganho\\keystore\\` (inexistant) : message « Keystore file not found ».",
                     "Sans `key.properties`, le build retombe **sans erreur** sur la clé de debug et le paquet sera refusé par Google (voir §7)."])
    g.etape("5.3", "Sauvegarder la clé hors du poste", "Développeur + Client",
            ou="Hors de l'ordinateur de travail.",
            quoi=["Copiez le fichier `.jks` dans le coffre de mots de passe de l'association (pièce jointe) ou sur une clé USB chiffrée gardée ailleurs, et une seconde copie chez un second responsable.",
                  "Enregistrez **séparément** dans le coffre : mot de passe du magasin, mot de passe de la clé, alias, empreinte, date de création.",
                  "Testez la copie : lancez la commande de l'étape 5.1 sur la copie."],
            resultat="Deux copies existent hors du poste et la copie passe le test.",
            erreurs="Une seule copie sur le même disque que le projet. Envoyer le fichier par messagerie.")
    g.etape("5.4", "Exporter le certificat public (pour le support Google en cas de perte)", "Développeur",
            ou="PowerShell.",
            quoi="$ & $keytool -export -rfc -keystore C:\\Projects\\ganho\\forumganho-mobile\\keystore\\ganho-forum-upload.jks -alias upload -file C:\\Projects\\ganho\\forumganho-mobile\\keystore\\upload_certificate.pem",
            resultat="Fichier `upload_certificate.pem` créé. Il est public (pas un secret) : gardez-en aussi une copie dans le coffre.")
    g.h2("5.5 Que faire en cas de perte ou de vol de la clé d'upload")
    g.puces(["Ne paniquez pas : la clé de signature de Google est intacte, l'application reste installable et mettable à jour.",
             "Créez une **nouvelle** clé d'upload : `keytool -genkeypair -v -keystore <nouveau>.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000` (le mot de passe est demandé à l'écran).",
             "Exportez son certificat public (étape 5.4).",
             "Play Console > l'application > Configuration > Intégrité de l'application > Signature d'application > **Demander une réinitialisation de la clé d'upload** (libellés indiqués par le dossier du projet, à confirmer). Seul le **propriétaire du compte** peut le demander. Joignez le certificat PEM.",
             "Attendez la réponse de Google (quelques jours). Mettez à jour `key.properties` et sauvegardez la nouvelle clé.",
             "Si la clé a été **volée** : même procédure, tout de suite."], numerote=True)

    # ---------------------------------------------------------------- 6
    g.h1("6. Numéro de version")
    g.p("La version se règle à **un seul endroit** : la ligne `version: 1.1.0+2` de `pubspec.yaml`. Avant le `+` : `versionName` (visible, 1.1.0). Après le `+` : `versionCode` (entier, **doit augmenter à chaque envoi**).")
    g.etape("6.1", "Choisir le numéro", "Développeur",
            ou="Fichier `C:\\Projects\\ganho\\forumganho-mobile\\pubspec.yaml`, ligne `version:`.",
            quoi=["Le projet est à **`version: 1.1.0+2`** (versionName 1.1.0, versionCode 2). **Rien n'a jamais été envoyé à Google** (ni test interne, ni brouillon) : le code 1 n'a pas été utilisé, donc **le premier envoi peut rester `+2`** (inutile de redescendre à `+1`, inutile de monter à `+3`).",
                  "À **chaque** nouveau fichier téléversé ensuite dans la console (même en test interne), augmentez le nombre après le `+` : `1.1.0+3` (correction avant publication), `1.1.1+4` (correctif), `1.2.0+5` (nouvelles fonctions)…",
                  "Option sans toucher au fichier : `flutter build appbundle --release --build-name=1.1.0 --build-number=2`.",
                  "En cas de doute sur ce qui a déjà été téléversé : Play Console > Test et publication > Bundle Explorer."],
            resultat="Le numéro après le `+` est strictement supérieur à tout ce que la console a déjà reçu.",
            erreurs=["« Le versionCode 2 a déjà été utilisé » : un fichier avec ce numéro est déjà dans la console (un brouillon compte aussi) : augmentez.",
                     "Ne jamais redescendre. Maximum 2 100 000 000.",
                     "Ne montez pas la « version minimale » exigée par le serveur (`GET status`) avant que la nouvelle version soit publiée."])

    # ---------------------------------------------------------------- 7
    g.h1("7. Construire le paquet AAB signé")
    g.p("Google Play n'accepte plus l'APK pour une nouvelle application : on envoie un **AAB** (Android App Bundle). Il ne s'installe pas directement sur un téléphone.")
    g.etape("7.1", "Construire", "Développeur",
            ou="PowerShell, dossier `C:\\Projects\\ganho\\forumganho-mobile`.",
            quoi=["Simple :", "$ flutter build appbundle --release",
                  "Recommandé (code Dart obfusqué + symboles de débogage conservés, un dossier par version) :",
                  "$ flutter build appbundle --release --obfuscate --split-debug-info=build\\symbols\\1.1.0+2"],
            resultat=["Le fichier est créé : `build\\app\\outputs\\bundle\\release\\app-release.aab`.",
                      "Premier build : plusieurs minutes (téléchargement de Gradle et des dépendances)."],
            erreurs=["Erreurs de licences ou de SDK : revoir §2.", "NDK introuvable : SDK Manager > SDK Tools > NDK (Side by side).",
                     "`key.properties` absent : un avertissement apparaît et le paquet est signé en debug : ne l'envoyez pas."])
    g.etape("7.2", "Contrôler taille et empreinte du fichier", "Développeur",
            ou="PowerShell.",
            quoi=["$ Get-Item build\\app\\outputs\\bundle\\release\\app-release.aab | Select-Object FullName, Length, LastWriteTime",
                  "$ Get-FileHash build\\app\\outputs\\bundle\\release\\app-release.aab -Algorithm SHA256"],
            resultat="Taille raisonnable (quelques dizaines de Mo au plus). Notez l'empreinte SHA-256 dans l'archive de versions.")
    g.etape("7.3", "Contrôler la signature", "Développeur",
            ou="PowerShell.",
            quoi=['$ & "C:\\Program Files\\Android\\Android Studio\\jbr\\bin\\jarsigner.exe" -verify -verbose -certs build\\app\\outputs\\bundle\\release\\app-release.aab',
                  '$ & "C:\\Program Files\\Android\\Android Studio\\jbr\\bin\\keytool.exe" -printcert -jarfile build\\app\\outputs\\bundle\\release\\app-release.aab'],
            resultat="« jar verified » et une empreinte SHA-256 égale à celle du §5.",
            erreurs=["Empreinte « Android Debug » : la clé de debug a servi : REFUSÉ par Google ; reprendre §5.2.",
                     "Message « chaîne de certificats invalide / non approuvé » : normal pour un certificat auto-signé."])
    g.etape("7.4", "Contrôler les permissions du paquet", "Développeur",
            ou="PowerShell (nécessite bundletool.jar, à télécharger sur github.com/google/bundletool/releases).",
            quoi=["$ java -jar bundletool.jar dump manifest --bundle=build\\app\\outputs\\bundle\\release\\app-release.aab | findstr /i \"uses-permission\""],
            resultat="Seulement `INTERNET` et `ACCESS_NETWORK_STATE`. Pas d'`AD_ID` (identifiant publicitaire). `POST_NOTIFICATIONS` est déjà retirée du manifeste (`tools:node=\"remove\"`). **Version 1.1.0** : aucune permission ne doit venir de `share_plus` (le partage de lien) ; si une autre permission apparaît, retirer `share_plus` (`PERMISSIONS.md` §1 bis). Autre outil : `aapt2 dump permissions app-release.aab`.",
            erreurs="Toute autre permission est un défaut à corriger avant l'envoi (cela change aussi la déclaration).")
    g.etape("7.5", "Garder les fichiers de la version", "Développeur",
            ou="Dossiers `build\\app\\outputs\\mapping\\release\\` et `build\\symbols\\<version>`.",
            quoi="Copiez dans une archive, à côté de l'AAB : `mapping.txt` (R8 est actif), le dossier des symboles Dart, l'AAB, son empreinte.",
            resultat="Une archive par version publiée.",
            erreurs="Sans symboles, les rapports de plantage de la console sont illisibles. Un dossier de symboles par version : ne pas écraser.")
    g.info(["Le fichier `mapping.txt` se téléverse dans Play Console (Application > Télécharger > Fichier de désobfuscation, libellé du dossier du projet à confirmer) ; Flutter l'ajoute souvent déjà à l'AAB : sinon la console affiche un avertissement non bloquant. Les symboles natifs absents donnent aussi un avertissement non bloquant."])

    # ---------------------------------------------------------------- 8
    g.h1("8. Tester sur un vrai téléphone ou un émulateur")
    g.attention(["**Cette recette n'a encore jamais été faite sur Android.** Les fonctions de la version 1.1.0 (signalement, blocage, suppression de compte dans l'application, profils, stories, recherche, partage) sont **livrées dans l'application, à tester sur appareil** : les lignes 9 à 16 ci-dessous sont à cocher, avec les étapes détaillées 8.2 et 8.3."], "LIVRÉ DANS L'APPLICATION, À TESTER SUR APPAREIL")
    g.etape("8.1", "Installer la version de test sur un téléphone", "Développeur",
            ou="Téléphone en mode développeur avec le débogage USB activé, relié au PC ; PowerShell.",
            quoi=["$ flutter build apk --release", "$ adb install -r build\\app\\outputs\\flutter-apk\\app-release.apk"],
            resultat="L'icône « GANHO Forum » apparaît sur le téléphone.",
            erreurs="`adb` introuvable : il est dans `Sdk\\platform-tools`. Utiliser un compte de test, jamais un vrai compte de victime.")
    g.p("**Recette courte (cochez)**")
    g.tableau(["#", "Action", "Résultat attendu", "Fait"], [
        ["1", "Premier lancement", "Écran d'accueil, carrousel ignorable, pas de demande de permission", "☐"],
        ["2", "Connexion avec le compte de test", "Le fil s'affiche (HTTPS, production)", "☐"],
        ["3", "Ouvrir une fiche éducative et une bande dessinée avec bulles", "Textes et images lisibles, bulles en place", "☐"],
        ["4", "Créer une alerte avec un message FICTIF", "Alerte envoyée ; elle apparaît dans « Mes alertes » ; l'équipe la supprimera", "☐"],
        ["5", "Publier un message texte, aimer, répondre", "Fonctionne ; un mot interdit est refusé avec un message clair", "☐"],
        ["6", "Couper le réseau puis réessayer", "Message clair, pas de plantage ; une alerte reste en file puis part au retour du réseau", "☐"],
        ["7", "Se déconnecter", "Retour à l'écran de connexion", "☐"],
        ["8", "Mode sombre, texte agrandi, rotation, geste retour (Android 13+)", "Rien ne casse", "☐"],
        ["9", "Signaler une publication (menu « ⋯ », un motif, Envoyer) : étape 8.2", "Confirmation d'envoi ; la publication disparaît de la liste ; elle arrive dans la file de modération du forum", "☐"],
        ["10", "Bloquer un membre depuis une publication et depuis son profil : étape 8.2", "Confirmation demandée ; ses publications disparaissent ; il figure dans Profil › Réglages › Personnes bloquées ; le débloquer le fait réapparaître", "☐"],
        ["11", "Supprimer un compte JETABLE depuis l'application : étape 8.3", "Informations, mot de passe, confirmation ; retour à l'accueil ; reconnexion impossible ; vérification côté web", "☐"],
        ["12", "Profil (onglets Publications / Médias / J'aime), stories, recherche (personnes, publications)", "S'affichent sans erreur ; un profil bloqué ou privé est « indisponible »", "☐"],
        ["13", "Partager le lien d'une publication publique ; ouvrir une vidéo ou un audio", "La feuille de partage du système s'ouvre (aucune permission demandée) ; le média s'ouvre dans le navigateur", "☐"],
        ["14", "Sur Fiches éducatives et BD : carte / pastille « À la une »", "Visible sur les fiches épinglées", "☐"],
        ["15", "Tester sur un téléphone Android 16 (cible de l'API 36)", "Bord à bord, retour prédictif corrects", "☐"],
    ], [0.8, 6.5, 8.4, 1.3])
    g.etape("8.2", "Recette du signalement et du blocage (version 1.1.0)", "Développeur",
            ou="Application installée (8.1), connectée avec **deux comptes de test** : A (acteur) et B (cible), tous deux créés pour l'occasion sur forum.ganho.app.",
            quoi=["Avec A : ouvrir une publication de B, toucher « ⋯ » à droite, « Signaler cette publication », choisir un motif (par exemple Harcèlement), ajouter ou non un détail, « Envoyer ». Attendu : confirmation ; la publication disparaît du fil de A.",
                  "Signaler une deuxième fois la même cible (depuis un autre accès) : le message « déjà signalé » s'affiche, sans erreur.",
                  "Ouvrir le profil de B (touche sur son nom) : « ⋯ » en haut, « Signaler ce profil » : même parcours. Sur **sa propre** publication ou son propre profil : l'action Signaler / Bloquer ne doit PAS apparaître.",
                  "Avec A : « Bloquer B » (confirmation) depuis la publication ou le profil. Attendu : message ; les contenus de B disparaissent du fil, de la recherche et des réponses ; le profil de B n'est plus accessible.",
                  "Profil › Réglages › **Personnes bloquées** : B est listé ; « Débloquer » le retire de la liste ; ses contenus reviennent à l'actualisation.",
                  "Côté forum (administrateur) : `/admin_panel/moderation_queue` : les signalements arrivent avec le motif en tête du commentaire."],
            resultat="Signaler, bloquer et débloquer fonctionnent ; la file de modération reçoit les signalements ; aucune action sur son propre contenu.",
            erreurs=["Erreur « 404 » ou « 405 » : l'API v1.1 n'est pas déployée (§4.5).",
                     "Limite atteinte : 10 signalements par heure et par compte ; le message affiche le délai d'attente.",
                     "Les comptes de test A et B sont à supprimer après la recette (8.3)."])
    g.etape("8.3", "Recette de la suppression du compte (version 1.1.0)", "Développeur",
            ou="Application connectée avec un compte **jetable** (par exemple B de l'étape 8.2). **Jamais un compte réel ni le compte de test remis à Google.**",
            quoi=["Profil › Réglages › **Supprimer mon compte** : lire les informations (ce qui est supprimé, ce qui est conservé), saisir un **mauvais** mot de passe : message d'erreur, rien n'est supprimé.",
                  "Saisir le bon mot de passe, cocher la case de confirmation, toucher le bouton rouge. Attendu : retour à l'écran d'accueil ; les données locales (jeton, identifiant d'appareil, brouillons) sont effacées.",
                  "Tenter de se reconnecter avec ce compte : refusé (identifiants invalides).",
                  "**Vérifier côté web** : ouvrir `https://forum.ganho.app/` dans un navigateur ; le compte supprimé n'existe plus (profil introuvable, connexion refusée) ; ses publications ont disparu. Vérifier aussi que la **page publique de suppression** (à créer, §11.4) s'ouvre sans connexion.",
                  "Compte administrateur : la suppression doit être refusée avec un message (elle se fait depuis le panneau web)."],
            resultat="Compte supprimé de bout en bout (application et forum) ; reconnexion impossible ; page web publique accessible.",
            erreurs=["Message « Mot de passe incorrect » alors que le mot de passe est bon : vérifier le compte (administrateur ?) et la limite de 5 essais par heure.",
                     "Les alertes déjà transmises à l'association ne sont PAS supprimées avec le compte : c'est annoncé dans l'application et la politique ; une suppression se demande à `contact@ganho.app`."])

    # ---------------------------------------------------------------- 9
    g.h1("9. Créer l'application dans la Play Console")
    g.etape("9.1", "Créer l'application", "Développeur + Client",
            ou="play.google.com/console > Accueil (ou Toutes les applications) > bouton « Créer une application ».",
            quoi=["Nom de l'application : **GANHO Forum** (30 caractères maximum).",
                  "Langue par défaut : **Français (France)** (une seule fiche en français ; « français (Bénin) » n'existe pas à part).",
                  "Type : **Application** (pas Jeu). Tarif : **Gratuite**.",
                  "Cochez les déclarations : respect des règles du programme pour les développeurs, lois d'exportation des États-Unis. Lisez-les avant de cocher."],
            resultat="Le tableau de bord de l'application s'ouvre avec une liste de tâches à faire (« Configurer votre application »).",
            erreurs=["Nom déjà pris : en ajouter un complément neutre.",
                     "**Le type gratuit/payant est définitif** : une application gratuite ne peut pas devenir payante. C'est bien l'intention (aucune publicité, aucun achat)."])
    g.info(["L'identifiant `app.ganho.forum` est définitif une fois publié. Il est fixé dans le projet (`applicationId`), il n'est pas saisi dans la console : il apparaît quand vous téléversez le premier AAB."])

    # ---------------------------------------------------------------- 10
    g.h1("10. La fiche principale du Play Store")
    g.p("Où : Play Console > l'application > « Présence sur le Play Store » > « Fiche principale du Play Store » (libellés à confirmer). Les textes ci-dessous sont **repris tels quels** de `PUBLICATION_PLAY_STORE.md` §4 : copiez-collez.")
    g.etape("10.1", "Nom, description courte, description longue", "Client (valide), Développeur (saisit)",
            ou="Fiche principale > Détails de l'application.",
            quoi="Collez les trois textes ci-dessous. Relisez-les : si une fonction annoncée n'existe pas dans la version envoyée, **retirez la ligne** (Google sanctionne une fiche qui décrit des fonctions absentes).",
            resultat="Les compteurs de caractères de la console n'affichent pas de dépassement.",
            erreurs="Texte trop long ; mention de violences dans la description courte (réduit la discrétion : une variante est donnée plus bas).")
    g.copier("Nom de l'application", tx["nom"], 30)
    g.copier("Description courte", tx["court"], 80)
    g.copier("Variante plus discrète de la description courte (si le client la préfère)",
             "Forum GANHO : échanger, s'informer, lire des BD et trouver de l'aide.", 80)
    g.copier("Description longue", tx["long"], 4000)
    g.etape("10.2", "Icône et image de présentation", "Client (valide), Développeur (téléverse)",
            ou="Fiche principale > Éléments graphiques.",
            quoi=["**Icône** 512 x 512 (PNG 32 bits, 1 Mo maximum) : `C:\\Projects\\ganho\\forumganho-mobile\\docs\\playstore\\assets\\icon-512.png`.",
                  "**Image de présentation** 1024 x 500 (PNG ou JPEG 24 bits, sans transparence) : `...\\assets\\feature-graphic-1024x500.png`."],
            resultat="Les aperçus s'affichent sans message d'erreur.",
            erreurs="Le kit de contrôle signale **2 échecs sur l'icône** (motif hors de la zone de sécurité de 80 %, contraste motif/fond 2,2:1) : à faire valider par le client avant l'envoi. Un logo arc-en-ciel va à l'encontre de la discrétion : l'image fournie est monochrome blanc.")
    d = g.doc
    for img, larg, leg in (("icon-512.png", 3.2, "Icône 512 x 512 (à valider)"),
                           ("feature-graphic-1024x500.png", 10, "Image de présentation 1024 x 500")):
        f = ASSETS / img
        if f.exists():
            d.add_picture(str(f), width=Cm(larg))
            police(d.add_paragraph().add_run(leg), taille=8.5, couleur=ATTENUE, italique=True)
    g.etape("10.3", "Captures d'écran du téléphone (2 à 8)", "Développeur",
            ou="Fiche principale > Captures d'écran du téléphone.",
            quoi=["Téléversez au moins 2 et au plus 8 images (PNG ou JPEG 24 bits, côté court 320 px minimum, côté long 3840 px maximum, rapport long/court ≤ 2 ; format conseillé 1080 x 1920). Les 4 premières servent à la recommandation.",
                  "Fichiers produits dans `C:\\Projects\\ganho\\forumganho-mobile\\docs\\playstore\\assets\\screenshots\\` : `01-fil.png`, `02-education.png`, `03-fiche.png`, `04-bd-bulles.png`, `05-alerte.png`, `06-profil.png` (profil à onglets), `07-signaler.png` (menu Signaler / Bloquer), `08-nuit.png`. Les captures `06` et `07` remplacent « Mes alertes » et « Pas à pas » de la version 1.0.0 et racontent le contenu généré par les utilisateurs encadré.",
                  "Saisissez le texte alternatif de chaque image (dans `visuels.json`)."],
            resultat="Les images apparaissent dans l'ordre souhaité.",
            erreurs=["**Les 8 captures actuelles sont un rendu WEB de l'application (personnages fictifs), pas des captures Android natives** : reprenez-les sur émulateur si Google l'exige (procédure dans `PUBLICATION_PLAY_STORE.md` §5 : compte de démonstration, données fictives, `adb exec-out screencap -p`).",
                     "Aucun visage, aucune photo de personne, aucun vrai texte d'alerte, aucune notification personnelle dans la barre d'état."])
    g.etape("10.4", "Catégorie, étiquettes, coordonnées", "Client",
            ou="Fiche principale > Coordonnées ; Paramètres de l'application (Catégorie et coordonnées).",
            quoi=["Catégorie : **Réseaux sociaux** (repli : Style de vie). Évitez « Santé et remise en forme » (déclaration plus lourde).",
                  "Étiquettes : Communauté, Forum, Entraide.",
                  "E-mail public : `contact@ganho.app` (à confirmer : il sera visible sur Google Play).",
                  "Site web : `https://forum.ganho.app/` (à confirmer).",
                  "Téléphone : laisser vide."],
            resultat="La section « Fiche principale » n'a plus d'avertissement.",
            erreurs="Mettre une adresse personnelle comme e-mail public.")
    g.h2("10.5 Notes de version (version 1.1.0)")
    g.copier("Notes de version (version 1.1.0)", tx["notes"], 500)
    g.p("Rien n'ayant été envoyé avant, la 1.1.0 est aussi la **première version** publiée : si le client préfère des notes de lancement, utilisez plutôt (314 caractères, à saisir à la main) : « Première version de GANHO Forum : fil du forum, profils, stories, recherche, signalement et blocage, fiches éducatives, bandes dessinées avec bulles, alertes VBG sans compte, liste de notifications. Suppression du compte depuis l'application. Connexion avec votre compte du forum (inscription sur forum.ganho.app). »", 9.5, 4)

    # ---------------------------------------------------------------- 11
    g.h1("11. « Contenu de l'application » : formulaire par formulaire")
    g.p("Où : Play Console > l'application > « Politique et programmes » > « Contenu de l'application » (ou, sur le tableau de bord, « Configurer votre application »). Les réponses viennent de `PUBLICATION_PLAY_STORE.md`, `DATA_SAFETY.md` et `PERMISSIONS.md`. **Elles engagent le titulaire du compte** : faites-les relire par un juriste.")
    g.attention(["**Une déclaration fausse peut faire suspendre l'application.** En cas de doute, répondez avec prudence et demandez conseil.",
                 "Chaque fois que l'application change ce qu'elle collecte, **mettez à jour la déclaration avant de publier la version**."])
    g.tableau(["Formulaire de la console", "Réponse à donner", "À fournir / remarque"], [
        ["Politique de confidentialité", "URL : `https://forum.ganho.app/privacy_policy`", "La section 9 « Application mobile » est **rédigée** (identifiant d'appareil, jeton de 30 jours glissants, adresse IP, alerte, signaler / bloquer, suppression, âge) mais **pas encore en ligne** : à déployer (§4.5) et à faire relire. Page accessible sans connexion. **Âge** : la politique dit 15 ans, la fiche 18 ans et plus : à harmoniser"],
        ["Accès à l'application", "« Tout ou partie de mon application est limité »", "Compte de test **fourni par le client**, identifiant et mot de passe saisis **uniquement dans la console** ; instructions ci-dessous"],
        ["Annonces", "**Non** : aucune publicité", ""],
        ["Classification du contenu (IARC)", "Catégorie « Réseau social ou communication » ; violence évoquée à visée éducative ; contenu généré par les utilisateurs : oui ; pas de sexe, ni jeux d'argent, ni substances, ni position", "E-mail du titulaire. Résultat attendu de type 12+/16+ avec « interactions entre utilisateurs ». Relire chaque question : le questionnaire évolue"],
        ["Public cible et contenu", "**18 ans et plus** (à confirmer par le client)", "Ne cochez aucune tranche de moins de 18 ans (cela déclencherait la politique « Familles ») ; pas d'attrait pour les enfants"],
        ["Sécurité des données", "Voir le tableau §11.2", "Cohérent avec la politique de confidentialité"],
        ["Applications gouvernementales", "**Non**", ""],
        ["Fonctionnalités financières", "**Aucune**", ""],
        ["Applications de santé", "**Non** : ni suivi médical, ni diagnostic, ni donnée de santé structurée", "À re-confirmer si une fiche devient une aide médicale (cela peut imposer un compte organisation)"],
        ["Identifiant publicitaire", "**Non utilisé**", "Aucune permission `AD_ID` dans l'AAB (§7.4)"],
        ["Contenu généré par les utilisateurs", "Voir §11.3 : **oui, avec signalement et blocage dans l'application**", "Livré dans l'application 1.1.0, à tester sur appareil (§8.2) ; serveur v1.1 à déployer (§4.5)"],
        ["Suppression de compte", "Voir §11.4 : suppression dans l'application + URL web", "Suppression dans l'application livrée ; **page web publique à créer**"],
        ["Applications d'actualités / autres déclarations", "Non applicable (à confirmer dans la liste que la console affiche)", ""],
    ], [4.0, 6.5, 6.5])
    g.h2("11.1 Accès à l'application : texte pour l'examinateur")
    g.copier("Instructions à coller (sans mot de passe)",
             "L'application se connecte au forum GANHO. Connectez-vous avec le compte de test fourni (écran de connexion). "
             "Le fil, les fiches éducatives et les bandes dessinées s'ouvrent après connexion. La création d'une alerte ne "
             "nécessite pas de compte : ouvrez l'onglet Alerte, choisissez une catégorie, saisissez un message fictif et envoyez. "
             "L'inscription se fait sur forum.ganho.app (lien dans l'écran de connexion). Prière de n'envoyer que des messages fictifs.")
    g.copier("Réponse aux examinateurs : où trouver signalement, blocage et suppression du compte (à coller dans les instructions ou dans une réponse à Google)",
             "Contenu généré par les utilisateurs. Signaler : sur chaque publication, touchez le menu « ⋯ » à droite puis « Signaler cette publication » ; "
             "sur un profil, touchez « ⋯ » en haut puis « Signaler ce profil ». Sept motifs sont proposés (harcèlement, haine, violence, contenu sexuel, spam, "
             "usurpation d'identité, autre) avec un détail facultatif ; les signalements arrivent dans la file de modération de l'équipe du forum. "
             "Bloquer : même menu « ⋯ » puis « Bloquer » (confirmation) ; la liste se gère dans Profil, Réglages, Personnes bloquées, où l'on peut débloquer. "
             "Conditions d'utilisation et politique de confidentialité : liens sur l'écran de connexion et dans Réglages. "
             "Suppression du compte : Profil, Réglages, Supprimer mon compte (mot de passe, confirmation) ; la page web de suppression est aussi accessible "
             "sans réinstaller l'application à l'adresse indiquée dans la fiche (champ « Suppression de compte »).")
    g.attention(["**Le mot de passe du compte de test ne s'écrit nulle part ailleurs que dans le champ de la console.** Le compte est réel, créé sur `forum.ganho.app`, sans donnée personnelle ni droit d'administration.",
                 "Prévenez l'équipe GANHO **avant la revue** : une alerte envoyée par un examinateur ou un testeur entre dans le circuit réel (`ganhovbg`). Repérez-la, marquez-la « test » et supprimez-la."])
    g.h2("11.2 Sécurité des données (« Data safety »)")
    g.p("Questions générales : l'application collecte des données : **Oui** ; chiffrées en transit : **Oui** (HTTPS seulement) ; les utilisateurs peuvent demander la suppression : **Oui** ; politique Familles : sans objet (18 ans et plus) ; examen de sécurité indépendant : **Non** ; partage avec des tiers : **Non** (les prestataires qui traitent pour le compte de l'association, tel l'hébergeur, ne comptent pas comme partage selon la définition de Google : **à faire valider par le juriste**).")
    g.tableau(["Type de donnée (catégorie Play)", "Collectée", "Obligatoire ?", "Finalités à cocher"], [
        ["Informations personnelles > Adresse e-mail", "Oui (compte ; alerte : facultative)", "Compte : oui ; alerte : non", "Fonctionnalités ; gestion de compte ; communications du développeur"],
        ["Informations personnelles > Nom (pseudo)", "Oui", "Oui (compte)", "Fonctionnalités ; gestion de compte"],
        ["Informations personnelles > Numéro de téléphone", "Oui, **seulement si saisi** dans une alerte", "Non", "Fonctionnalités"],
        ["Informations personnelles > Identifiants utilisateur", "Oui", "Oui", "Fonctionnalités ; gestion de compte ; sécurité"],
        ["Mot de passe (envoyé à la connexion, haché côté site, non conservé dans l'application)", "Voir remarque", "Oui", "Gestion de compte ; sécurité. Play n'a pas de ligne dédiée : à trancher avec le juriste (souvent déclaré sous « Identifiants utilisateur »)"],
        ["Messages > Autres messages dans l'application", "Oui (alertes et réponses)", "Non", "Fonctionnalités"],
        ["Activité > Autre contenu généré par les utilisateurs (publications ; **signalements** : identifiant, motif d'une liste, détail facultatif de 500 caractères)", "Oui", "Non", "Fonctionnalités ; sécurité, modération"],
        ["Activité > Interactions avec l'application (« j'aime », fil, profils, stories, liste des comptes bloqués)", "Oui", "Non", "Fonctionnalités ; sécurité, modération"],
        ["Activité > Historique des recherches dans l'application (texte de la recherche, 2 à 80 caractères, envoyé au serveur ; aucun historique local)", "Oui, par prudence", "Non", "Fonctionnalités. **À vérifier côté serveur** : conservé ou non dans le journal ? (éphémère si non conservé)"],
        ["Appareil ou autres identifiants > ID de l'appareil (UUID propre à l'application, **pas** l'identifiant publicitaire)", "Oui", "Oui", "Fonctionnalités ; sécurité, prévention de la fraude"],
        ["Appareil ou autres identifiants > adresse IP (côté serveur, limitation de débit et journaux)", "Oui", "Oui", "Sécurité, prévention de la fraude"],
        ["Position, contacts, photos et vidéos, fichiers, audio, finances, santé, historique web", "**Non** (permissions retirées du manifeste ; aucun envoi de média : l'application affiche des images, les vidéos et l'audio s'ouvrent dans le navigateur)", "", ""],
        ["Plantages et diagnostics", "**Non** (aucun SDK de rapport de plantage)", "", "À re-déclarer si Firebase Crashlytics est ajouté"],
        ["Jeton de notification", "**Non** (aucun push en 1.1.0)", "", "À déclarer si les notifications sont livrées"],
        ["Partage d'un lien (`share_plus`)", "**Non** : l'application ne transmet que l'adresse publique d'une publication à l'application choisie par la personne ; rien n'est envoyé à GANHO ni à un tiers", "", "Aucune permission ajoutée"],
    ], [5.8, 3.8, 2.9, 4.5], taille=8)
    g.p("**Pratiques de sécurité à cocher** : données chiffrées en transit : oui ; possibilité de demander la suppression : oui ; jamais vendues, jamais utilisées pour la publicité, l'analytique ou le profilage : oui (à re-vérifier à la livraison du code) ; session stockée dans le stockage sécurisé Android (Keystore) ; pas de sauvegarde cloud (`allowBackup=false`) ; jeton haché côté serveur (SHA-256), 30 jours glissants, révocable.")
    g.attention(["Un message libre peut contenir des informations sensibles (orientation, santé…). Ne les déclarez pas comme « collectées de façon structurée » (aucun champ ne les demande) mais **dites-le dans la politique de confidentialité**. Faites valider ce point par le juriste.",
                 "La suppression du compte purge aussi les jetons, appareils et suivi d'alertes de l'application (`cl_mobile_*`) d'après le contrat v1.1 : **à vérifier sur le serveur de production** après déploiement (§4.5) avant de promettre une suppression complète. Les alertes déjà remises à l'association restent conservées (politique, section 5)."])
    g.h2("11.3 Contenu généré par les utilisateurs (UGC) : livré dans l'application, à tester sur appareil")
    g.p("Le dossier du projet (`PUBLICATION_PLAY_STORE.md` §8.2) rappelle l'exigence de Google : conditions d'utilisation interdisant le contenu répréhensible, modération efficace, **moyen de signaler** un contenu ou un utilisateur **dans l'application**, **moyen de bloquer** un utilisateur, mesures contre les abus. Je n'ai pas pu relire le texte officiel de cette politique sur la page d'aide (les pages consultées ne le contenaient pas) : **à confirmer** dans le Centre des règles de Google Play.")
    g.tableau(["Exigence", "Site web", "Application 1.1.0 (API v1.1)"], [
        ["Conditions d'utilisation", "Oui (`/terms_of_use`)", "Liens visibles sur l'écran de connexion et dans Réglages (conditions, confidentialité, cookies). Relecture juridique : le texte doit interdire expressément le contenu répréhensible"],
        ["Modération", "Oui (mots interdits, file de signalements, sanctions)", "Mots interdits appliqués à la publication ; **les signalements de l'application alimentent la file « Modération »** (motif en tête du commentaire). Modération humaine : **délai de traitement à confirmer par le client**"],
        ["Signalement", "Oui", "**Oui** : menu « ⋯ » sur chaque publication et profil, 7 motifs + détails (500 caractères), confirmation, cas « déjà signalé », absent sur son propre contenu"],
        ["Blocage d'un utilisateur", "Oui", "**Oui** : « Bloquer » (confirmation) depuis la publication et le profil ; Profil › Réglages › Personnes bloquées pour débloquer ; effet dans les deux sens"],
        ["Limitation anti-abus", "Oui", "Oui (20 publications / 10 min ; 10 signalements / h par compte ; 40 blocages / h)"],
    ], [4.2, 6.0, 6.8])
    g.ok(["Écart « signalement / blocage absents » : **fermé côté application et API** (testé contre le forum local avec des comptes jetables).",
          "Réponse IARC : contenu généré par les utilisateurs **oui, avec signalement et blocage**."], "ÉCART FERMÉ")
    g.attention(["**Restent à faire avant la production** : déployer l'API v1.1 sur le serveur (§4.5), cocher la recette §8.2 sur un vrai appareil (n° 9 et 10), faire relire les conditions et confirmer le délai de traitement des signalements.",
                 "Si la recette échoue : ne soumettez pas à la production (le refus par Google serait probable)."], "AVANT LA PRODUCTION")
    g.h2("11.4 Suppression de compte : dans l'application livrée, page web publique à créer")
    g.p("Règle officielle (page answer/13327111) : si l'application permet de créer un compte **dans l'application** ou renvoie vers un parcours externe de création, elle doit offrir **un chemin de suppression dans l'application** (bien visible, par exemple dans les paramètres du compte) **et** une **adresse web** où l'on peut demander la suppression du compte et des données **sans réinstaller l'application**. La page web doit fonctionner, montrer clairement la démarche et citer le nom de l'application ou du développeur tel qu'affiché sur Google Play. Les données gardées pour des raisons de sécurité, de fraude ou de loi doivent être annoncées (par exemple dans la politique).")
    g.tableau(["Point", "Situation au 16 nov. 2026 (version 1.1.0)"], [
        ["Création du compte", "Sur le site (`forum.ganho.app/guest`), l'application y renvoie : la règle s'applique aussi aux parcours externes d'après la page officielle"],
        ["Dans l'application", "**Livré** : Profil › Réglages › Supprimer mon compte (informations, mot de passe, confirmation, suppression immédiate, purge locale complète, retour à l'accueil) ; les comptes administrateur sont refusés (message)"],
        ["Côté serveur", "Compte, publications, réponses, « j'aime », abonnements, messages privés, signets, notifications, signalements, blocages, sessions, jetons, appareils et suivi d'alertes de l'application (contrat v1.1 §3) : **à vérifier en production**. **Conservées** : alertes déjà remises à l'association, traces de modération nécessaires, passages cités par d'autres membres (politique, section 9)"],
        ["Adresse à saisir dans la console", "`https://forum.ganho.app/supprimer-mon-compte` : page publique, sans connexion, créée côté forum (à déployer avant l'envoi). Elle explique la suppression depuis l'application (Profil › Réglages › Supprimer mon compte) ou le site (Paramètres › Supprimer mon compte, chemin connecté `/settings/delete`), la demande par e-mail à `contact@ganho.app` (réponse sous 48 h, sans pièce d'identité), les données supprimées et conservées. L'application garde le lien « Ouvrir la page web de suppression », qui pointe vers cette page"],
        ["Alertes", "Suppression sur demande à `contact@ganho.app` (à confirmer) ; durée de conservation à indiquer (selon la section 5 de la politique)"],
    ], [5.0, 12.0])

    # ---------------------------------------------------------------- 12
    g.h1("12. Pays et tarification")
    g.etape("12.1", "Choisir les pays", "Client",
            ou="Play Console > l'application > « Production » (ou la piste) > « Pays/régions » > Ajouter des pays.",
            quoi=["Proposition : commencer par le **Bénin** seul, élargir ensuite : l'ajout ou le retrait d'un pays se fait sans nouvelle version (dossier du projet).",
                  "La distribution mondiale expose des personnes dans des pays où la loi est hostile : décision du client."],
            resultat="La liste des pays choisis s'affiche avec leur état.",
            erreurs="Choisir « tous les pays » sans y avoir réfléchi. Les durées de réponse et contacts locaux ne valent que pour le Bénin.")
    g.etape("12.2", "Vérifier la tarification", "Client",
            ou="Play Console > Paramètres de l'application (ou « Tarification et distribution »).",
            quoi="Gratuite. Aucune publicité, aucun achat intégré.",
            resultat="Mention « Gratuite ».",
            erreurs="On ne peut pas passer d'une application gratuite à payante.")

    # ---------------------------------------------------------------- 13
    g.h1("13. Premier envoi : test interne")
    g.p("Les **pistes** (canaux de diffusion) vont de la plus restreinte à la plus large : **test interne** (jusqu'à une petite liste de testeurs, sans examen long) → **test fermé** → **test ouvert** → **production**. On commence toujours par le test interne. (Description générale des pistes : connaissance de la console, non vérifiée sur une page citée ici.)")
    g.etape("13.1", "Créer la version de test interne", "Développeur",
            ou="Play Console > l'application > « Test et publication » > « Tests » > « Test interne » > « Créer une version ».",
            quoi=["À la première fois : **acceptez Play App Signing** (Google garde la clé de signature ; votre `.jks` est la clé d'upload).",
                  "Téléversez `build\\app\\outputs\\bundle\\release\\app-release.aab`.",
                  "Nom de la version : par exemple `1.1.0 (2)`. Notes de version : celles du §10.5.",
                  "Si la console le demande : téléversez `mapping.txt`."],
            resultat="La console lit le paquet, affiche versionCode 2 et le nom de package `app.ganho.forum`, puis le bouton « Suivant » devient actif.",
            erreurs=["« Le versionCode a déjà été utilisé » : §6.",
                     "« Vous avez signé avec la clé de debug » : §5.2 et §7.3.",
                     "« Cible l'API 35 ou moins » : le `targetSdk` du projet est 36 avec Flutter 3.50.0 ; ne pas le baisser.",
                     "Avertissements « aucun symbole de débogage » : non bloquants."])
    g.etape("13.2", "Enregistrer et publier la version", "Développeur",
            ou="Écran suivant : « Enregistrer », puis « Passer à l'examen de la version » et « Lancer le déploiement du test interne ».",
            quoi="Relisez le récapitulatif : s'il y a une erreur (rouge), corrigez ; les avertissements (jaune) se lisent.",
            resultat="La version passe en « Disponible pour les testeurs internes ».",
            erreurs="Section « Contenu de l'application » incomplète : retourner au §11.")
    g.etape("13.3", "Ajouter les testeurs", "Client (liste), Développeur (saisit)",
            ou="Test interne > onglet « Testeurs » > créer une liste d'adresses e-mail.",
            quoi="Ajoutez les adresses Gmail (ou comptes Google) de 1 à 2 personnes pour commencer. Copiez le **lien d'invitation** de la page.",
            resultat="Les testeurs ouvrent le lien sur leur téléphone, acceptent, puis installent depuis Google Play.",
            erreurs="Tester avec une adresse qui n'est pas un compte Google : le lien ne marche pas. Les testeurs doivent utiliser le compte ajouté.")
    g.p("Donnez aux testeurs : le compte de test (par un canal sûr), l'obligation de n'écrire que des messages **fictifs**, et le rappel de ne pas montrer l'application à des tiers sans accord.")

    # ---------------------------------------------------------------- 14
    g.h1("14. Test fermé : 12 testeurs pendant 14 jours")
    g.info(["**Source officielle** : https://support.google.com/googleplay/android-developer/answer/14151465 (consultée le 16 novembre 2026). Elle s'applique aux **comptes personnels créés après le 13 novembre 2023** : au moins **12 testeurs** doivent avoir rejoint le test fermé et y rester **14 jours consécutifs** ; un testeur qui se désinscrit puis revient ne compte pas pour les 14 jours. Le test fermé est obligatoire avant la demande de production ; Google examine la demande en général sous sept jours, parfois plus ; avec moins de 12 testeurs, Google peut exiger de continuer.",
            "Si le compte est de type **organisation**, la règle ne s'applique pas d'après les sources consultées : **à confirmer** dans la console (le tableau de bord montre ou non « Passer en production »)."])
    g.etape("14.1", "Créer la piste de test fermé", "Développeur",
            ou="Test et publication > Tests > « Test fermé » > « Créer une piste » (ou utiliser la piste proposée) > « Créer une version ».",
            quoi=["Téléversez le même AAB, ou un AAB plus récent avec un `versionCode` plus grand.",
                  "Créez une liste de testeurs (adresses Google) et cochez-la pour la piste."],
            resultat="Un lien d'invitation (adresse web « opt-in ») est généré.",
            erreurs="Version non publiée sur la piste : les testeurs ne voient rien.")
    g.etape("14.2", "Recruter au moins 12 testeurs, avec une marge", "Client",
            ou="Hors console : réseau de l'association.",
            quoi=["Visez **15 à 20** personnes pour absorber les désinscriptions. Elles doivent accepter l'invitation **et rester inscrites 14 jours de suite**.",
                  "Envoyez : le lien, les consignes (messages fictifs, aucune vraie alerte), une adresse pour les retours."],
            resultat="Le tableau de bord de la piste affiche le nombre de testeurs inscrits.",
            erreurs=["Compter des personnes qui n'ont pas cliqué sur « Devenir testeur ».",
                     "Un testeur qui quitte puis revient : son décompte repart.",
                     "Recruter par de fausses identités : à proscrire."])
    g.etape("14.3", "Pendant les 14 jours", "Développeur + Client",
            ou="Play Console > Tests > Test fermé, onglet « Commentaires » ; courriels des testeurs.",
            quoi=["Lisez les retours et corrigez les vrais problèmes (nouvel AAB, `versionCode` +1, même piste).",
                  "Gardez un journal : date de début, nombre de testeurs, problèmes, corrections.",
                  "Vérifiez que l'équipe supprime les alertes de test."],
            resultat="Au 14e jour consécutif avec 12 testeurs ou plus, la demande de production devient possible.",
            erreurs="Publier une nouvelle version qui ne s'installe pas chez les testeurs. Oublier de répondre aux testeurs.")
    g.info(["Le rapport « avant lancement » de Google (compatibilité, accessibilité, sécurité) est généré quand un paquet est testé : lisez-le (dossier du projet, checklist E)."])

    # ---------------------------------------------------------------- 15
    g.h1("15. Demander la production et publier")
    g.etape("15.1", "Demander l'accès à la production", "Client + Développeur",
            ou="Play Console > Tableau de bord > « Passer en production » (libellé officiel : « Apply for production »).",
            quoi=["Remplissez les trois parties : « À propos de votre test fermé » (comment vous avez recruté, ce que vous avez corrigé), « À propos de votre application », « À propos de votre préparation à la production ».",
                  "Soyez factuel : nombre de testeurs, durée, retours reçus, corrections faites."],
            resultat="La demande est envoyée ; Google répond en général sous 7 jours (parfois plus).",
            erreurs="Moins de 12 testeurs ou moins de 14 jours : la demande est refusée ou Google demande de continuer.")
    g.etape("15.2", "Créer la version de production", "Développeur",
            ou="Test et publication > Production > « Créer une version ».",
            quoi=["Téléversez l'AAB final (ou « Ajouter à partir de la bibliothèque » pour reprendre celui du test).",
                  "Collez les notes de version (§10.5).",
                  "Vérifiez les pays (§12)."],
            resultat="Récapitulatif sans erreur rouge.",
            erreurs="Déclarations incomplètes ; cible API trop basse (exigence officielle : Android 16, API 36, pour les nouvelles applications et les mises à jour depuis le 31 août 2026 ; page answer/11926878).")
    g.etape("15.3", "Envoyer pour examen", "Développeur + Client",
            ou="Bouton « Envoyer les modifications pour examen » (ou « Enregistrer puis publier »).",
            quoi="Activez de préférence la « publication gérée » (libellé à confirmer) pour décider vous-même du moment où l'application devient visible une fois approuvée.",
            resultat="Statut « En cours d'examen ». Google conseille de compter au moins une semaine de marge ; un nouvel envoi pendant l'examen remet le compte à zéro.",
            erreurs="Modifier la fiche en boucle pendant l'examen.")
    g.attention(["**Déploiement progressif** : d'après la page officielle (answer/6167150), le déploiement par pourcentage est possible **pour les mises à jour seulement, pas pour la toute première publication**. Pour une première publication prudente, limitez-vous aux **pays** (par exemple le Bénin seul, §12) ; utilisez le pourcentage (par exemple 20 % puis 100 %) dès la version suivante."], "CORRECTION DU DOSSIER INTERNE")
    g.etape("15.4", "Annoncer", "Client",
            ou="Hors console.",
            quoi="Une fois l'application « Disponible », partagez le lien de la fiche avec prudence (public vulnérable) ; sans promettre l'anonymat total.",
            resultat="L'application est installable depuis Google Play.")

    # ---------------------------------------------------------------- 16
    g.h1("16. Après la publication")
    g.h2("16.1 Surveiller")
    g.tableau(["Où (libellés à confirmer)", "Quoi regarder", "Fréquence"], [
        ["Qualité > Android vitals", "Taux de plantage et de blocage ; seuils de Google", "Chaque semaine"],
        ["Qualité > Plantages et ANR", "Piles d'erreurs ; il faut le fichier `mapping.txt` et les symboles pour les lire", "Chaque semaine"],
        ["Avis et notes", "Répondre avec courtoisie, sans détail personnel", "Chaque semaine"],
        ["Courriels de la console (adresse du compte)", "Messages de politique de Google : y répondre dans le délai indiqué", "Chaque jour les premières semaines"],
        ["Boîte `contact@ganho.app` et alertes reçues", "Retours des utilisateurs ; alertes de test à supprimer", "Chaque jour"],
    ], [5.5, 8.0, 3.5])
    g.h2("16.2 Publier une mise à jour, pas à pas")
    g.etape("16.2.1", "Préparer", "Développeur",
            ou="`pubspec.yaml`.",
            quoi=["Augmentez `versionCode` (après le `+`) et, si besoin, `versionName`.",
                  "Relancez `flutter analyze`, `flutter test`.",
                  "Si la collecte de données a changé : mettez à jour la Sécurité des données et la politique **avant**."],
            resultat="Numéro de version jamais utilisé.",
            erreurs="Oublier de mettre à jour la déclaration.")
    g.etape("16.2.2", "Construire et contrôler", "Développeur",
            ou="PowerShell.",
            quoi="Reprenez les étapes 7.1 à 7.5 (symboles dans un nouveau dossier `build\\symbols\\<version>`).",
            resultat="AAB signé avec la clé d'upload.")
    g.etape("16.2.3", "Envoyer", "Développeur",
            ou="Production > Créer une version (ou une piste de test d'abord).",
            quoi=["Téléversez l'AAB ; écrivez les notes de version (modèle en annexe).",
                  "Activez le **déploiement progressif** : 20 %, puis 50 %, puis 100 % si les vitals sont bons (page officielle answer/6167150 ; vous pouvez l'arrêter ou l'augmenter)."],
            resultat="Statut « En cours d'examen » puis « Disponible ».",
            erreurs="Pourcentage augmenté trop vite malgré des plantages : arrêtez le déploiement dans la console.")
    g.h2("16.3 Répondre à un refus ou à un avertissement de politique")
    g.puces(["Lisez **tout** l'e-mail de Google et la page « Statut de la politique » : ils citent la règle et la version concernées.",
             "Ne renvoyez pas la même version sans changement.",
             "Corrigez réellement le point (fiche, déclaration, paquet, page web), puis envoyez une nouvelle version (`versionCode` plus grand) ou répondez via « Contester » / formulaire d'appel s'il s'agit d'une erreur de Google.",
             "Répondez de façon courte, factuelle et polie (modèle en annexe).",
             "Gardez une trace datée dans l'archive."], numerote=True)
    g.tableau(["Motif probable de refus (dossier du projet)", "Remède"], [
        ["Contenu généré par les utilisateurs : signalement ou blocage introuvable pour l'examinateur", "Livrés dans l'application 1.1.0 : indiquer où les trouver (texte « Réponse aux examinateurs », §11.1) ; vérifier le serveur v1.1 (§4.5)"],
        ["Politique de confidentialité ne mentionnant pas l'application", "Déployer la section 9 et republier la page (§4.5, §11)"],
        ["Pas de moyen de supprimer le compte et les données", "Suppression dans l'application livrée ; **page publique** à créer et à saisir dans la console (§11.4)"],
        ["Permission inutile", "Aucune attendue (`INTERNET`, `ACCESS_NETWORK_STATE`) : contrôler le manifeste fusionné (`PERMISSIONS.md` §4)"],
        ["Fiche décrivant une fonction absente", "Retirer la ligne de la description"],
        ["Compte de test qui ne marche pas", "Vérifier et resaisir les identifiants dans « Accès à l'application »"],
        ["Cible d'API trop basse", "Cible 36 ou plus (§15.2)"],
    ], [8.5, 8.5])

    # ---------------------------------------------------------------- 17
    g.h1("17. Annexes")
    g.h2("17.1 Checklist imprimable")
    check = [
        ("Compte", ["Compte Google dédié, validation en deux étapes", "Type de compte décidé, 25 USD payés", "Identité vérifiée", "Appareil Android vérifié (compte personnel)", "Développeur invité avec droits limités", "Nom de package enregistré"]),
        ("Poste et code", ["Licences Android acceptées ; `flutter doctor -v` sans erreur Android", "Code livré ; `flutter analyze` et `flutter test` verts", "API de production répond (status 200, me 401 avec faux jeton, me 200 avec vrai jeton) et v1.1 déployée (§4.5)", "Aucune adresse locale dans `lib/`"]),
        ("Clé et build", ["Keystore sauvegardé en 2 copies hors poste et testé", "`storeFile` vérifié, alias `upload`", "`versionCode` jamais utilisé", "AAB construit, signature « jar verified », empreinte = clé d'upload", "Permissions de l'AAB contrôlées (rien de `share_plus`)", "`mapping.txt` et symboles archivés"]),
        ("Fiche", ["Textes collés et relus", "Icône et image de présentation validées", "2 à 8 captures sans visage ni donnée personnelle", "Catégorie, e-mail public, site web"]),
        ("Contenu de l'application", ["Politique de confidentialité à jour (application incluse)", "Accès : instructions + compte de test saisis dans la console", "Annonces : non ; public cible 18+ ; IARC ; Sécurité des données", "Santé : non ; gouvernement : non ; finances : aucune ; ID publicitaire : non", "UGC : signalement et blocage livrés et testés sur appareil (§8.2), délai de modération confirmé", "Suppression de compte : dans l'application (testée, §8.3) + page web publique créée et saisie"]),
        ("Tests et production", ["Test interne installé par 1 à 2 personnes", "Test fermé : 12 testeurs ou plus, 14 jours consécutifs (compte personnel)", "Équipe prévenue pour supprimer les alertes de test", "Demande de production envoyée puis acceptée", "Pays choisis ; examen lancé"]),
        ("Après", ["Archive : AAB, empreinte, mapping, symboles, captures, textes", "Prochain versionCode noté", "Android vitals consultés chaque semaine"]),
    ]
    for titre, items in check:
        g.p("**%s**" % titre, 9.5, 2)
        for it in items:
            par = doc.add_paragraph()
            par.paragraph_format.space_after = Pt(1)
            par.paragraph_format.left_indent = Cm(0.4)
            inline(par, "☐  " + it, 9.5)
    g.h2("17.2 Glossaire")
    g.tableau(["Terme", "Signification simple"], [
        ["**AAB** (Android App Bundle)", "Fichier `.aab` envoyé à Google ; Google en fabrique les installations adaptées à chaque téléphone"],
        ["**APK**", "Fichier d'installation direct, utile pour tester sur un téléphone"],
        ["**Keystore / `.jks`**", "Fichier coffre qui contient la clé de signature d'upload"],
        ["**Clé d'upload**", "Votre clé : elle prouve que le paquet vient de vous ; réinitialisable"],
        ["**App Signing by Google Play**", "Google garde la clé finale de signature de l'application et re-signe le paquet"],
        ["**versionCode / versionName**", "Numéro technique (entier qui monte, 2 pour la 1.1.0) / numéro lisible (1.1.0)"],
        ["**Piste (track)**", "Canal de diffusion : test interne, fermé, ouvert, production"],
        ["**Déploiement progressif**", "Mise à jour proposée d'abord à un pourcentage d'utilisateurs"],
        ["**Data Safety** (Sécurité des données)", "Formulaire qui décrit les données collectées ; affiché au public"],
        ["**IARC**", "Questionnaire qui donne la classification par âge de l'application"],
        ["**UGC**", "Contenu généré par les utilisateurs (publications, messages)"],
        ["**targetSdk / API 36**", "Version d'Android pour laquelle l'application est conçue ; Google en impose un minimum"],
        ["**D-U-N-S**", "Numéro d'identification d'entreprise (Dun & Bradstreet) demandé aux comptes organisation"],
        ["**R8 / mapping.txt**", "Outil qui réduit le code ; le fichier permet de relire les erreurs"],
        ["**Android vitals**", "Rapports de Google sur la stabilité de l'application"],
        ["**Play Console**", "Site d'administration de vos applications sur Google Play"],
    ], [5.2, 11.8])
    g.h2("17.3 Modèle de notes de version")
    g.copier("Mise à jour (à adapter, 500 caractères maximum)",
             "Version 1.1.1 : corrections de stabilité, amélioration de la lecture des bandes dessinées, messages d'erreur plus clairs. "
             "Aucun changement dans les données collectées.")
    g.h2("17.4 Modèle de réponse à un refus")
    g.copier("Réponse à Google (à adapter)",
             "Bonjour,\n"
             "Merci pour votre message du [date] concernant GANHO Forum (app.ganho.forum), version [numéro].\n"
             "Nous avons corrigé le point signalé : [décrire en une ou deux phrases : par exemple « ajout d'un bouton Signaler et Bloquer dans chaque publication » ou « mise à jour de la politique de confidentialité à l'adresse ... »].\n"
             "La nouvelle version [versionCode] a été envoyée le [date]. Le compte de test pour l'examen est renseigné dans « Accès à l'application ».\n"
             "Nous restons disponibles pour tout complément.\n"
             "Association BESYP, contact@ganho.app")
    g.h2("17.5 Contacts et liens")
    g.tableau(["Sujet", "Contact / lien"], [
        ["Contact public de l'application", "`contact@ganho.app` (à confirmer comme adresse publique)"],
        ["Aide de la console", "support.google.com/googleplay/android-developer (Aide, formulaire de contact depuis l'icône « ? » de la console)"],
        ["Création du compte", "support.google.com/googleplay/android-developer/answer/6112435"],
        ["Informations requises (types de compte, D-U-N-S)", "support.google.com/googleplay/android-developer/answer/10788890"],
        ["Test fermé obligatoire (comptes personnels)", "support.google.com/googleplay/android-developer/answer/14151465"],
        ["Niveau d'API cible", "support.google.com/googleplay/android-developer/answer/11926878"],
        ["Suppression de compte (exigences)", "support.google.com/googleplay/android-developer/answer/13327111"],
        ["Déploiement progressif", "support.google.com/googleplay/android-developer/answer/6167150"],
        ["Examen et publication", "support.google.com/googleplay/android-developer/answer/9859654"],
        ["Vérification des développeurs Android", "developer.android.com/developer-verification/guides"],
        ["Hébergeur du forum", "TrueHost (d'après les pages légales du site) : pour l'en-tête Authorization et le certificat HTTPS"],
    ], [6.0, 11.0])
    g.h2("17.6 Ce qui reste à fournir par le client")
    g.tableau(["#", "À fournir", "Où ça sert"], [
        ["1", "Compte développeur (25 USD), type de compte, identité légale, adresse, e-mail et téléphone publics", "§1"],
        ["2", "Nom légal exact de l'association BESYP et de son représentant", "§1, fiche"],
        ["3", "Public cible 18 ans et plus : confirmation ; pays de distribution", "§11, §12"],
        ["4", "Compte de test pour l'examinateur (identifiant et mot de passe, à saisir dans la console seulement)", "§11.1"],
        ["5", "Mise en ligne de la politique de confidentialité mise à jour (section 9) ; âge minimal harmonisé (15 ans dans la politique, 18 ans et plus dans la fiche) ; page publique de suppression de compte (`/supprimer-mon-compte`)", "§4.5, §11, §11.4"],
        ["6", "Délai de traitement des signalements à annoncer ; relecture juridique des conditions (interdiction du contenu répréhensible)", "§11.3"],
        ["7", "Validation juridique des déclarations", "§11"],
        ["8", "Validation de l'icône, de l'image de présentation, des textes (et de la description courte discrète ou non)", "§10"],
        ["9", "12 testeurs (15 à 20 conseillés) pour 14 jours", "§14"],
        ["10", "Sauvegarde du keystore et des mots de passe dans un coffre", "§5"],
        ["11", "Arbitrage marque : l'application s'appelle « GANHO Forum » mais le logo et les pages portent « GANXÔ »", "Fiche"],
    ], [0.9, 12.5, 3.6])
    g.h2("17.7 Questions fréquentes")
    for q, r in [
        ("Peut-on publier sans compte développeur ?", "Non. Le compte et sa vérification sont indispensables."),
        ("Peut-on envoyer un APK à la place de l'AAB ?", "Non pour une nouvelle application sur Google Play : l'AAB est exigé. L'APK sert à tester sur un téléphone."),
        ("Combien de temps avant que l'application soit visible ?", "Compte personnel : plusieurs semaines (vérification, 14 jours de test fermé, examen). Prévoir au moins une semaine après l'envoi pour l'examen."),
        ("Les testeurs peuvent-ils envoyer de vraies alertes ?", "Non : messages fictifs seulement. Chaque alerte atteint l'équipe réelle."),
        ("J'ai perdu le mot de passe du keystore.", "La clé d'upload se réinitialise (§5.5) : demande du propriétaire du compte à Google, avec un nouveau certificat."),
        ("Google a refusé : que faire ?", "§16.3 : corriger réellement puis renvoyer une nouvelle version."),
        ("Peut-on changer le nom `app.ganho.forum` ?", "Non, après la publication. Le nom affiché (GANHO Forum) peut se modifier dans la fiche."),
        ("L'application est-elle anonyme ?", "Il ne faut jamais le promettre : l'adresse IP est vue par le serveur et un identifiant propre à l'application est transmis."),
    ]:
        g.p("**%s**" % q, 9.5, 1)
        g.p(r, 9.5, 5)
    g.h2("17.8 Ce qui n'a pas pu être confirmé")
    g.puces([
        "Les libellés exacts de la Play Console (menus, boutons) : aucun accès à un compte ; ils sont donnés d'après le dossier du projet et les pages d'aide, et changent.",
        "La durée de la vérification d'identité (environ 3 jours ouvrés d'après un résumé de l'aide Google ; la page de création du compte ne donne pas de durée).",
        "Les conditions précises du compte organisation (pas de test fermé obligatoire d'après les sources du dossier ; non vérifié sur une page officielle). Le coût et le délai d'obtention d'un numéro D-U-N-S.",
        "Le texte officiel de la politique « Contenu généré par les utilisateurs » (signalement et blocage) : repris du dossier du projet, la page d'aide consultée ne le contenait pas.",
        "Le calendrier exact de la vérification des développeurs Android : les sources divergent (30 septembre 2026 dans 4 pays d'après le guide officiel, mondial ensuite).",
        "Les captures d'écran de la Play Console : non disponibles.",
        "Le fonctionnement de l'application sur Android (partage natif, ouverture des vidéos, manifeste fusionné : jamais exercés) ; le déploiement de l'API v1.1 sur le serveur de production ; la durée de conservation de la recherche dans le journal serveur ; le délai de traitement des signalements."])
    return doc


def pdf() -> bool:
    cible = ICI / (SORTIE.stem + ".pdf")
    ps = ("$w=New-Object -ComObject Word.Application;$w.Visible=$false;try{"
          "$d=$w.Documents.Open('%s');$d.Fields.Update()|Out-Null;"
          "foreach($t in $d.TablesOfContents){$t.Update()};$d.Save();"
          "$d.SaveAs([ref]'%s',[ref]17);$d.Close()}finally{$w.Quit()}" % (SORTIE, cible))
    try:
        subprocess.run(["powershell", "-NoProfile", "-Command", ps], check=False, capture_output=True, timeout=240)
    except Exception as e:  # noqa: BLE001
        print("PDF non produit :", type(e).__name__)
    return cible.exists()


def main():
    print("Controle des textes :")
    tx = lire_textes()
    doc = construire(tx)
    doc.save(SORTIE)
    print("OK :", SORTIE.name, SORTIE.stat().st_size // 1024, "Ko")
    print("PDF :", "produit" if pdf() else "non produit")


if __name__ == "__main__":
    main()
