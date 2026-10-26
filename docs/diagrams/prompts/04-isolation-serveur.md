# 04 — Isolation d'un serveur compromis

Image attendue : `docs/diagrams/04-isolation-serveur.png`
Chapitre : Contrôles (réponse)
Sources : infra/isolator/isolator.sh (ordre garanti, jeton, liste blanche, verrou), infra/docker-compose.yml (socket-proxy : NETWORKS et POST seulement), réseaux relevés le 26/10/2026, docs/known-limitations.md (502 pendant l'isolation, agent aveugle jusqu'à 60 s), docs/measurements.md (restauration sans rechargement du proxy)

## Prompt v1
```
=== 1. OBJECTIVE ===
Draw one clean diagram explaining how the SOC isolates a compromised web server: the command chain at the top, the network state before and after at the bottom. It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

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
- TOP BAND, y 4-34 %: four boxes in a row at x 3-22 %, 28-47 %, 53-72 %, 78-97 %. A pale grey frame named "Réseau d'administration Docker (interne)" surrounds boxes 2 and 3 only, x 26-74 %, y 2-36 %; its name is written at the bottom of the frame.
- BOTTOM LEFT PANEL, x 2-47 %, y 42-92 %, white panel with a thin navy border, header "Avant".
- BOTTOM RIGHT PANEL, x 53-98 %, y 42-92 %, white panel with a thin navy border, header "Après".
- A thick red arrow between the two panels, x 47-53 %, y 62-70 %.
- A pale yellow note at the bottom, x 2-74 %, y 94-99 %; the legend box at x 78-98 %, y 93-99 %.

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
Top band boxes:
1. "SOAR n8n" / "impact système prouvé" (pale purple).
2. "Isolateur" / "jeton, liste blanche : DVWA, verrou" (pale purple).
3. "Proxy de socket Docker" / "réseaux seulement" / small red line: "refusé : conteneurs, exécution, images, volumes" (pale purple).
4. "Moteur Docker" (pale grey).
Panel "Avant": a pale blue zone named "Réseau applicatif" containing "Reverse proxy Nginx", "DVWA" and "Wazuh manager"; below it a small empty pale grey zone with dashed border named "Réseau de quarantaine (sans Internet)" in which only the right half of "Wazuh manager" sits (the manager box straddles both zones).
Panel "Après": the same two zones. "Reverse proxy Nginx" stays in "Réseau applicatif" with a small red tag "502 pour tous les clients". "DVWA" is now inside "Réseau de quarantaine (sans Internet)", greyed, with a padlock. "Wazuh manager" still straddles both zones.
Arrow between panels label: "Isolation".
Yellow note: "Ordre garanti : quarantaine d'abord, retrait du réseau applicatif ensuite. Restauration : opération inverse, sur décision humaine".

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
SOAR n8n: three connected workflow nodes. Isolateur: padlock on a network node. Proxy de socket Docker: filter funnel. Moteur Docker: stack of containers drawn as plain boxes (no whale, no logo). Reverse proxy Nginx: shield with two crossing arrows. DVWA: server rack. Wazuh manager: monitor with a line chart.

=== 6. ARROWS ===
| Circle | From | To | Style | Label | Routing |
| 1 | SOAR n8n | Isolateur | thick red | "Isoler DVWA" | straight right |
| 2 | Isolateur | Proxy de socket Docker | thick red | no label | straight right |
| 3 | Proxy de socket Docker | Moteur Docker | thick red | no label | straight right |
| none | Reverse proxy Nginx | DVWA, in panel "Avant" | solid black | "Trafic" | straight |
| 4 | DVWA | Wazuh manager, in panel "Après" | dashed grey | "Surveillance continue" | inside the quarantine zone |
| 5 | panel "Avant" | panel "Après" | thick red | "Isolation" | straight right |
In panel "Après" there is NO arrow between "Reverse proxy Nginx" and "DVWA": draw a short black line ending with a red cross between them instead.

=== 7. LEGEND ===
Box titled "Légende": solid black line "Trafic"; dashed grey line "Journaux"; thick red line "Commande d'isolation".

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
- No line from the attacker, no attacker icon in this diagram.
- No arrow from the Isolateur to DVWA directly.

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 4 boxes in the top band, 2 panels each with 2 zones and 3 boxes, 6 arrows, 5 numbered circles, 1 red cross, 1 yellow note, 1 legend. If anything differs, fix it before rendering.
```
