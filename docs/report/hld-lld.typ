// Rendu HLD/LLD : rapport PoC sans la partie tests (voir plan-de-test.typ) + proposition de rapport mensuel.
// Génération : python3 scripts/rendus-build.py
#import "rendus-commun.typ": *

#garde("HLD / LLD", "Dossier d'architecture", "SOC & Surveillance · Scénario 3", champs-garde,
  "Protection des serveurs contre les attaques applicatives")
#show: rapport.with(titre-court: "HLD / LLD", version: "maquette " + maquette, date: "décembre 2026")

#outline(title: "Table des matières", depth: 2)

#heading(numbering: none)[Correspondance avec la consigne]

Ce dossier décrit l'architecture et les fonctionnalités du SOC. Les tests et leurs résultats font l'objet d'un document séparé, le *Plan de test*.

#figure(caption: [Attendus du livrable HLD/LLD et emplacement de la réponse.], table(
  columns: (1.4fr, 3fr, auto),
  table.header([Attendu], [Où le trouver], [Page]),
  [Rappel des attendus], [@ch-besoins : contexte, sept évènements redoutés, MITRE ATT&CK, besoins, contraintes], [#pg(<ch-besoins>)],
  [], [Matrice de traçabilité des exigences (@tab-tracabilite)], [#pg(<tab-tracabilite>)],
  [Architecture (HLD)], [@ch-strategie : principes, choix techniques, solutions écartées], [#pg(<ch-strategie>)],
  [], [@ch-controles : architecture réalisée, réseaux, flux], [#pg(<ch-controles>)],
  [Conception détaillée (LLD)], [@ch-controles : règles de détection, réponse, isolation, IA], [#pg(<ch-controles>)],
  [], [@ch-exploitation : installation et exploitation], [#pg(<ch-exploitation>)],
  [], [Workflows n8n et extraits de configuration (annexes)], [#pg(<ann-n8n>)],
  [Fonctionnalités], [Détection, blocage, corrélation critique, qualification par l'IA, CTI (@ch-controles)], [#pg(<ch-controles>)],
  [KPI récurrents], [Indicateurs du cours (@tab-kpi), tableau de bord, fréquence et sources (@tab-kpi-recurrents)], [#pg(<ch-suivi>)],
  [Proposition de rapport], [Rapport mensuel au RSSI (@sec-rapport-mensuel)], [#pg(<sec-rapport-mensuel>)],
))

#counter(heading).update(0)
#include "chapitres/01-synthese.typ"
#include "chapitres/02-besoins.typ"
#include "chapitres/03-strategie.typ"
#include "chapitres/04-controles.typ"
#include "rendus/hld-05-indicateurs.typ"
#include "chapitres/06-cadre-legal.typ"
#include "chapitres/07-organisation.typ"
#include "chapitres/08-exploitation.typ"

#counter(heading).update(0)
#set heading(numbering: "A.1", supplement: [Annexe])
#if depot {
  include "rendus/hld-annexe-n8n.typ"
  include "rendus/hld-annexe-config.typ"
} else [
  = Workflows n8n, nœud par nœud <ann-n8n>
  _Essai hors dépôt : annexe non compilée._
  = Extraits de configuration <ann-config>
  _Essai hors dépôt : annexe non compilée._
]
#listes()
