#!/usr/bin/env python3
"""Refait les captures de l'application GANHO Forum dans `sources/` (1080x1920, PNG) : méthode de `docs/AUDIT_FIDELITE_MOBILE.md`.

IMPORTANT, HONNÊTETÉ : ces captures ne sont PAS natives Android. C'est l'application Flutter RÉELLE (le code de `lib/`)
compilée en WEB (CanvasKit) et rendue dans Chrome à 360x640 px CSS, facteur 3 = 1080x1920, contre l'API mobile v1 d'un forum
local. Le rendu natif (Roboto réelle, ombres, élévation, clavier, geste retour, barre d'état) peut différer : voir le guide
GUIDE_VISUELS_PLAY_STORE.md §0 (reprise sur émulateur avant soumission si Google l'exige).

Étapes (rien n'est écrit dans le projet hors `sources/`) :
  1. copie temporaire du projet SANS keystore, SANS android/key.properties, SANS build/ (le dossier `web/` n'existe pas dans le
     projet : `flutter create --platforms web .` est exécuté dans la COPIE seulement) ;
  2. `flutter build web --release --dart-define=API_BASE=<forum>/api/mobile/v1` dans la copie ;
  3. petit serveur local (port 8099) : sert le build et relaie `/api/` et `/themes/` vers le forum (images de couverture) ;
  4. Playwright (Chrome, 360x640, échelle 3, sémantique Flutter activée : les boutons sont cliqués par leur NOM ACCESSIBLE) ;
  5. un FILTRE de requêtes remplace à la volée les auteurs réels, leurs textes et leurs avatars par des personnages fictifs
     (Lumière, Cap_Sud, Étoile, Baobab) : aucune donnée réelle n'est écrite dans `sources/` ;
  6. captures clair puis nuit, puis états (429, erreur, hors ligne, vide) ; carrousel et splash en clair seulement.

Prérequis : Flutter dans le PATH, `pip install playwright pillow`, Chrome, un forum de TEST démarré avec un compte de test
(ex. `php -S 127.0.0.1:8001` dans forumganho/ avec le routeur du .htaccess ; compte créé par `php core/seeders/test_accounts.php`).
Le compte se donne par l'ENVIRONNEMENT (jamais écrit dans un fichier ni en argument) :
    set GANHO_TEST_USER=...      set GANHO_TEST_PASSWORD=...        (PowerShell : $env:GANHO_TEST_USER = "...")

    python capturer_ecrans.py                       # tout refaire (build web inclus)
    python capturer_ecrans.py --sans-build          # réutiliser le dernier build (.cache/web/build/web)
    python capturer_ecrans.py --forum http://127.0.0.1:8001 --etapes principal etats
    python capturer_ecrans.py --verifier            # seulement contrôler les fichiers de sources/ (taille 1080x1920)

Aucune publication ni alerte n'est créée (composeur ouvert puis fermé sans envoi ; le SOS ne fait que préparer).
Après usage : supprimer les lignes `cl_mobile_tokens` / `cl_mobile_devices` de la session de test et vider `cl_rate_limits`.
Les écrans 05, 07, 11a (calques) et 15 demandent des données de test précises : voir « Limites » dans le guide.
"""
from __future__ import annotations

import argparse
import http.server
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import urllib.error
import urllib.request
from pathlib import Path

ICI = Path(__file__).resolve().parent
PROJET = ICI.parents[1]                      # forumganho-mobile/
SOURCES = ICI / "sources"
CACHE = ICI / ".cache" / "web"
PORT = 8099
URL = f"http://127.0.0.1:{PORT}/"
TAILLE = (360, 640)
ECHELLE = 3

# Personnages fictifs substitués aux auteurs réels (jamais de donnée réelle dans les captures)
POOL = [
    ("Lumière", "lumiere_s", "Aujourd’hui j’ai osé en parler à une amie. Elle m’a écouté·e sans me juger. Merci à ce forum de m’avoir donné le courage. 🌈"),
    ("Cap_Sud", "cap_sud", "Astuce : activez la double vérification sur tous vos comptes, et changez le code de verrouillage de votre téléphone régulièrement."),
    ("Étoile", "etoile_b", "Est-ce que quelqu’un connaît une façon douce d’en parler à ses parents ? J’ai besoin de conseils, sans pression."),
    ("Baobab", "baobab_k", "Petite victoire de la semaine : j’ai bloqué et signalé un faux profil. On n’est pas seul·e, parlez-en."),
    ("Lumière", "lumiere_s", "Rappel : vous n’avez rien à prouver. Prenez le temps qu’il vous faut."),
    ("Cap_Sud", "cap_sud", "Les fiches éducatives m’ont aidé à comprendre comment garder des preuves. Je recommande."),
]
ATTENDUS = [
    "01-splash", "02-carrousel-1", "02-carrousel-2", "02-carrousel-4", "03-connexion", "04-accueil-fil", "05-detail-publication",
    "06-publier", "07-notifications", "08-education-liste", "09-education-fiche", "10-bd-liste", "11-bd-lecteur-bulles",
    "11a-bd-lecteur-calques", "12-bd-pas-a-pas", "13-alerte-chat", "14-sos-maintien", "14b-sos-pret", "15-mes-alertes",
    "16-profil-reglages", "17-etat-429", "18-etat-erreur", "19-etat-hors-ligne", "20-etat-vide",
]


