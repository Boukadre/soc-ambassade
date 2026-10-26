# 02 — Chaîne détection puis réponse (3 cas)

Image attendue : `docs/diagrams/02-chaine-reponse.png`
Chapitre : « Contrôles de sécurité mis en œuvre » (réponse et playbook).
Sources : `dashboard/paths.json` (trajets par scénario), `infra/wazuh/active-response-n8n.sh`, ADR 0002, CHANGELOG 0.23 (TTL 15 min) et 0.27 (gravité sur impact prouvé), `docs/known-limitations.md` (corrélation upload 180 s, CTI sans IP).

## Table de données
| Cas | Scénarios | Détection | Blocage | Triage | Isolation |
|---|---|---|---|---|---|
| Attaque web ou DoS | bruteforce, xss, sqli, cmdi, flood, slowloris | CrowdSec (xss, sqli, cmdi, flood) ou Wazuh (100101, 100205) | oui, immédiat, TTL 15 min | oui | non |
| Impact, source connue | webshell (100200), malware (100203), dos-5xx (100204) | Wazuh | oui si l'IP est retrouvée (fenêtre 180 s ou remote_addr) | oui, gravité ≥ high | oui (imposée par la règle) |
| Impact, sans source | outbound (100201) | Wazuh | non (aucune IP) | oui, gravité ≥ high | oui |
Corrélation : détection CrowdSec puis impact < 3 min → gravité critique (ADR 0002).
Délais mesurés (dans la légende Typst, depuis facts.json) : `resp_s` par scénario.

