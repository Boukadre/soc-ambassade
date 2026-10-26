# 05 — Corrélation critique : détection WAF puis impact système

Image attendue : `docs/diagrams/05-correlation-waf-impact.png`
Chapitre : Contrôles (corrélation)
Sources : docs/adr/0002-correlation-waf-impact-dans-n8n.md, CHANGELOG 0.28.0, facts.json (test waf-impact, écart mesuré dans la légende Typst)

## Prompt v1
```
=== 1. OBJECTIVE ===
Draw one clean diagram explaining the critical correlation rule of the SOC: a web attack detection followed by a system impact on the server within 3 minutes raises the severity to critical. It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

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
- TOP HALF, y 4-46 %: a horizontal time axis at y 30 %, from x 4 % to x 96 %, with an arrowhead on the right and the word "Temps" under its right end.
  - Event A box above the axis at x 6-30 %, y 6-26 %.
  - Event B box above the axis at x 52-78 %, y 6-26 %.
  - A pale yellow bracket under the axis, from the centre of event A to x 84 %, y 33-40 %, labelled under it.
  - Event C box (pale grey, dimmed) above the axis at x 84-98 %, y 6-26 %, outside the bracket.
- BOTTOM HALF, y 52-92 %: four boxes in a row at x 3-23 %, 28-48 %, 53-73 %, 78-98 %.
- A pale yellow note at x 3-73 %, y 94-99 %; the legend box at x 78-98 %, y 93-99 %.

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
Event A (pale blue): "Détection WAF" / "CrowdSec : sonde d'injection".
Event B (pale orange): "Impact système" / "webshell, reverse shell, malware, panne 5xx".
Event C (pale grey, dimmed): "Impact hors fenêtre" / "gravité élevée".
Bracket label: "Fenêtre de 3 minutes".
Bottom boxes, left to right:
1. "n8n mémorise l'heure" / "de la dernière détection WAF" (pale purple).
2. "Fait de corrélation" / "ajouté aux faits envoyés à l'IA" (pale purple).
3. "Garde-fou" / "gravité CRITIQUE, décision inchangée" (pale purple, bolder red border).
4. "Journal et TheHive" / "étiquette correlation:waf-then-impact" (pale green).
Yellow note: "Corrélation temporelle, sans lien d'adresse IP. État en mémoire : perdu si n8n redémarre".

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
Event A: shield with an eye. Event B: server with a warning triangle. Event C: same server icon in light grey. Box 1: clock. Box 2: link (two chain rings). Box 3: shield with an exclamation mark. Box 4: clipboard with a check mark.

=== 6. ARROWS ===
| Circle | From | To | Style | Label |
| 1 | Event A | box 1 | dashed grey, vertical down | no label |
| 2 | Event B | box 2 | thick red, vertical down | "dans la fenêtre" |
| 3 | box 2 | box 3 | thick red | no label |
| 4 | box 3 | box 4 | solid green | no label |
| none | box 1 | box 2 | dashed grey | no label |
Exactly 5 arrows. No arrow from Event C.

=== 7. LEGEND ===
Box titled "Légende": dashed grey line "Mémorisation"; thick red line "Escalade"; green line "Ticket".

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
- No IP address, no rule number, no duration other than "3 minutes" and "3 min".

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 1 time axis, 3 events, 1 bracket, 4 bottom boxes, 5 arrows, 4 numbered circles, 1 yellow note, 1 legend. If anything differs, fix it before rendering.
```