# --------------------------------------------------------------------------- build web dans une copie
def lancer(cmd, cwd, env=None):
    r = subprocess.run(cmd, cwd=cwd, env=env, shell=(os.name == "nt"), capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        sys.exit(f"Échec : {' '.join(cmd)}\n{r.stdout[-1500:]}\n{r.stderr[-1500:]}")
    return r


def construire(forum: str) -> Path:
    copie = CACHE / "projet"
    if copie.exists():
        shutil.rmtree(copie)
    CACHE.mkdir(parents=True, exist_ok=True)
    ignore = shutil.ignore_patterns("build", ".dart_tool", "keystore", "key.properties", "*.jks", "*.keystore", ".idea", "docs", ".git")
    shutil.copytree(PROJET, copie, ignore=ignore)
    lancer(["flutter", "create", "--platforms", "web", "."], copie)
    lancer(["flutter", "pub", "get"], copie)
    lancer(["flutter", "build", "web", "--release", f"--dart-define=API_BASE={forum}/api/mobile/v1"], copie)
    return copie / "build" / "web"


# --------------------------------------------------------------------------- serveur local
def servir(racine: Path, forum: str):
    class H(http.server.SimpleHTTPRequestHandler):
        def __init__(self, *a, **k):
            super().__init__(*a, directory=str(racine), **k)

        def log_message(self, *a):
            pass

        def _relais(self):
            n = int(self.headers.get("Content-Length") or 0)
            corps = self.rfile.read(n) if n else None
            req = urllib.request.Request(forum + self.path, data=corps, method=self.command)
            for k in ("Authorization", "X-Device-Id", "Idempotency-Key", "Content-Type", "Accept"):
                if self.headers.get(k):
                    req.add_header(k, self.headers[k])
            try:
                r = urllib.request.urlopen(req, timeout=30)
                code, data, hd = r.status, r.read(), r.headers
            except urllib.error.HTTPError as e:
                code, data, hd = e.code, e.read(), e.headers
            self.send_response(code)
            for k in ("Content-Type", "Retry-After"):
                if hd.get(k):
                    self.send_header(k, hd[k])
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def do_GET(self):
            if self.path.startswith(("/api/", "/themes/")):
                return self._relais()
            return super().do_GET()

        def do_POST(self):
            return self._relais()

        def do_DELETE(self):
            return self._relais()

    srv = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), H)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv


