// Annexes : inventaire complet des preuves (captures), généré depuis facts.json.
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Inventaire des preuves <ann-preuves>

Toutes les captures du dépôt sont listées ici, avec leur emplacement, leur date d'ajout et le message du commit qui les a ajoutées. Celles qui figurent dans le rapport sont citées dans l'index des figures. Le numéro #facts.screenshots.missing_numbers.map(str).join(", ") n'a jamais été attribué ; les suffixes `a`, `b`, `c` marquent plusieurs captures d'une même étape.

#figure(caption: [Inventaire des #facts.screenshots.count captures (`docs/screenshots/`).],
  table(columns: (auto, 1.2fr, auto, 1.6fr),
    table.header[N°][Fichier][Ajout][Commit],
    ..facts.screenshots.files.map(f => {
      let nom = f.file.split("/").last()
      let num = nom.split("-").first()
      ([#num], text(size: 7.5pt)[#raw(nom)], [#f.added.slice(8, 10)/#f.added.slice(5, 7)], text(size: 7.5pt)[#f.commit])
    }).flatten()
  )) <tab-inventaire>
