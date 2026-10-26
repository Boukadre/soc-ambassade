// Charte du rapport : reprise de la note technique v1 (02/10/2026), améliorée.
// Couleurs relevées sur le PDF de la note v1.

#let navy    = rgb("#0b1f3a")
#let navy2   = rgb("#14325c")
#let navy3   = rgb("#1a4274")
#let accent  = rgb("#1b7fd0")
#let ciel    = rgb("#7cc4f5")
#let cyan    = rgb("#22b8cf")
#let fond    = rgb("#f4f7fb")
#let trait   = rgb("#e5e9f0")
#let encre   = rgb("#1f2937")
#let gris    = rgb("#616e7f")

// Lots de l'organisation (tableau des rôles)
#let c-red   = rgb("#c0392b")
#let c-blue  = rgb("#1b7fd0")
#let c-ia    = rgb("#7b4bb7")

// Encadrés
#let c-mesure = rgb("#1e8e5a")
#let c-limite = rgb("#c77700")

#let police-texte = "Liberation Sans"
#let police-code  = "DejaVu Sans Mono"

// ---------- Encadrés ----------
#let encadre(titre, couleur, corps) = block(
  width: 100%, breakable: false, above: 1em, below: 1em,
  fill: couleur.lighten(92%), stroke: (left: 3pt + couleur), inset: (x: 10pt, y: 8pt), radius: (right: 3pt),
)[
  #text(size: 8pt, weight: "bold", fill: couleur, tracking: 0.08em)[#upper(titre)]
  #v(-0.3em)
  #corps
]
#let mesure(corps)  = encadre("Mesuré", c-mesure, corps)
#let limite(corps)  = encadre("Limite", c-limite, corps)
#let principe(corps) = encadre("Principe", accent, corps)

// ---------- Capture d'écran : légende collée sous l'image ----------
// Titre court (repris dans l'index des figures) + détail (seulement sous l'image).
// chemin : depuis la racine du dépôt (compilation avec --root .), ex. "/docs/screenshots/116-dashboard-overview.png"
#let dans-index = state("dans-index", false)
#let legende(titre, detail) = context {
  if dans-index.get() or detail == none { titre } else [#strong(titre). #detail]
}
// Extrait de configuration lu directement dans le dépôt : le texte affiché est celui du fichier,
// numéroté comme dans le fichier. `contient` vérifie qu'on cite toujours le bon passage.
#let decalage-lignes = state("decalage-lignes", 0)
#let extrait(fichier, de, a, titre, detail: none, lang: none, contient: none) = {
  let lignes = read(fichier).split("\n")
  assert(a <= lignes.len(), message: fichier + " : moins de " + str(a) + " lignes")
  let sel = lignes.slice(de - 1, a)
  // Une ligne longue sans espace déborderait de la page : point de coupure invisible après , ; et "
  let affiche = sel.map(l => if l.len() > 90 { l.replace(",", ",\u{200B}").replace(";", ";\u{200B}") } else { l })
  if contient != none {
    assert(sel.join("\n").contains(contient), message: fichier + " : « " + contient + " » absent des lignes citées")
  }
  figure(kind: raw, supplement: [Extrait],
    caption: legende([#titre (#raw(fichier.trim("/", at: start)), lignes #de à #a)], detail),
    {
      decalage-lignes.update(de - 1)
      raw(affiche.join("\n"), block: true, lang: lang)
      decalage-lignes.update(0)
    })
}

// flottant : la figure peut monter en haut ou descendre en bas de page (ou passer à la suivante)
// pendant que le texte continue ; évite les pages à moitié vides derrière une grande image.
// flottant: bottom : la figure reste en bas de page, jamais au-dessus du titre de sa section.
#let capture(chemin, titre, detail: none, largeur: 100%, flottant: false) = figure(
  image(chemin, width: largeur),
  caption: legende(titre, detail),
  kind: image,
  placement: if flottant == true { auto } else if flottant == false { none } else { flottant },
)

// Badge de lot
#let lot(nom, couleur) = box(
  fill: couleur, inset: (x: 5pt, y: 2pt), radius: 2pt,
  text(fill: white, size: 7.5pt, weight: "bold")[#nom],
)