## Prompt v1
```
=== 1. OBJECTIVE ===
Draw one clean process diagram showing how the SOC answers an attack, as a grid of 3 rows (types of attack) and 5 columns (steps of the response). It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

=== 2. CANVAS AND STYLE (shared by every diagram of this series) ===
- 16:9 landscape, pure white background, high resolution, crisp and perfectly readable text.
- Flat vector style, like a professional draw.io enterprise diagram. No shadows, no gradients, no 3D, no textures.
- Sans-serif font (Helvetica-like). Headers in bold dark navy blue. Box labels in dark grey, bold for the main name.
- Rounded rectangles with thin borders and soft pastel fills.
- EVERY box contains one simple flat line icon in dark navy blue, placed above its label, all icons the same size and the same line thickness (icon list in section 5).
- Colours: pale red = attacker, pale blue = detection, pale orange = web server, pale purple = SOC tools and AI, pale grey = inactive step, pale green = ticket.
- Arrow colours: solid black = traffic; dashed grey = logs and visibility; thick red = alert and automatic response; dashed purple = AI; solid green = ticket.
- Small numbered circles (dark navy blue, white number) mark the steps.

=== 3. LAYOUT (positions in % of the canvas: x from left, y from top) ===
- ROW HEADERS, x 1-15 %: three pale red rounded boxes, one per row (text in section 4).
- COLUMN HEADERS, y 2-10 %: five column titles centred above x 17-30 %, 34-47 %, 51-64 %, 68-81 %, 85-98 %, each preceded by its numbered circle 1 to 5.
- ROW 1: y 13-33 %. ROW 2: y 37-57 %. ROW 3: y 73-91 %. Thin light grey horizontal separators between rows.
- In each row, one box per column, same size, aligned on the column centres.
- A pale yellow note sits in the empty gap between row 2 and row 3, centred under column 3: x 47-68 %, y 59-71 % (text in section 4).
- LEGEND: a single horizontal strip at the bottom, y 93-99 %, x 17-98 %.

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
Column titles: 1 "Détection" ; 2 "Blocage immédiat" ; 3 "Qualification IA" ; 4 "Confinement" ; 5 "Ticket".
Row headers:
- Row 1: "Attaque web ou déni de service" with a second line in small grey: "Brute force · XSS · Injection · Flood · Slowloris".
- Row 2: "Impact système, source connue" with a second line: "Webshell · Malware · Panne 5xx".
- Row 3: "Impact système, sans source" with a second line: "Connexion sortante (reverse shell)".
Row 1 boxes:
- col 1 (pale blue): "CrowdSec ou Wazuh" / "règle ou scénario".
- col 2 (pale purple): "n8n bloque l'IP" / "au proxy, 15 min".
- col 3 (pale purple): "Triage IA" / "CTI, faits anonymisés, garde-fous".
- col 4 (pale grey, dimmed): "Pas d'isolation" / "aucun impact".
- col 5 (pale green): "Alerte TheHive".
Row 2 boxes:
- col 1 (pale blue): "Wazuh" / "fichier, antivirus, erreurs 5xx".
- col 2 (pale purple): "n8n bloque l'IP" / "si la source est retrouvée".
- col 3 (pale purple): "Triage IA" / "gravité au moins élevée".
- col 4 (pale orange): "Isolation de DVWA" / "réseau de quarantaine".
- col 5 (pale green): "Alerte TheHive".
Row 3 boxes:
- col 1 (pale blue): "Wazuh" / "connexion sortante".
- col 2 (pale grey, dimmed): "Pas de blocage" / "aucune IP".
- col 3 (pale purple): "Triage IA" / "gravité au moins élevée".
- col 4 (pale orange): "Isolation de DVWA" / "réseau de quarantaine".
- col 5 (pale green): "Alerte TheHive".
Yellow note: "Corrélation : détection WAF puis impact en moins de 3 min = CRITIQUE".

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
Detection boxes: radar. Blocking boxes: circle with a diagonal bar (forbidden sign). Triage IA boxes: chip with a small spark. Isolation boxes: padlock on a server. Ticket boxes: clipboard with a check mark. Dimmed grey boxes: same icon as their column, in light grey. Row headers: no icon.

=== 6. ARROWS (exactly 12 arrows, no others) ===
In each row, thick red arrows go left to right, arrowhead on the right box:
| Row | From | To | Style |
| 1 | col 1 | col 2 | thick red |
| 1 | col 2 | col 3 | thick red |
| 1 | col 3 | col 5 | solid green, passing straight over the dimmed col 4 box without touching its text |
| 2 | col 1 | col 2 | thick red |
| 2 | col 2 | col 3 | thick red |
| 2 | col 3 | col 4 | thick red |
| 2 | col 4 | col 5 | solid green |
| 3 | col 1 | col 3 | thick red, passing straight over the dimmed col 2 box without touching its text |
| 3 | col 3 | col 4 | thick red |
| 3 | col 4 | col 5 | solid green |
| 2 and 3 | yellow note | Triage IA of row 2 (straight up) and Triage IA of row 3 (straight down) | two short vertical dashed purple arrows, arrowhead on the Triage IA box |
No labels on the arrows.

=== 7. LEGEND (horizontal strip titled "Légende") ===
thick red line "Alerte et réponse"; green line "Ticket"; dashed purple line "Corrélation"; pale grey box "Étape sans objet".

=== 8. MUST ===
- Every text exactly as written in sections 4 and 7, in French, with accents.
- Every arrowhead on the right-hand box of its pair.
- The numbered circles 1 to 5 appear exactly once each, in the column headers only.
- One icon per box, all the same size and style.
- Even spacing, boxes aligned in a strict grid, no text touching a line or a border.

=== 9. MUST NOT ===
- No title at the top of the image, no subtitle, no caption, no watermark.
- No word "ZONE", no row or column numbers other than the circles 1 to 5.
- No brand logos, no real product logos, no people or faces.
- No numbers, IP addresses, ports or durations other than "15 min", "5xx" and "3 min" written in section 4.
- No arrow going backwards, no arrow between rows except the two from the yellow note.
- No invented label, no English text, no spelling mistakes.

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 3 row headers, 5 column titles with circles 1 to 5, 15 boxes with icons (3 of them dimmed grey), 1 yellow note, 10 red or green arrows inside the rows, 2 dashed purple arrows from the note, 1 legend strip. If anything differs, fix it before rendering.
```