# --------------------------------------------------------------------------- pilote Playwright
class Pilote:
    def __init__(self, forum: str, nuit=False, sortie: Path = SOURCES):
        from playwright.sync_api import sync_playwright
        self.forum, self.sortie = forum, sortie
        self.p = sync_playwright().start()
        exe = os.environ.get("PW_CHROMIUM") or os.environ.get("XM_CHROMIUM")
        args = ["--disable-web-security"]
        self.b = (self.p.chromium.launch(executable_path=exe, args=args) if exe
                  else self.p.chromium.launch(channel="chrome", args=args))
        self.ctx = self.b.new_context(viewport={"width": TAILLE[0], "height": TAILLE[1]}, device_scale_factor=ECHELLE,
                                      is_mobile=True, has_touch=True, locale="fr-FR",
                                      color_scheme="dark" if nuit else "light")
        self.pg = self.ctx.new_page()
        self.erreurs = []
        self.pg.on("pageerror", lambda e: self.erreurs.append(str(e)))
        self.nuit = nuit
        self.filtre()

    def filtre(self, fiction=True):
        """Relaie les appels du forum avec CORS et remplace les auteurs réels par des personnages fictifs."""
        cnt = [0]
        forum = re.escape(self.forum)

        def rew(o):
            if isinstance(o, dict):
                if "author" in o and "text" in o and isinstance(o["author"], dict):
                    n, u, t = POOL[cnt[0] % len(POOL)]
                    cnt[0] += 1
                    o["text"] = t
                    o["author"].update({"name": n, "username": u, "avatar": "", "verified": False, "about": ""})
                    o["media"] = []
                    return o
                for k, v in list(o.items()):
                    o[k] = rew(v)
            elif isinstance(o, list):
                return [rew(x) for x in o]
            return o

        cors = {"access-control-allow-origin": "*", "access-control-allow-headers": "*", "access-control-allow-methods": "*"}

        def api(route):
            r = route.request
            if r.method == "OPTIONS":
                return route.fulfill(status=204, headers=cors)
            try:
                resp = route.fetch()
            except Exception:
                return route.abort()
            hd = dict(resp.headers)
            hd["access-control-allow-origin"] = "*"
            corps = resp.body()
            if fiction and "/api/mobile/v1/" in r.url and "json" in hd.get("content-type", ""):
                try:
                    cnt[0] = 0
                    corps = json.dumps(rew(json.loads(corps.decode("utf-8"))), ensure_ascii=False).encode("utf-8")
                    hd.pop("content-length", None)
                except Exception:
                    pass
            route.fulfill(status=resp.status, headers=hd, body=corps)

        def images(route):
            u = route.request.url.replace("http://forum.ganho.localhost", self.forum)
            try:
                resp = route.fetch(url=u)
            except Exception:
                return route.abort()
            hd = dict(resp.headers)
            hd["access-control-allow-origin"] = "*"
            route.fulfill(status=resp.status, headers=hd, body=resp.body())

        self.pg.route(re.compile(forum + r"/.*"), api)
        self.pg.route(re.compile(r"http://forum\.ganho\.localhost/.*"), images)

    def ouvrir(self):
        self.pg.goto(URL)
        for _ in range(60):
            if self.pg.query_selector("flt-glass-pane"):
                break
            self.pg.wait_for_timeout(100)
        self.pg.wait_for_timeout(900)

    def semantique(self):
        self.pg.evaluate("()=>{const e=document.querySelector('flt-semantics-placeholder'); if(e) e.click();}")
        self.pg.wait_for_timeout(500)

    def photo(self, nom, attente=500):
        self.pg.wait_for_timeout(attente)
        self.sortie.mkdir(parents=True, exist_ok=True)
        self.pg.screenshot(path=str(self.sortie / f"{nom}{'-nuit' if self.nuit and nom[:2] not in ('01', '02', '14', '17', '18', '19', '20') else ''}.png"))

    def toucher(self, nom, attente=600, exact=False):
        self.pg.get_by_role("button", name=nom, exact=exact).first.click()
        self.pg.wait_for_timeout(attente)

    def saisir(self, x, y, texte):
        self.pg.mouse.click(x, y)
        self.pg.wait_for_timeout(400)
        self.pg.keyboard.type(texte, delay=20)
        self.pg.wait_for_timeout(200)

    def retour(self, attente=800):
        self.pg.go_back()
        self.pg.wait_for_timeout(attente)

    def connecter(self, utilisateur, mot_de_passe):
        self.saisir(180, 236, utilisateur)
        self.saisir(180, 320, mot_de_passe)
        self.toucher("Se connecter", 3500)

    def fermer(self):
        self.b.close()
        self.p.stop()


def compte():
    u, m = os.environ.get("GANHO_TEST_USER"), os.environ.get("GANHO_TEST_PASSWORD")
    if not u or not m:
        sys.exit("Définir GANHO_TEST_USER et GANHO_TEST_PASSWORD (compte de TEST du forum local) dans l'environnement.")
    return u, m