// ---------- Page de garde ----------
#let garde(titre, sous-titre, sujet, champs, mention) = page(
  margin: 0pt, header: none, footer: none, numbering: none,
)[
  #set text(font: police-texte, lang: "fr")
  #block(width: 100%, height: 60%, fill: navy, clip: true)[
    #place(top + right, dx: 130pt, dy: -90pt, circle(radius: 230pt, fill: navy2))
    #place(top + right, dx: 70pt, dy: -20pt, circle(radius: 150pt, fill: navy3))
    #place(top + right, dx: -10pt, dy: 70pt, circle(radius: 55pt, fill: accent))
    #place(top + left, dx: 56pt, dy: 48pt,
      box(fill: white, inset: 6pt, radius: 4pt, image("/docs/report/assets/logo-efrei.jpg", width: 140pt)))
    #place(top + left, dx: 56pt, dy: 200pt, block(width: 380pt)[
      #text(fill: cyan, size: 9pt, weight: "bold", tracking: 0.25em)[#upper(sujet)]
      #v(10pt)
      #text(fill: white, size: 30pt, weight: "bold")[#titre]
      #v(-14pt)
      #text(fill: ciel, size: 26pt, weight: "bold")[#sous-titre]
      #v(6pt)
      #text(fill: white.darken(10%), size: 11pt)[#mention]
      #v(4pt)
      #line(length: 60pt, stroke: 1pt + white)
    ])
  ]
  #place(top + left, dy: 60%, rect(width: 34%, height: 6pt, fill: cyan, stroke: none))
  #pad(x: 56pt, top: 34pt)[
    #set text(size: 9.5pt)
    #for (k, v) in champs [
      #line(length: 100%, stroke: 0.5pt + trait)
      #grid(columns: (150pt, 1fr), inset: (y: 6pt),
        text(fill: accent, size: 7.5pt, weight: "bold", tracking: 0.08em)[#upper(k)],
        text(fill: navy, weight: "bold")[#v])
    ]
    #line(length: 100%, stroke: 0.5pt + trait)
  ]
  #place(bottom + left, rect(width: 100%, height: 6pt, fill: accent, stroke: none))
]

