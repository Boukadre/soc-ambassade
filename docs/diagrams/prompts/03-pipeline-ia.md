# 03 — Pipeline de triage IA dans n8n

Image attendue : `docs/diagrams/03-pipeline-ia.png`
Chapitre : Contrôles (IA)
Sources : response/n8n/soc-ai-triage.json (noms des nœuds et connexions), docs/ai-triage.md (garde-fous), CHANGELOG 0.23, 0.27, 0.28, ADR 0002

## Prompt v1
```
=== 1. OBJECTIVE ===
Draw one clean process diagram of the AI triage workflow of a SOC, from the incoming alert to the ticket, in two rows of five boxes. It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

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
- ROW 1, y 10-40 %: five boxes of equal size at x 2-18 %, 22-38 %, 42-58 %, 62-78 %, 82-98 %.
- An EMPTY horizontal corridor at y 42-50 %: no box, no frame, only the connecting arrow passes through it.
- ROW 2, y 52-82 %: five boxes of equal size at the same x positions as row 1.
- A pale yellow note at the bottom, x 22-78 %, y 86-97 %.
- The legend box at the bottom right, x 82-98 %, y 86-99 %.

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
Row 1, left to right:
1. "Alerte reçue" / "Wazuh ou CrowdSec, après blocage" (pale blue).
2. "Normaliser" / "faits numérotés, doublons écartés, corrélation WAF < 3 min" (pale purple).
3. "Enrichir (CTI)" / "réputation de l'IP" (pale purple).
4. "Anonymiser" / "IP remplacées avant envoi" (pale purple).
5. "Plafond" / "30 appels par heure" (pale purple).
Row 2, left to right:
6. "Modèle externe" / "Gemini 3.8 Flash ; si échec : Haiku 5.5" / "gravité, résumé, 3 étapes, décision" (pale purple, cloud icon).
7. "Garde-fous déterministes" with five short lines: "Schéma JSON strict", "Isolation seulement sur preuve", "Pas de faux positif sans inventaire", "Impact prouvé : gravité élevée", "WAF puis impact : critique" (pale purple, bolder border).
8. "Décision" with four short lines: "Bloquer l'IP", "Escalader à un analyste", "Classer en faux positif", "Isoler le serveur" (pale orange).
9. "Journal des décisions" / "traçabilité" (pale grey).
10. "Alerte TheHive" / "observable IP, technique MITRE" (pale green).
Yellow note: "L'IA propose, les garde-fous décident : aucune action lourde sans preuve d'une règle".

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
1: bell. 2: list with check marks. 3: globe with a magnifier. 4: mask. 5: gauge. 6: cloud with a small spark. 7: shield with a check mark. 8: road sign with arrows. 9: notebook. 10: clipboard with a check mark.

=== 6. ARROWS ===
Exactly 9 arrows, all with the arrowhead on the next box. Numbered circles 1 to 9, one per arrow.
| Circle | From | To | Style | Routing |
| 1 | box 1 | box 2 | solid black | straight right |
| 2 | box 2 | box 3 | solid black | straight right |
| 3 | box 3 | box 4 | solid black | straight right |
| 4 | box 4 | box 5 | solid black | straight right |
| 5 | box 5 | box 6 | dashed purple | down from the bottom of box 5 into the empty corridor, left along the corridor, down onto the top of box 6 |
| 6 | box 6 | box 7 | dashed purple | straight right |
| 7 | box 7 | box 8 | thick red | straight right |
| 8 | box 8 | box 9 | solid black | straight right |
| 9 | box 9 | box 10 | solid green | straight right |
No labels on the arrows.

=== 7. LEGEND ===
Box titled "Légende", four lines: solid black line "Étape"; dashed purple line "IA"; thick red line "Décision appliquée"; green line "Ticket".

=== 8. MUST ===
- Every text exactly as written in this prompt, in French, with accents, character by character.
- Every arrowhead exactly on the side given in section 6.
- Each numbered circle appears exactly once.
- One icon per box, all the same size and style.
- Even spacing, aligned boxes, no text touching a line or a border.

=== 9. MUST NOT ===
- No title at the top of the image, no subtitle, no caption, no watermark.
- No word "ZONE", no zone numbers, no group name written twice.
- No brand logos, no real product logos, no people or faces (only exception, when asked: a dark hooded hacker silhouette with the face hidden).
- No numbers, IP addresses, ports or durations other than those written in this prompt.
- No invented label, no English text, no spelling mistakes.
- No arrow other than those listed in section 6.
- No arrow going back to the left except inside the corridor of arrow 5.
- No arrow skipping a box.

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 10 boxes with icons, 9 arrows, 9 numbered circles, 1 yellow note, 1 legend. If anything differs, fix it before rendering.
```
