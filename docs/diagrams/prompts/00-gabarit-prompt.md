# Gabarit des prompts Nano Banana (validé le 26/10/2026 avec le diagramme 01)

Chaque prompt suit ces 10 sections, dans cet ordre. Les sections 2, 8 et 9 sont communes à tous les diagrammes (seules les listes d'éléments interdits propres au diagramme s'ajoutent en fin de section 9).

1. OBJECTIVE : ce que montre le diagramme, en une phrase ; « draw exactly what is listed ».
2. CANVAS AND STYLE : bloc commun (16:9, fond blanc, vectoriel plat type draw.io, police sans-serif, une icône par boîte, couleurs de zones et de flèches, cercles numérotés).
3. LAYOUT : positions en % du canevas (x depuis la gauche, y depuis le haut) pour chaque zone et chaque boîte ; couloirs vides réservés aux flèches longues.
4. EXACT TEXT : texte de chaque élément, à recopier caractère par caractère.
5. ICONS : une icône imposée par boîte (style trait, bleu nuit), jamais un logo.
6. ARROWS : tableau | cercle | de | vers | style | libellé | trajet | ; nombre exact de flèches ; côté de la pointe précisé.
7. LEGEND : lignes exactes.
8. MUST : texte exact en français, pointes du bon côté, chaque cercle une seule fois, une icône par boîte, alignement.
9. MUST NOT : pas de titre, pas de « ZONE », pas de logo, pas de personne (sauf la silhouette d'attaquant), pas de chiffre hors table, flèches interdites nommées une par une.
10. FINAL CHECK : comptage (zones, groupes, icônes, flèches, cercles, légende).

Leçons des versions 1 à 5 du diagramme 01 :
- un modèle d'image ajoute des titres et des « ZONE n » si on ne les interdit pas ;
- une retouche d'image ne sait pas re-router des lignes : régénérer avec une disposition sans croisement ;
- les flèches longues passent par des couloirs vides réservés ;
- sans liste d'icônes imposée, les icônes disparaissent ;
- le sens des flèches pointillées reste fragile : le préciser aussi dans la légende Typst.
