# 08 — Six incidents : symptôme, cause, correction, preuve

Image attendue : `docs/diagrams/08-incidents-resolus.png`
Chapitre : Organisation (méthode et retour d'expérience)
Sources : CHANGELOG (0.13.0, 0.15.0, 0.17.0, 0.26.0, 0.28.0), docs/known-limitations.md, docs/ai-triage.md, ADR 0002, captures 49 à 54, 109, 112

## Prompt v1
```
=== 1. OBJECTIVE ===
Draw one clean grid of six incident cards from an engineering project, each showing a symptom, its cause, the fix and the proof. It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

=== 2. CANVAS AND STYLE (shared by every diagram of this series) ===
- 16:9 landscape, pure white background, high resolution, crisp and perfectly readable text.
- Flat vector style, like a professional draw.io enterprise diagram. No shadows, no gradients, no 3D, no textures.
- Sans-serif font (Helvetica-like). Zone names and headers in bold dark navy blue. Box labels in dark grey, bold for the main name.
- Rounded rectangles with thin borders and soft pastel fills.
- EVERY box contains one simple flat line icon in dark navy blue, placed above or left of its label, all icons the same size and the same line thickness (icon list in section 5).
- Colours: pale red = attacker, pale blue = network and detection, pale orange = web server, pale purple = SOC tools and AI, pale grey = quarantine or inactive step, pale green = ticket and success, pale yellow = note.
- Arrow colours: solid black = traffic or sequence; dashed grey = logs and visibility; thick red = alert and automatic response; dashed purple = AI; solid green = ticket or success.
- Small numbered circles (dark navy blue, white number) mark the steps.

=== 3. LAYOUT (positions in % of the canvas: x from left, y from top) ===
- A 3 x 2 grid of six cards of equal size: row 1 at y 4-46 %, row 2 at y 52-94 %; columns at x 2-32 %, 35-65 %, 68-98 %.
- Cards 1, 2, 3 in row 1 from left to right; cards 4, 5, 6 in row 2 from left to right.
- Inside each card: header bar (top 18 % of the card), then the four lines with generous line spacing.
- Legend strip at the bottom, y 95-99 %, x 2-98 %.

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
Six cards. Each card: a dark navy header bar with the card title in white bold and the date in small white text on the right; then four labelled lines, each starting with a small bold coloured word: "Symptôme" (red), "Cause" (orange), "Correction" (blue), "Preuve" (green).
Card 1: title "IA locale écartée", date "08/10"; Symptôme "Attaques classées en faux positif, réponses vides"; Cause "Modèles locaux trop faibles ou trop lents"; Correction "Modèle externe, sortie JSON stricte, garde-fous"; Preuve "Banc de 16 cas : production conforme".
Card 2: title "Injection SQL encodée", date "14/10 → 24/10"; Symptôme "Espaces encodés en « + » : aucune alerte"; Cause "Motifs écrits seulement avec %20"; Correction "Double décodage et expression régulière"; Preuve "Test des évasions : IP bloquée".
Card 3: title "Webhook sans authentification", date "24/10"; Symptôme "Un appel sans jeton faisait bloquer une IP"; Cause "Webhooks ouverts sur le réseau interne"; Correction "Jeton obligatoire sur chaque appel"; Preuve "Test : 403 sans jeton".
Card 4: title "Slowloris non coupé", date "23/10"; Symptôme "Connexions lentes encore ouvertes après le blocage"; Cause "Le refus s'applique après les en-têtes"; Correction "Délai de réception des en-têtes limité à 10 s"; Preuve "Connexions sous le seuil, test vert".
Card 5: title "Alertes TheHive perdues", date "25/10"; Symptôme "20 tests verts sur 21, aucune alerte créée"; Cause "Clé d'API TheHive périmée"; Correction "Clé renouvelée"; Preuve "Test du délai de notification à chaque régression".
Card 6: title "Corrélation incomplète", date "26/10"; Symptôme "14 tests unitaires verts, test complet rouge"; Cause "Impacts sans IP marqués « force » exclus"; Correction "Impacts « force » pris en compte"; Preuve "Test de bout en bout vert".
Card bodies are white with a thin pale grey border.

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
One small icon in each header bar, left of the title, in white line style: card 1 chip, card 2 magnifier over a database, card 3 key, card 4 hourglass, card 5 ticket with a warning sign, card 6 two chain rings.

=== 6. ARROWS ===
No arrows. A numbered circle 1 to 6 at the top-left corner of each card, in card order.

=== 7. LEGEND ===
One line: red "Symptôme", orange "Cause", blue "Correction", green "Preuve".

=== 8. MUST ===
- Every text exactly as written in this prompt, in French, with accents, character by character.
- Every arrowhead exactly on the side given in section 6.
- Each numbered circle appears exactly once.
- One icon per box, all the same size and style.
- Even spacing, aligned boxes, no text touching a line or a border.
- Keep the four lines in the order Symptôme, Cause, Correction, Preuve in every card.

=== 9. MUST NOT ===
- No title at the top of the image, no subtitle, no caption, no watermark.
- No word "ZONE", no zone numbers, no group name written twice.
- No brand logos, no real product logos, no people or faces (only exception, when asked: a dark hooded hacker silhouette with the face hidden).
- No numbers, IP addresses, ports or durations other than those written in this prompt.
- No invented label, no English text, no spelling mistakes.
- No arrow other than those listed in section 6.
- No arrows.
- No extra line, no extra card, no emoji.

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 6 cards, 6 header icons, 24 labelled lines, 6 numbered circles, 1 legend strip. If anything differs, fix it before rendering.
```
