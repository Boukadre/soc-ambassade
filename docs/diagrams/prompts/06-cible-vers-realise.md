# 06 — De la cible (note du 02/10) au réalisé

Image attendue : `docs/diagrams/06-cible-vers-realise.png`
Chapitre : Contrôles (architecture, écarts)
Sources : Note_technique_SOC_Scenario3_EFREI_v2.pdf (sections 1, 2.3, 3, 4.2, 4.3, 5), claude/analyse-note-technique-v1.md, ADR 0001 et 0002, infra/docker-compose.yml

## Prompt v1
```
=== 1. OBJECTIVE ===
Draw one clean comparison diagram: on the left the target architecture written on 2 October, on the right what was actually built, row by row. It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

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
- Column headers at y 2-9 %: left column x 3-40 %, centre column x 43-57 %, right column x 60-97 %.
- Eight rows of equal height between y 11 % and y 89 % (each row about 9.5 % high, small gap between rows).
- In each row: a pale grey-blue box in the left column, a small rounded badge in the centre column, a pale purple box in the right column.
- Footer line at y 91-95 %, x 3-97 %.
- Legend box at x 78-97 %, y 95-99 % (small, one line).

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
Column headers: left "Cible (note du 02/10)", centre "Évolution", right "Réalisé (version v0.28.0)".
Rows, top to bottom (left box / centre badge / right box):
1. "Pare-feu OPNsense et VLAN" / badge "Adapté" / "Réseaux Docker séparés"
2. "WAF CrowdSec AppSec et règles OWASP CRS" / badge "Adapté" / "CrowdSec : scénarios sur les journaux du proxy"
3. "Sonde réseau Suricata" / badge "Remplacé" / "Scénario de flood et comptage des connexions"
4. "auditd et contrôle d'intégrité" / badge "Adapté" / "Contrôle d'intégrité, commandes planifiées, ClamAV"
5. "IA locale Ollama" / badge "Remplacé" / "Gemini, repli Haiku, faits anonymisés"
6. "Score IA de 0 à 100" / badge "Adapté" / "Gravité et décision dans un catalogue fermé"
7. "Quarantaine par OPNsense" / badge "Remplacé" / "Isolateur et réseau de quarantaine"
8. "Corrélation WAF puis hôte en 3 min" / badge "Conservé" / "Réalisée dans n8n"
Footer line under the table: "Inchangés : reverse proxy, DVWA, Wazuh, n8n, TheHive, ClamAV".
Badge colours: "Adapté" = pale orange with dark orange text; "Remplacé" = pale red with dark red text; "Conservé" = pale green with dark green text.

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
Left boxes: no icon, only a small grey document symbol at the left edge. Right boxes: a small dark navy check mark at the left edge. Badges: no icon.

=== 6. ARROWS ===
Each row has one solid black arrow from the left box, through the badge, to the right box (arrowhead on the right box). Exactly 8 arrows, no numbered circles in this diagram.

=== 7. LEGEND ===
One line: "Badge = nature de l'écart".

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
- No numbered circles.
- No other component than those written.
- Do not swap rows, do not merge rows.

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 3 column headers, 8 left boxes, 8 badges, 8 right boxes, 8 arrows, 1 footer line, 1 legend. If anything differs, fix it before rendering.
```
