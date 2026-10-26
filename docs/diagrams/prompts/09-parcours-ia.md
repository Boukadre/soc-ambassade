# 09 — L'aventure de l'IA, de l'essai local à la corrélation

Image attendue : `docs/diagrams/09-parcours-ia.png`
Chapitre : Contrôles (IA) ou Suivi et évaluation
Sources : sources-parcours.md (commits du 08/10 au 26/10), facts.json (ai.gemini, ai.haiku), docs/ai-ab-evaluation.md, docs/ai-haiku-ab-tables.md, docs/ai-triage.md

## Prompt v1
```
=== 1. OBJECTIVE ===
Draw one clean staircase diagram telling how the AI part of a SOC evolved in seven steps. It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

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
- Seven step blocks rising like a staircase from bottom-left to top-right, all with their bottom at y 92 %:
  - block 1: x 2-14 %, top at y 80 %
  - block 2: x 15.5-27.5 %, top at y 70 %
  - block 3: x 29-41 %, top at y 60 %
  - block 4: x 42.5-54.5 %, top at y 50 %
  - block 5: x 56-68 %, top at y 40 %
  - block 6: x 69.5-81.5 %, top at y 30 %
  - block 7: x 83-95 %, top at y 20 %
- The text of each step sits on top of its block, inside a rounded label box.
- A pale yellow note at the top left, x 2-40 %, y 4-14 %.
- Legend box at the top right, x 78-98 %, y 4-14 %.

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
Seven steps from bottom-left to top-right (title / date / description):
1. "IA locale" / "08/10" / "phi4-mini et modèle 8B écartés"
2. "Gemini 3.8 Flash" / "08/10" / "Faits anonymisés, sortie JSON stricte"
3. "Garde-fous" / "09/10" / "Règles déterministes, plafond de 30 appels par heure"
4. "Tickets et CTI" / "14/10 – 24/10" / "Alerte TheHive enrichie, réputation de l'IP"
5. "Preuve de la valeur" / "24/10" / "Règles seules 13/16 · IA brute 15/16 · Production 16/16"
6. "Repli Haiku 5.5" / "25/10" / "Si Gemini échoue ; banc : 15/16"
7. "Corrélation critique" / "26/10" / "WAF puis impact en moins de 3 min"
Step 1 is pale grey and dimmed (abandoned); steps 2 to 7 are pale purple, step 5 with a bolder border.
Yellow note: "16 cas, un passage par cas : aucune conclusion statistique".

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
Step 1: computer chip crossed out. Step 2: cloud with a small spark. Step 3: shield with a check mark. Step 4: clipboard with a globe. Step 5: bar chart. Step 6: two clouds with a curved arrow between them. Step 7: two chain rings.

=== 6. ARROWS ===
One thin dashed purple arrow running up along the staircase from step 1 to step 7, arrowhead at step 7. Numbered circles 1 to 7 at the front corner of each block.

=== 7. LEGEND ===
Box titled "Légende": pale grey block "Abandonné"; pale purple block "En production".

=== 8. MUST ===
- Every text exactly as written in this prompt, in French, with accents, character by character.
- Every arrowhead exactly on the side given in section 6.
- Each numbered circle appears exactly once.
- One icon per box, all the same size and style.
- Even spacing, aligned boxes, no text touching a line or a border.
- Fractions exactly "13/16", "15/16", "16/16" and "15/16", never rounded or converted to percentages.

=== 9. MUST NOT ===
- No title at the top of the image, no subtitle, no caption, no watermark.
- No word "ZONE", no zone numbers, no group name written twice.
- No brand logos, no real product logos, no people or faces (only exception, when asked: a dark hooded hacker silhouette with the face hidden).
- No numbers, IP addresses, ports or durations other than those written in this prompt.
- No invented label, no English text, no spelling mistakes.
- No arrow other than those listed in section 6.
- No percentages.
- No arrow other than the dashed purple one.

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 7 blocks, 7 icons, 7 numbered circles, 1 dashed purple arrow, 1 yellow note, 1 legend. If anything differs, fix it before rendering.
```
