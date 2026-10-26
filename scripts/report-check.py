#!/usr/bin/env python3
"""Contrôle du rapport Typst (docs/report) avant génération.

Bloquant (code 1) :
  - une image ou un fichier JSON cité n'existe pas ;
  - un marqueur de travail reste dans le texte (TODO, FIXME, XXX, « À FAIRE ») ;
  - un chapitre de la grille manque (besoins, stratégie, contrôles, suivi, cadre légal) ;
  - EDR ou CTI absent d'un des quatre premiers critères ;
  - une exigence B1 à B13 n'est pas reprise dans la matrice de traçabilité.
Avertissement (code 0) :
  - nombre suivi d'une unité écrit en dur dans la prose, hors liste blanche : à relier à facts.json ou à une source.
Usage : python3 scripts/report-check.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORT = ROOT / "docs" / "report"
CHAPITRES = sorted((REPORT / "chapitres").glob("*.typ"))  # annexe-config.typ inclus
SOURCES = [REPORT / "rapport-soc-ambassade.typ", *CHAPITRES]

# Valeurs écrites en dur mais sourcées (cibles du cours, paramètres de configuration, mesures datées des docs).
LISTE_BLANCHE = {
    "20 %", "10 %", "15 min", "5 min", "3 min", "10 s", "5 s", "60 s", "49 s", "38 s", "1 min", "1 s",
    "15 minutes", "3 minutes", "2 h", "4 h", "6 h", "6 heures",
    "24 h", "72 heures", "0,5 s", "10 min", "100 %", "31,4 s", "37 s",
    "8 s", "7,6 s",  # valeurs lues sur la capture 116 (passage du 25/10), légende datée
}
MARQUEURS = re.compile(r"\b(TODO|FIXME|XXX)\b|À FAIRE|\[à faire\]")
CHEMIN = re.compile(r'(?:capture|image|json|extrait|read)\(\s*"(/[^"]+)"')
NOMBRE_UNITE = re.compile(r"(?<![\w#.])(\d+(?:[,.]\d+)?)\s?(%|s|min|minutes|h|heures|ms)\b")
CHAPITRES_GRILLE = ["ch-besoins", "ch-strategie", "ch-controles", "ch-suivi", "ch-legal"]


def prose(ligne: str) -> str:
    """Retire commentaires, code Typst (#...) et code brut (`...`) d'une ligne de texte."""
    ligne = ligne.split("//", 1)[0] if not ligne.lstrip().startswith("http") else ligne
    ligne = re.sub(r"`[^`]*`", "", ligne)
    ligne = re.sub(r"#[A-Za-z_][\w.\-]*(\([^)]*\))?", "", ligne)
    return ligne


def main() -> int:
    erreurs, avertissements = [], []
    texte_total = ""
    for f in SOURCES:
        contenu = f.read_text(encoding="utf-8")
        texte_total += contenu
        for n, ligne in enumerate(contenu.splitlines(), 1):
            for chemin in CHEMIN.findall(ligne):
                if not (ROOT / chemin.lstrip("/")).exists():
                    erreurs.append(f"{f.name}:{n} fichier introuvable : {chemin}")
            if not ligne.lstrip().startswith("//") and MARQUEURS.search(ligne):
                erreurs.append(f"{f.name}:{n} marqueur de travail : {ligne.strip()[:80]}")
            if "detail: [" in ligne:  # légende de capture : valeurs lues sur l'image, datées
                continue
            for valeur, unite in NOMBRE_UNITE.findall(prose(ligne)):
                if f"{valeur} {unite}" not in LISTE_BLANCHE:
                    avertissements.append(f"{f.name}:{n} nombre écrit en dur : {valeur} {unite}")

    for label in CHAPITRES_GRILLE:
        if f"<{label}>" not in texte_total:
            erreurs.append(f"chapitre de la grille absent : {label}")

    for nom in ("02-besoins", "03-strategie", "04-controles", "05-suivi"):
        f = REPORT / "chapitres" / f"{nom}.typ"
        contenu = f.read_text(encoding="utf-8") if f.exists() else ""
        for terme in ("EDR", "CTI"):
            if terme not in contenu:
                erreurs.append(f"{nom} : {terme} non traité (exigé par la grille)")

    strategie = (REPORT / "chapitres" / "03-strategie.typ").read_text(encoding="utf-8")
    for i in range(1, 14):
        if f"[B{i}]" not in strategie:
            erreurs.append(f"exigence B{i} absente de la matrice de traçabilité")

    for a in avertissements:
        print("AVERTISSEMENT", a)
    for e in erreurs:
        print("ERREUR", e)
    print(f"report-check : {len(erreurs)} erreur(s), {len(avertissements)} avertissement(s)")
    return 1 if erreurs else 0


if __name__ == "__main__":
    sys.exit(main())
