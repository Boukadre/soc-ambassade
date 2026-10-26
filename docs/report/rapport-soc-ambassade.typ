// Rapport PoC — SOC pour une ambassade, scénario 3 (protection applicative des serveurs).
// Génération : ./scripts/report-build.sh
#import "lib/charte.typ": *
#import "lib/faits.typ": *

#let version-rapport = "brouillon"
#let date-rapport = "novembre 2026"

#garde("SOC & Surveillance", "Scénario 3", "Rapport PoC",
  (
    ("Chef de projet", "M. Abdelhak BOULADJERAF"),
    ("Équipe", "M. Hassan TAHA · M. Ayoub BOUKADRE"),
    ("Enseignant", "M. Laurent FRIES"),
    ("Maquette", "Version " + maquette),
    ("Date / version", date-rapport + " · " + version-rapport),
  ),
  "Protection des serveurs contre les attaques applicatives")

#show: rapport.with(titre-court: "Rapport PoC", version: "maquette " + maquette, date: date-rapport)

#outline(title: "Table des matières", depth: 2)

#include "chapitres/02-besoins.typ"

// ---------- Annexes ----------
#counter(heading).update(0)
#set heading(numbering: "A.1")
#listes()