// ---------- Mise en forme générale ----------
#let rapport(titre-court: "", version: "", date: "", corps) = {
  set document(title: titre-court, author: "Ayoub BOUKADRE")
  set text(font: police-texte, size: 10pt, lang: "fr", region: "FR", fill: encre, hyphenate: true)
  set par(justify: true, leading: 0.62em, spacing: 0.9em)
  set list(indent: 0.6em, marker: text(fill: accent)[▪])
  set enum(indent: 0.6em)

  // Code : même police partout, blocs numérotés sur fond clair, jamais coupés en bas de page s'ils sont courts
  show raw: set text(font: police-code, size: 8.2pt)
  show raw.where(block: false): it => box(fill: fond, inset: (x: 3pt), outset: (y: 2pt), radius: 2pt, it)
  show raw.where(block: true): it => block(
    width: 100%, fill: fond, stroke: (left: 2pt + navy3), inset: 8pt, radius: (right: 3pt),
    breakable: it.lines.len() > 32,
  )[
    #set par(justify: false)
    #grid(columns: (auto, 1fr), column-gutter: 8pt, row-gutter: 0.45em,
      ..it.lines.map(l => (text(fill: gris, size: 7pt)[#context (l.number + decalage-lignes.get())], l)).flatten())
  ]

  // Titres : chaque chapitre commence sur une nouvelle page ; un titre n'est jamais seul en bas de page
  set heading(numbering: "1.1")
  show heading: set block(sticky: true)
  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    v(8pt)
    block(sticky: true, below: 16pt)[
      #grid(columns: (auto, 1fr), column-gutter: 12pt, align: horizon,
        if it.numbering != none {
          box(fill: navy, width: 26pt, height: 26pt, radius: 3pt,
            align(center + horizon, text(fill: white, size: 13pt, weight: "bold")[#counter(heading).display(it.numbering)]))
        },
        text(fill: navy, size: 19pt, weight: "bold")[#it.body])
    ]
  }
  show heading.where(level: 2): it => block(above: 1.4em, below: 0.7em, sticky: true,
    text(fill: navy, size: 12.5pt, weight: "bold")[#if it.numbering != none [#counter(heading).display() #h(4pt)]#it.body])
  show heading.where(level: 3): it => block(above: 1.1em, below: 0.5em, sticky: true,
    text(fill: navy3, size: 10.5pt, weight: "bold")[#it.body])

  // Figures et tableaux : légende sous les images, au-dessus des tableaux ; numérotation par type
  set figure(gap: 6pt)
  show figure: set block(breakable: false, above: 1.2em, below: 1.2em)
  show figure.where(kind: table): set figure.caption(position: top)
  show figure.where(kind: raw): set figure.caption(position: top)
  show figure.where(kind: raw): set block(breakable: true)
  show figure.where(kind: raw): set align(left)
  show figure.where(kind: raw): it => {
    show figure.caption: c => block(sticky: true, below: 6pt, width: 100%, align(left, c))
    it
  }
  show figure.where(kind: table): set block(breakable: true)
  show figure.where(kind: table): it => {
    // la légende (en haut) reste collée à la première ligne du tableau
    show figure.caption: c => block(sticky: true, below: 6pt, c)
    it
  }
  show figure.caption: it => {
    set text(size: 8.5pt, fill: gris)
    set par(justify: false)
    [#text(weight: "bold", fill: navy)[#it.supplement #context it.counter.display(it.numbering)] — #it.body]
  }

  // Tableaux : en-tête navy répété sur chaque page, lignes alternées
  set table(
    stroke: (x, y) => (bottom: 0.5pt + trait),
    fill: (x, y) => if y == 0 { navy } else if calc.even(y) { fond } else { white },
    inset: (x: 6pt, y: 5pt),
    align: left + horizon,
  )
  show table.cell: set text(size: 8.6pt)
  show table.cell.where(y: 0): set text(fill: white, weight: "bold")
  show table.cell: set par(justify: false)

  show outline: it => { dans-index.update(true); it; dans-index.update(false) }
  show link: set text(fill: accent)
  show outline.entry.where(level: 1): set text(weight: "bold", fill: navy)

  // En-tête : chapitre en cours ; pied de page : identification + page n / total
  set page(
    paper: "a4",
    margin: (top: 2.4cm, bottom: 2.2cm, x: 2.2cm),
    header: context {
      let pg = here().page()
      let tous = query(heading.where(level: 1))
      let ici = tous.filter(h => h.location().page() == pg)
      let avant = tous.filter(h => h.location().page() < pg)
      let ch = if ici.len() > 0 { ici.first() } else if avant.len() > 0 { avant.last() } else { none }
      set text(size: 7.5pt, fill: gris)
      grid(columns: (1fr, auto),
        text(fill: navy, weight: "bold", tracking: 0.1em)[SOC & SURVEILLANCE · SCÉNARIO 3],
        if ch != none { ch.body })
      v(-4pt)
      line(length: 100%, stroke: 0.5pt + trait)
    },
    footer: context {
      set text(size: 7.5pt, fill: gris)
      line(length: 100%, stroke: 0.5pt + trait)
      v(-4pt)
      grid(columns: (1fr, auto),
        [EFREI Paris · #titre-court · #version · #date],
        box(fill: navy, inset: (x: 6pt, y: 2pt), radius: 2pt,
          text(fill: white, weight: "bold")[#counter(page).display() / #counter(page).final().first()]))
    },
  )
  corps
}

// Index des figures et des tableaux (placé en annexe, listé dans la table des matières)
#let listes() = {
  show outline.entry: set text(weight: "regular", fill: encre)
  heading(level: 1, numbering: none)[Index des figures]
  outline(title: none, target: figure.where(kind: image))
  heading(level: 1, numbering: none)[Index des tableaux]
  outline(title: none, target: figure.where(kind: table))
  heading(level: 1, numbering: none)[Index des extraits de configuration]
  outline(title: none, target: figure.where(kind: raw))
}
