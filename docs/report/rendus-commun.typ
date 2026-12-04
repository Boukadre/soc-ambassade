#import "lib/charte.typ": *
#import "lib/faits.typ": *
#let champs-garde = (
  ("Chef de projet", "M. Abdelhak BOULADJERAF"),
  ("Équipe", "M. Hassan TAHA · M. Ayoub BOUKADRE"),
  ("Enseignant", "M. Laurent FRIES"),
  ("Maquette", "Version " + maquette),
  ("Date", "décembre 2026"),
)
// Page où commence l'élément portant ce label
#let pg(l) = context counter(page).at(locate(l)).first()
// Annexes lues dans le dépôt (workflows n8n, configurations) : désactivables pour un essai hors dépôt
#let depot = sys.inputs.at("depot", default: "oui") == "oui"
