# 07 — Frise du projet, du 01/10 au 26/10

Image attendue : `docs/diagrams/07-frise-projet.png`
Chapitre : Organisation (parcours)
Sources : sources-parcours.md (tags annotés et dates des commits), facts.json (git.tags, regression.last_green), handoff (note cible rendue le 02/10, dates CSC1)

## Prompt v1
```
=== 1. OBJECTIVE ===
Draw one clean horizontal timeline of a 4-week engineering project, grouped in six phases. It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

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
- A thick dark navy horizontal axis at y 50 %, from x 2 % to x 98 %, with an arrowhead on the right.
- Six phase blocks attached to the axis, alternating above (phases 1, 3, 5: y 8-44 %) and below (phases 2, 4, 6: y 56-92 %), centred at x 9 %, 24 %, 39 %, 54 %, 69 %, 84 % respectively, each about 15 % wide.
- Each block is linked to the axis by a short vertical line ending on a numbered circle sitting on the axis.
- The two future milestones sit at the far right of the axis, x 90-98 %, one just above and one just below the axis, small.
- Legend box at the bottom left, x 2-20 %, y 93-99 %.

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
Six phase blocks, left to right (title / dates / versions / bullet lines):
1. "Socle" / "01/10 – 11/10" / "v0.1.0" / "Proxy, DVWA, Kali, Wazuh" ; "Note cible rendue (02/10)" ; "Premier blocage automatique"
2. "IA et tickets" / "13/10 – 15/10" / "v0.2.0 – v0.3.0" / "Garde-fous de l'IA" ; "Alertes TheHive"
3. "Isolation réelle" / "17/10" / "v0.4.0 – v0.5.0" / "Réseau de quarantaine" ; "Webshell détecté"
4. "Sept évènements couverts" / "21/10 – 23/10" / "v0.6.0 – v0.13.0" / "XSS, injection, malware" ; "DDoS, slowloris"
5. "Industrialisation" / "24/10" / "v0.13.1 – v0.17.0" / "Régression automatique" ; "HTTPS, jetons"
6. "Preuve et mesure" / "24/10 – 26/10" / "v0.18.0 – v0.28.0" / "CTI, banc IA, tableau de bord" ; "Corrélation critique" ; "22 tests verts"
Future milestones on the right end of the axis, in pale grey with dashed outline: "Maquette (01/12)" and "Soutenance (04/12)".
Block colours: phase 1 pale blue, phase 2 pale purple, phase 3 pale orange, phase 4 pale red, phase 5 pale grey, phase 6 pale green. Inside each block: the title in bold, then the dates, then the versions in small grey monospace, then the bullet lines.

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
Phase 1: building blocks. Phase 2: chip with a small spark. Phase 3: padlock on a server. Phase 4: target. Phase 5: gear. Phase 6: bar chart with a check mark. Future milestones: calendar.

=== 6. ARROWS ===
No arrows other than the axis itself. Numbered circles 1 to 6 on the axis, one per phase, in time order from left to right.

=== 7. LEGEND ===
Box titled "Légende", one line: "Version = tag Git annoté".

=== 8. MUST ===
- Every text exactly as written in this prompt, in French, with accents, character by character.
- Every arrowhead exactly on the side given in section 6.
- Each numbered circle appears exactly once.
- One icon per box, all the same size and style.
- Even spacing, aligned boxes, no text touching a line or a border.
- Dates and versions exactly as written, with the dash and spaces.

=== 9. MUST NOT ===
- No title at the top of the image, no subtitle, no caption, no watermark.
- No word "ZONE", no zone numbers, no group name written twice.
- No brand logos, no real product logos, no people or faces (only exception, when asked: a dark hooded hacker silhouette with the face hidden).
- No numbers, IP addresses, ports or durations other than those written in this prompt.
- No invented label, no English text, no spelling mistakes.
- No arrow other than those listed in section 6.
- Do not add months, weekdays or extra dates.
- Do not add any arrow.

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 1 axis, 6 phase blocks, 6 numbered circles, 2 future milestones, 1 legend. If anything differs, fix it before rendering.
```