def principal(forum, nuit):
    u, m = compte()
    d = Pilote(forum, nuit=nuit)
    d.ouvrir()
    if not nuit:
        d.photo("01-splash", 0)
    d.pg.wait_for_timeout(4500)
    d.semantique()
    if not nuit:
        d.photo("02-carrousel-1", 200)
        d.toucher("Suivant")
        d.photo("02-carrousel-2", 600)
        d.toucher("Suivant")
        d.toucher("Suivant")
        d.photo("02-carrousel-4", 600)
    d.toucher("Passer", 900)
    d.photo("03-connexion")
    d.connecter(u, m)
    d.photo("04-accueil-fil", 1800)
    d.pg.mouse.click(180, 330)
    d.pg.wait_for_timeout(1500)
    d.photo("05-detail-publication")
    d.retour(700)
    d.toucher("Nouvelle publication : exprimez-vous", 1200)
    d.pg.keyboard.type("Merci pour vos messages, ils me font du bien.", delay=10)
    d.photo("06-publier", 400)
    d.pg.keyboard.press("Escape")          # fermé sans envoi
    d.pg.wait_for_timeout(500)
    d.toucher("Notifications", 1500)
    d.photo("07-notifications")
    d.retour(600)
    d.toucher("Éducation", 2000)
    d.photo("08-education-liste", 800)
    d.toucher("Deepfakes", 2000)
    d.photo("09-education-fiche")
    d.retour(900)
    d.toucher("BD", 2000)
    d.photo("10-bd-liste", 800)
    d.toucher("Quand les messages", 2500)
    d.pg.mouse.wheel(0, 380)
    d.photo("11-bd-lecteur-bulles", 900)
    # NON ÉPROUVÉ dans cette version du script : calques (la capture 11a de sources/ vient d'une session manuelle)
    try:
        d.toucher("Ce qu’on dit", 500)
        d.photo("11a-bd-lecteur-calques", 600)
    except Exception as e:  # noqa: BLE001
        print("11a non refaite :", str(e)[:80])
    d.pg.get_by_role("switch").first.click()
    d.pg.wait_for_timeout(700)
    d.photo("12-bd-pas-a-pas", 600)
    d.retour(900)
    d.toucher("Alerte", 1500)
    d.photo("13-alerte-chat", 600)
    boite = d.pg.get_by_role("button", name="SOS").first.bounding_box()      # maintien : prépare, ne contacte personne
    d.pg.mouse.move(boite["x"] + 20, boite["y"] + 20)
    d.pg.mouse.down()
    d.pg.wait_for_timeout(1100)
    if not nuit:
        d.photo("14-sos-maintien", 0)
    d.pg.wait_for_timeout(1500)
    if not nuit:
        d.photo("14b-sos-pret", 0)
    d.pg.mouse.up()
    d.pg.wait_for_timeout(800)
    d.toucher("Mes alertes", 1500)
    d.photo("15-mes-alertes")
    d.retour(900)
    d.toucher("Profil", 1500)
    d.photo("16-profil-reglages", 600)
    print("erreurs de page :", d.erreurs[:6])
    d.fermer()


def etats(forum):
    u, m = compte()
    cors = {"access-control-allow-origin": "*", "access-control-allow-headers": "*", "access-control-allow-methods": "*"}
    js = {"content-type": "application/json", "access-control-allow-origin": "*"}

    def repondre(code, corps, extra=None):
        def h(route):
            if route.request.method == "OPTIONS":
                return route.fulfill(status=204, headers=cors)
            route.fulfill(status=code, headers={**js, **(extra or {})}, body=json.dumps(corps, ensure_ascii=False))
        return h

    def abandon(route):
        route.abort() if route.request.method != "OPTIONS" else route.fulfill(status=204, headers=cors)

    modes = {
        "17-etat-429": (r".*/api/mobile/v1/auth/login", repondre(429, {"error": "rate_limited", "message": "Trop de demandes. Réessayez dans 15 min.", "retry_after": 900}, {"retry-after": "900"})),
        "18-etat-erreur": (r".*/api/mobile/v1/feed.*", repondre(500, {"error": "server_error", "message": "Une erreur est survenue."})),
        "19-etat-hors-ligne": (r".*/api/mobile/v1/feed.*", abandon),
        "20-etat-vide": (r".*/api/mobile/v1/feed.*", repondre(200, {"data": [], "paging": {"next": None}})),
    }
    for nom, (motif, gestionnaire) in modes.items():
        d = Pilote(forum)
        d.pg.route(re.compile(motif), gestionnaire)       # enregistré après le filtre : prioritaire
        d.ouvrir()
        d.pg.wait_for_timeout(4500)
        d.semantique()
        d.toucher("Passer", 900)
        d.connecter(u, m)
        d.photo(nom, 1500)
        d.fermer()


def verifier():
    from PIL import Image
    ko = 0
    for n in ATTENDUS:
        f = SOURCES / f"{n}.png"
        if not f.is_file():
            print("ABSENT", f.name)
            ko += 1
            continue
        t = Image.open(f).size
        if t != (1080, 1920):
            print("TAILLE", f.name, t)
            ko += 1
    print(f"{len(ATTENDUS) - ko}/{len(ATTENDUS)} captures de référence présentes en 1080x1920")
    return 1 if ko else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--forum", default="http://127.0.0.1:8001", help="URL du forum de TEST (API mobile v1)")
    ap.add_argument("--sans-build", action="store_true")
    ap.add_argument("--etapes", nargs="+", choices=["principal", "nuit", "etats"], default=["principal", "nuit", "etats"])
    ap.add_argument("--verifier", action="store_true")
    a = ap.parse_args()
    if a.verifier:
        return verifier()
    racine = CACHE / "projet" / "build" / "web"
    if not a.sans_build or not racine.is_dir():
        racine = construire(a.forum)
    srv = servir(racine, a.forum)
    try:
        if "principal" in a.etapes:
            principal(a.forum, False)
        if "nuit" in a.etapes:
            principal(a.forum, True)
        if "etats" in a.etapes:
            etats(a.forum)
    finally:
        srv.shutdown()
    return verifier()


if __name__ == "__main__":
    sys.exit(main())
