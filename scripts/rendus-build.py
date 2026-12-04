#!/usr/bin/env python3
"""Rendus HLD/LLD et Plan de test, découpés dans les sources du rapport, sans doublon entre eux.

HLD/LLD     : tout le rapport sauf la partie tests (5.3 à 5.6, annexes A et D) + proposition de rapport mensuel.
Plan de test: la partie tests (5.3 à 5.6, annexe A) + synthèse par évènement redouté.
Les chapitres du rapport ne sont pas modifiés : les fichiers découpés sont générés dans docs/report/rendus/.
Usage (racine du dépôt) : python3 scripts/rendus-build.py   [--sans-compiler]
"""
import pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
R = ROOT / "docs/report"
CH = R / "chapitres"
OUT = R / "rendus"
OUT.mkdir(exist_ok=True)
HEADER = '#import "../lib/charte.typ": *\n#import "../lib/faits.typ": *\n\n'


def lines(name):
    return (CH / name).read_text(encoding="utf-8").split("\n")


def index(ls, exact, name):
    hits = [i for i, l in enumerate(ls) if l.strip() == exact]
    assert len(hits) == 1, f"{name} : « {exact} » trouvé {len(hits)} fois"
    return hits[0]


def write(name, text):
    (OUT / name).write_text(text, encoding="utf-8")
    print("généré", (OUT / name).relative_to(ROOT))


# ---------- Chapitre 5 : indicateurs (HLD) / tests (Plan de test) ----------
suivi = lines("05-suivi.typ")
i_plan = index(suivi, "== Plan et dossier de test", "05-suivi.typ")
i_cti = index(suivi, "== Efficacité de la CTI et de l'EDR", "05-suivi.typ")

PROPOSITION = (R / "rendus-proposition.typ").read_text(encoding="utf-8")
write("hld-05-indicateurs.typ", "\n".join(suivi[:i_plan]) + "\n\n" + PROPOSITION)


def promote(ls):
    out = []
    for l in ls:
        if l.startswith("=== "):
            out.append(l[1:])
        elif l.startswith("== "):
            out.append(l[1:])
        else:
            out.append(l)
    return out

tests = promote(suivi[i_plan:i_cti])
tests[0] = "= Plan et dossier de test <ch-plan>"
i_ia = index(tests, "= Évaluation de l'IA", "partie tests")
tests[i_ia] = "= Évaluation de l'IA <ch-eval-ia>"
write("test-suivi.typ", HEADER + "\n".join(tests) + "\n\n= Efficacité et limites <ch-limites>\n\n" + "\n".join(suivi[i_cti:]))

# ---------- Annexes ----------
ann = lines("annexes.typ")
i_n8n = index(ann, "= Workflows n8n, nœud par nœud <ann-n8n>", "annexes.typ")
i_inc = index(ann, '#include "annexe-config.typ"', "annexes.typ")
i_inv = index(ann, "= Inventaire des preuves <ann-preuves>", "annexes.typ")

# Annexe A (Plan de test) : les captures du chapitre 4 sont dans le dossier HLD/LLD
dossier = ann[:i_n8n]
labels = {"== Brute force": "a-bf", "== Dépôt de fichier frauduleux (webshell)": "a-webshell", "== XSS": "a-xss",
          "== Injection SQL et injection de commande": "a-inj", "== Logiciel malveillant": "a-malware",
          "== Déni de service": "a-dos", "== Slowloris": "a-slow", "== Commande système et corrélation critique": "a-cmd"}
n_lab = 0
for i, l in enumerate(dossier):
    if l.strip() in labels:
        dossier[i] = f"{l.strip()} <{labels[l.strip()]}>"; n_lab += 1
    elif "@fig-" in l:
        l2 = re.sub(r" ?\(@fig-[a-z0-9-]+\)", "", l).rstrip()
        assert "@fig-" not in l2, f"renvoi non traité : {l}"
        dossier[i] = l2.rstrip(".") + ". Captures : dossier HLD/LLD, chapitre « Contrôles de sécurité mis en œuvre »."
assert n_lab == len(labels), "sections de l'annexe A modifiées"
write("test-annexe-dossier.typ", "\n".join(dossier))
write("hld-annexe-n8n.typ", HEADER + "\n".join(ann[i_n8n:i_inc]))

# Annexe C (HLD/LLD) : les captures de test sont dans le Plan de test
cfg = (CH / "annexe-config.typ").read_text(encoding="utf-8")
for old, new in [
    (" (@fig-5xx-test).", ". Capture : Plan de test, annexe A."),
    ("@fig-webshell, @fig-outbound-isolation et @fig-clamav.", "@fig-webshell et @fig-clamav ; connexion sortante : Plan de test, annexe A."),
    (" (@fig-cmdi-thehive).", ". Capture : Plan de test, annexe A."),
    (" (@fig-flood-test).", ". Capture : Plan de test, annexe A."),
]:
    assert cfg.count(old) == 1, f"annexe-config.typ : « {old} » introuvable"
    cfg = cfg.replace(old, new)
write("hld-annexe-config.typ", cfg)

if "--sans-compiler" in sys.argv:
    sys.exit(0)
for src, pdf in [("hld-lld", "HLD-LLD-SOC-ambassade"), ("plan-de-test", "Plan-de-test-SOC-ambassade")]:
    subprocess.run(["typst", "compile", "--root", str(ROOT), "--font-path", str(R / "fonts"),
                    str(R / f"{src}.typ"), str(R / f"{pdf}.pdf")], check=True)
    print("PDF :", (R / f"{pdf}.pdf").relative_to(ROOT))
