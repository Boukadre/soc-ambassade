# 01 — Architecture d'ensemble (réalisée)

Image attendue : `docs/diagrams/01-architecture-ensemble.png`
Chapitre : « Contrôles de sécurité mis en œuvre » (architecture réalisée).
Sources : `infra/docker-compose.yml`, `infra/wazuh/docker-compose.yml`, `infra/thehive/docker-compose.yml`, réseaux relevés le 26/10/2026 (`sources-diagrammes.md`), `dashboard/paths.json`, ADR 0001 et 0002.

## Ce que le diagramme montre / omet
- Montre : les 4 réseaux utiles, les composants, le chemin d'une attaque, la détection, la décision, les deux réponses.
- Omet volontairement : Cassandra et Elasticsearch de TheHive, le proxy de socket Docker (détail du diagramme « Isolation »), Ollama (profil d'évaluation, non utilisé en production), les ports et les délais (dans la légende Typst).
- Point à ne pas trahir : CrowdSec n'est PAS sur le chemin du trafic (il lit les journaux du proxy, ADR 0001) ; la corrélation des 3 minutes est faite dans n8n, pas dans Wazuh (ADR 0002) ; l'IA est externe (Gemini, repli Haiku), pas locale.

## Table de données
| Élément | Réseau / zone | Source |
|---|---|---|
| Kali (attaquant) | soc-edge-net | compose |
| Proxy nginx (TLS, journaux JSON, API de blocage, agent Wazuh) | soc-edge-net + soc-app-net | compose, CHANGELOG 0.16 |
| DVWA (agent Wazuh : FIM, commandes, scan ClamAV) | soc-app-net | compose, agent.conf |
| ClamAV | soc-app-net | compose |
| CrowdSec (scénarios sur journaux, CTI locale) | soc-app-net | compose, ADR 0001, CHANGELOG 0.18 |
| Wazuh manager / indexer / dashboard | soc-app-net (+ quarantaine pour le manager) | compose Wazuh |
| n8n (blocage IP, triage IA, corrélation 3 min) | soc-app-net | workflows, ADR 0002 |
| TheHive | soc-app-net + thehive-net | compose TheHive |
| Isolateur | soc-app-net + soc-docker-api-net | compose |
| Réseau de quarantaine (interne, sans Internet) | soc-quarantine-net | relevé des réseaux |
| IA externe : Gemini 3.8 Flash, repli Haiku 5.5 | Internet | handoff §7 |
| Console SOC (tableau de bord, lecture seule) | hôte | dashboard/ |

| Flèche | De → vers | Mécanisme | Style |
|---|---|---|---|
| 1 | Kali → Proxy | requêtes HTTP / HTTPS | noir plein |
| 2 | Proxy → DVWA | trafic relayé | noir plein |
| 3 | Proxy → CrowdSec | journaux JSON | gris pointillé |
| 3 | Proxy et DVWA → Wazuh | journaux, fichiers, commandes (agents) | gris pointillé |
| 4 | CrowdSec → n8n ; Wazuh → n8n | notification ; Active Response (webhooks à jeton) | rouge épais |
| 5 | n8n ↔ CrowdSec | réputation de l'IP (CTI) | gris pointillé |
| 6 | n8n ↔ IA externe | faits anonymisés / décision JSON | violet pointillé |
| 7 | n8n → Proxy | blocage de l'IP (expire après 15 min) | rouge épais |
| 8 | n8n → Isolateur → DVWA vers quarantaine | isolation si impact système prouvé | rouge épais |
| 9 | n8n → TheHive | alerte enrichie | vert |

## Prompt (v1)
Voir le bloc ci-dessous ; le bloc STYLE est celui de `00-charte-graphique.md`.

```
Create a cybersecurity architecture diagram.

STYLE (identical for every diagram of this series): clean professional cybersecurity diagram, flat vector style like a draw.io enterprise network diagram, 16:9 landscape, pure white background, high resolution, crisp and perfectly readable text. Sans-serif font (Helvetica-like), titles in bold dark navy blue, labels in dark grey. Rounded rectangles with thin borders and soft pastel fills, simple flat line icons in dark navy blue, consistent icon size, generous spacing, aligned boxes, no overlapping text, no shadows, no gradients, no 3D. Zone colours: pale red for the attacker, pale blue for entry and network, pale orange for the web server, pale purple for the SOC tools and AI, pale grey for responses, pale green for tickets and results. Arrows: solid black = traffic, dashed grey = logs and visibility, thick red = alert and automatic response, green = ticket. Each main step marked by a small numbered circle in dark navy blue. Small legend box at the bottom right. All text in French, exactly as written in this prompt, no spelling mistakes, no extra words. NO brand logos, NO people or faces, NO decorative elements, NO numbers other than the step numbers and those written in this prompt.

TITLE at the top: "SOC Ambassade - Projet 3 : architecture réalisée"

LAYOUT, from left to right:

ZONE 1 (far left, pale red), label "RÉSEAU D'ENTRÉE":
- laptop icon, box "Kali (attaquant)"
- under it, small grey text: "Brute force · Upload · XSS · Injection · Malware · DDoS · Slowloris"

ZONE 2 (on the border between zone 1 and zone 3, pale blue), box "Reverse proxy Nginx", with three short lines inside: "Déchiffrement HTTPS", "Journaux JSON", "Liste de blocage".

ZONE 3 (large centre zone, pale blue outline), label "RÉSEAU APPLICATIF". It contains two groups:
- Group "SERVEUR WEB" (pale orange): box "DVWA (application vulnérable)" with a small attached box "Agent Wazuh : fichiers, commandes, antivirus"; next to it a small box "ClamAV".
- Group "OUTILS DU SOC" (pale purple), boxes aligned in a column:
  "WAF CrowdSec (détection seule, lit les journaux)",
  "SIEM Wazuh (manager, indexer, dashboard)",
  "SOAR n8n" with a small highlighted note inside: "Corrélation : WAF puis commande système < 3 min = CRITIQUE",
  "TheHive (tickets d'incident)",
  "Isolateur".

ZONE 4 (bottom right, pale grey with a dashed border), label "RÉSEAU DE QUARANTAINE (sans Internet)": a greyed-out server icon labelled "DVWA isolé".

ZONE 5 (top right, outside every zone, cloud icon, pale purple), label "IA externe : Gemini, repli Haiku".

ARROWS:
1. Kali -> Reverse proxy, solid black, label "Requêtes HTTP / HTTPS".
2. Reverse proxy -> DVWA, solid black, label "Trafic relayé".
3. Reverse proxy -> WAF CrowdSec, dashed grey, label "Journaux". Reverse proxy -> SIEM Wazuh and Agent Wazuh -> SIEM Wazuh, dashed grey, label "Journaux et événements".
4. WAF CrowdSec -> SOAR n8n and SIEM Wazuh -> SOAR n8n, thick red, label "Alerte (webhook)".
5. SOAR n8n <-> WAF CrowdSec, dashed grey, label "Réputation IP (CTI)".
6. SOAR n8n <-> IA externe, dashed purple, labels "Faits anonymisés" (going) and "Décision" (return).
7. SOAR n8n -> Reverse proxy, thick red, label "Blocage de l'IP".
8. SOAR n8n -> Isolateur -> DVWA isolé, thick red, label "Isolation si impact système".
9. SOAR n8n -> TheHive, green, label "Alerte enrichie".

LEGEND (bottom right box, title "Légende"): "Trafic" (solid black), "Journaux" (dashed grey), "Alerte et réponse" (thick red), "IA" (dashed purple), "Ticket" (green).
```


## Contrôle de l'image v1 (26/10/2026, `docs/diagrams/01-architecture-ensemble-v1.png`)
- Titre affiché en haut : retiré (décision : pas de titre, la légende Typst suffit).
- Mots « ZONE 1 » à « ZONE 4 » ajoutés par le modèle ; « OUTILS DU SOC » écrit deux fois.
- Flèche rouge WAF -> SIEM étiquetée « Alerte (webhook) » : faux (la copie vers Wazuh est une visibilité, et elle est retirée de ce diagramme).
- Flèche rouge TheHive -> Isolateur : faux (c'est n8n qui appelle l'isolateur).
- Cercle 5 dessiné deux fois ; cercle 8 relie n8n directement à « DVWA isolé » sans passer par l'isolateur.
- Proxy dans une colonne séparée au lieu d'être à cheval entre les deux réseaux.
- Conservé : style, couleurs, légende, libellés exacts. Ajout demandé : silhouette d'attaquant à capuche.

## Prompt v2
```
STYLE (identical for every diagram of this series): clean professional cybersecurity diagram, flat vector style like a draw.io enterprise network diagram, 16:9 landscape, pure white background, high resolution, crisp and perfectly readable text. Sans-serif font (Helvetica-like), titles in bold dark navy blue, labels in dark grey. Rounded rectangles with thin borders and soft pastel fills, simple flat line icons in dark navy blue, consistent icon size, generous spacing, aligned boxes, no overlapping text, no shadows, no gradients, no 3D. Zone colours: pale red for the attacker, pale blue for entry and network, pale orange for the web server, pale purple for the SOC tools and AI, pale grey for responses, pale green for tickets and results. Arrows: solid black = traffic, dashed grey = logs and visibility, thick red = alert and automatic response, green = ticket. Each main step marked by a small numbered circle in dark navy blue. Small legend box at the bottom right. Write zone names only as given, never the word "ZONE" nor zone numbers. All text in French, exactly as written in this prompt, no spelling mistakes, no extra words. NO title at the top of the image, NO brand logos, NO people or faces (only exception: the attacker is shown as a dark hooded hacker silhouette in front of a laptop, face hidden in shadow), NO decorative elements, NO numbers other than the step numbers and those written in this prompt.

LAYOUT: a 16:9 canvas divided into three vertical bands, left to right.

LEFT BAND (narrow, pale red zone named "Réseau d'entrée"):
- Centre: a dark hooded hacker silhouette in front of a laptop, face hidden. Below it, a box "Kali (attaquant)".
- Under the box, small grey text on two lines: "Brute force · Upload · XSS · Injection" / "Malware · DDoS · Slowloris".

PROXY: one box "Reverse proxy Nginx" placed exactly ON the border between the left band and the centre band (half in each), with three short lines inside: "Déchiffrement HTTPS", "Journaux JSON", "Liste de blocage".

CENTRE BAND (wide, pale blue zone named "Réseau applicatif"), containing two groups side by side:
- Left group, pale orange, named "Serveur web":
  - box "DVWA (application vulnérable)" with a server icon; a small attached box inside its lower edge: "Agent Wazuh";
  - below it, a box "ClamAV (antivirus)".
- Right group, pale purple, named "Outils du SOC", arranged as a 2-column grid:
  - left column, top: "WAF CrowdSec (détection seule)"; left column, bottom: "SIEM Wazuh";
  - right column, top (largest box, slightly bolder border): "SOAR n8n", with a small yellow highlighted note inside: "Corrélation : WAF puis commande système < 3 min = CRITIQUE";
  - right column, middle: "TheHive (tickets)";
  - right column, bottom: "Isolateur".

RIGHT BAND (outside the centre zone), stacked top to bottom:
- top: a pale purple cloud icon with the label "IA externe : Gemini, repli Haiku";
- middle: a pale grey zone with a dashed border named "Réseau de quarantaine (sans Internet)", containing a greyed-out server icon labelled "DVWA isolé";
- bottom: the legend box.

ARROWS: draw exactly these arrows and no others. Each numbered circle appears exactly once, placed on its arrow.
1. Kali (attaquant) -> Reverse proxy Nginx: solid black, label "Requêtes HTTP / HTTPS".
2. Reverse proxy Nginx -> DVWA: solid black, label "Trafic relayé".
3. Two dashed grey arrows sharing circle 3: Reverse proxy Nginx -> WAF CrowdSec, and Agent Wazuh -> SIEM Wazuh; one single label "Journaux".
4. Two thick red arrows sharing circle 4: WAF CrowdSec -> SOAR n8n, and SIEM Wazuh -> SOAR n8n; one single label "Alerte".
5. SOAR n8n -> WAF CrowdSec: dashed grey, label "Réputation IP (CTI)".
6. Two-way dashed purple arrow between SOAR n8n and the cloud: label "Faits anonymisés / décision".
7. SOAR n8n -> Reverse proxy Nginx: thick red, routed along the bottom of the centre band, label "Blocage de l'IP".
8. SOAR n8n -> Isolateur -> DVWA isolé: thick red, label "Isolation si impact système".
9. SOAR n8n -> TheHive: green, label "Ticket enrichi".
There is NO arrow between WAF CrowdSec and SIEM Wazuh, and NO arrow from TheHive to Isolateur.

LEGEND (box titled "Légende"): "Trafic" (solid black line), "Journaux" (dashed grey line), "Alerte et réponse" (thick red line), "IA" (dashed purple line), "Ticket" (green line).
```

## Contrôle de l'image v2 (26/10/2026)
- Conforme : absence de titre, noms de zones, silhouette, tous les libellés, flèches 1, 2, 6, 9, légende.
- Défauts : flèche rouge « Alerte » WAF -> SIEM (interdite) ; flèche pointillée Agent Wazuh (DVWA) -> SIEM absente ; flèche n8n -> Isolateur absente ; la ligne rouge « Blocage de l'IP » part de l'isolateur au lieu de n8n ; cercle 5 posé sur la flèche rouge au lieu de la flèche CTI.
- Correction : retouche de l'image v2 (prompt d'édition v3 ci-dessous) plutôt qu'une régénération complète.

## Prompt v3 (édition de l'image v2)
```
Edit this diagram. Keep the style, layout, colours, icons, legend and every existing label exactly as they are. Make only these 5 changes:

1. Delete the thick red arrow labelled "Alerte" that goes from "WAF CrowdSec" down to "SIEM Wazuh", and delete its label "Alerte". Keep both boxes.
2. Add a dashed grey arrow from the small box "Agent Wazuh" (inside DVWA) to "SIEM Wazuh", without any label.
3. Add a thick red arrow from "SOAR n8n" to "Isolateur", routed down the right side of the "Outils du SOC" group, next to "TheHive" without touching it.
4. Re-route the thick red line labelled "Blocage de l'IP": it must start from the bottom-right corner of "SOAR n8n" (not from "Isolateur"), run down the far right of the "Outils du SOC" group as a separate parallel line, then along the bottom of the "Réseau applicatif" zone, and end with an arrowhead on "Reverse proxy Nginx". The "Isolateur" box must only have one outgoing red arrow: the existing arrow 8 to "DVWA isolé".
5. Move the numbered circle "5" onto the dashed grey arrow labelled "Réputation IP (CTI)". Keep the circle "4" next to the red arrows going into "SOAR n8n".

Do not add any other arrow, text, number or icon.
```


## Contrôle de l'image v3 (retouche)
- Seule la correction 1 a été appliquée (flèche WAF -> SIEM supprimée). Les corrections 2 à 5 n'ont pas été faites : la retouche ne sait pas re-router des lignes.
- Décision : régénération complète (v4) avec une disposition qui évite les croisements : blocage par le haut de la zone, isolateur directement sous n8n, TheHive dans la colonne de gauche.

## Prompt v4
```
STYLE (identical for every diagram of this series): clean professional cybersecurity diagram, flat vector style like a draw.io enterprise network diagram, 16:9 landscape, pure white background, high resolution, crisp and perfectly readable text. Sans-serif font (Helvetica-like), titles in bold dark navy blue, labels in dark grey. Rounded rectangles with thin borders and soft pastel fills, simple flat line icons in dark navy blue, consistent icon size, generous spacing, aligned boxes, no overlapping text, no shadows, no gradients, no 3D. Zone colours: pale red for the attacker, pale blue for entry and network, pale orange for the web server, pale purple for the SOC tools and AI, pale grey for responses, pale green for tickets and results. Arrows: solid black = traffic, dashed grey = logs and visibility, thick red = alert and automatic response, green = ticket. Each main step marked by a small numbered circle in dark navy blue. Small legend box at the bottom right. Write zone names only as given, never the word "ZONE" nor zone numbers. All text in French, exactly as written in this prompt, no spelling mistakes, no extra words. NO title at the top of the image, NO brand logos, NO people or faces (only exception: the attacker is shown as a dark hooded hacker silhouette in front of a laptop, face hidden in shadow), NO decorative elements, NO numbers other than the step numbers and those written in this prompt.

LAYOUT: a 16:9 canvas divided into three vertical bands, left to right.

LEFT BAND (narrow, pale red zone named "Réseau d'entrée"):
- a dark hooded hacker silhouette in front of a laptop, face hidden; below it a box "Kali (attaquant)";
- under the box, small grey text on two lines: "Brute force · Upload · XSS · Injection" / "Malware · DDoS · Slowloris".

CENTRE BAND (wide, pale blue zone named "Réseau applicatif"). Its name sits at the top centre, with an empty horizontal corridor just below it, kept free for arrow 7.
- Far left of the centre band, on its left border: box "Reverse proxy Nginx" with three short lines inside: "Déchiffrement HTTPS", "Journaux JSON", "Liste de blocage".
- Middle: pale orange group named "Serveur web": box "DVWA (application vulnérable)" with a server icon and a small attached box "Agent Wazuh" on its right edge; below it, box "ClamAV (antivirus)".
- Right: pale purple group named "Outils du SOC", a grid of two columns:
  - left column, top to bottom: "WAF CrowdSec (détection seule)", "SIEM Wazuh", "TheHive (tickets)". "SIEM Wazuh" is at the same height as "Agent Wazuh".
  - right column: "SOAR n8n" (largest box, top, bolder border) with a small yellow highlighted note inside: "Corrélation : WAF puis commande système < 3 min = CRITIQUE"; directly below it, "Isolateur".

RIGHT BAND (outside the centre zone), top to bottom: a pale purple cloud labelled "IA externe : Gemini, repli Haiku"; a pale grey zone with dashed border named "Réseau de quarantaine (sans Internet)" containing a greyed-out server icon labelled "DVWA isolé"; the legend box.

ARROWS: draw exactly these arrows and no others. Each numbered circle appears exactly once, on its own arrow.
1. "Kali (attaquant)" -> "Reverse proxy Nginx": solid black, label "Requêtes HTTP / HTTPS".
2. "Reverse proxy Nginx" -> "DVWA": solid black, label "Trafic relayé".
3. Two dashed grey arrows sharing circle 3 and the single label "Journaux": "Reverse proxy Nginx" -> "WAF CrowdSec", and "Agent Wazuh" -> "SIEM Wazuh" (short straight horizontal line).
4. Two thick red arrows sharing circle 4 and the single label "Alerte": "WAF CrowdSec" -> "SOAR n8n", and "SIEM Wazuh" -> "SOAR n8n".
5. "SOAR n8n" -> "WAF CrowdSec": dashed grey, drawn above the red arrow, circle 5, label "Réputation IP (CTI)".
6. Two-way dashed purple arrow between "SOAR n8n" and the cloud: circle 6, label "Faits anonymisés / décision".
7. Thick red arrow from the TOP edge of "SOAR n8n", going up into the empty corridor under the zone name, running left along the top of the "Réseau applicatif" zone, then down onto the top of "Reverse proxy Nginx". Circle 7, label "Blocage de l'IP".
8. Thick red arrow from the bottom edge of "SOAR n8n" straight down to "Isolateur", then a thick red arrow from "Isolateur" right to "DVWA isolé". Circle 8, label "Isolation si impact système".
9. Green arrow from "SOAR n8n" down-left to "TheHive (tickets)": circle 9, label "Ticket enrichi".
No arrow between "WAF CrowdSec" and "SIEM Wazuh". No arrow from "TheHive" to "Isolateur". "Isolateur" has exactly one incoming arrow (from "SOAR n8n") and one outgoing arrow (to "DVWA isolé").

LEGEND (box titled "Légende"): "Trafic" (solid black line), "Journaux" (dashed grey line), "Alerte et réponse" (thick red line), "IA" (dashed purple line), "Ticket" (green line).
```


## Contrôle de l'image v4
- Conforme : flèches 1, 2, 4 à 9 et leur sens ; flèche Agent Wazuh -> SIEM ; aucune flèche interdite ; libellés exacts ; silhouette.
- Défauts : pointe de la flèche « Journaux » côté proxy au lieu de CrowdSec ; couloir dessiné comme une boîte grise ; la plupart des icônes ont disparu (rendu moins visuel que la v2).
- Décision : prompt v5 structuré (positions, texte exact, icônes, table des flèches, obligations, interdictions, contrôle final).

## Prompt v5
```
=== 1. OBJECTIVE ===
Draw one clean architecture diagram of a small security operations centre (SOC) protecting a web server. It must be accurate: every box, label and arrow below is a fact. Draw exactly what is listed, nothing more, nothing less.

=== 2. CANVAS AND STYLE (shared by every diagram of this series) ===
- 16:9 landscape, pure white background, high resolution, crisp and perfectly readable text.
- Flat vector style, like a professional draw.io enterprise network diagram. No shadows, no gradients, no 3D, no textures.
- Sans-serif font (Helvetica-like). Zone names in bold dark navy blue. Box labels in dark grey, bold for the main name.
- Rounded rectangles with thin borders and soft pastel fills.
- EVERY box contains one simple flat line icon in dark navy blue, placed above its label, all icons the same size and the same line thickness (icon list in section 5).
- Zone colours: pale red = attacker, pale blue = network, pale orange = web server, pale purple = SOC tools and AI, pale grey = quarantine, pale green = ticket.
- Arrow colours: solid black = traffic; dashed grey = logs and visibility; thick red = alert and automatic response; dashed purple = AI; solid green = ticket.
- Small numbered circles (dark navy blue, white number) mark the steps.

=== 3. LAYOUT (positions in % of the canvas: x from left, y from top) ===
- LEFT BAND, x 1-17 %, full height, pale red zone named "Réseau d'entrée".
- CENTRE BAND, x 19-83 %, full height, pale blue zone named "Réseau applicatif". Its name is at the top centre. Below the name, y 8-18 %, leave an EMPTY horizontal corridor: no box, no frame, only arrow 7 passes through it.
  - Box "Reverse proxy Nginx": x 20-30 %, y 25-80 %, on the left edge of the centre band.
  - Pale orange group named "Serveur web": x 33-50 %, y 20-88 %. Inside: box "DVWA" at y 25-55 %, box "ClamAV" at y 62-82 %.
  - Pale purple group named "Outils du SOC": x 53-82 %, y 20-92 %. Two columns inside:
    - left column (x 55-66 %): "WAF CrowdSec" at y 25-40 %, "SIEM Wazuh" at y 45-60 %, "TheHive" at y 68-86 %;
    - right column (x 69-81 %): "SOAR n8n" at y 22-55 % (largest box, bolder border), "Isolateur" at y 65-80 %.
- RIGHT BAND, x 85-99 %, outside the centre band, stacked: the cloud "IA externe" at y 6-28 %; the quarantine zone at y 34-68 %; the legend box at y 72-97 %.

=== 4. EXACT TEXT OF EACH ELEMENT (copy character by character) ===
- Left band: icon of a dark hooded hacker silhouette in front of a laptop, face hidden in shadow; below it a box "Kali (attaquant)"; below the box, small grey text on two lines: "Brute force · Upload · XSS · Injection" and "Malware · DDoS · Slowloris".
- "Reverse proxy Nginx", with three short lines inside: "Déchiffrement HTTPS", "Journaux JSON", "Liste de blocage".
- "DVWA" with the line "(application vulnérable)", and a small attached box on its right edge: "Agent Wazuh".
- "ClamAV" with the line "(antivirus)".
- "WAF CrowdSec" with the line "(détection seule)".
- "SIEM Wazuh".
- "TheHive" with the line "(tickets)" (pale green box).
- "SOAR n8n", containing a small pale yellow note: "Corrélation : WAF puis commande système < 3 min = CRITIQUE".
- "Isolateur".
- Cloud: "IA externe : Gemini, repli Haiku".
- Quarantine zone (pale grey, dashed border) named "Réseau de quarantaine (sans Internet)", containing a greyed-out server icon with the label "DVWA isolé".

=== 5. ICONS (one per box, flat line style, dark navy blue) ===
Proxy: shield with two crossing arrows. DVWA: server rack. Agent Wazuh: small eye. ClamAV: bug inside a shield. WAF CrowdSec: shield with an eye. SIEM Wazuh: monitor with a line chart. SOAR n8n: three connected workflow nodes. TheHive: clipboard with a check mark. Isolateur: padlock on a network node. IA externe: cloud with a small spark. DVWA isolé: greyed server with a padlock.

=== 6. ARROWS (exactly 11 arrow lines, no others) ===
| Circle | From | To | Style | Label | Routing |
| 1 | Kali (attaquant) | Reverse proxy Nginx | solid black | "Requêtes HTTP / HTTPS" | straight horizontal |
| 2 | Reverse proxy Nginx | DVWA | solid black | "Trafic relayé" | straight horizontal |
| 3 | Reverse proxy Nginx | WAF CrowdSec | dashed grey, arrowhead on WAF CrowdSec | "Journaux" | horizontal, passing above DVWA |
| 3 (same circle) | Agent Wazuh | SIEM Wazuh | dashed grey, arrowhead on SIEM Wazuh | no label | short straight horizontal |
| 4 | WAF CrowdSec | SOAR n8n | thick red | "Alerte" | straight horizontal |
| 4 (same circle) | SIEM Wazuh | SOAR n8n | thick red | no label | straight horizontal |
| 5 | SOAR n8n | WAF CrowdSec | dashed grey, arrowhead on WAF CrowdSec | "Réputation IP (CTI)" | parallel line just above the red arrow |
| 6 | SOAR n8n | IA externe | dashed purple, arrowheads on both ends | "Faits anonymisés / décision" | straight |
| 7 | SOAR n8n | Reverse proxy Nginx | thick red | "Blocage de l'IP" | up from the top of SOAR n8n, left through the empty corridor, down onto the top of the proxy |
| 8 | SOAR n8n | Isolateur, then Isolateur to DVWA isolé | thick red | "Isolation si impact système" | straight down, then straight right |
| 9 | SOAR n8n | TheHive | solid green | "Ticket enrichi" | diagonal down-left |

=== 7. LEGEND (box titled "Légende", five lines) ===
solid black line "Trafic"; dashed grey line "Journaux"; thick red line "Alerte et réponse"; dashed purple line "IA"; green line "Ticket".

=== 8. MUST ===
- Every text exactly as written in sections 4, 6 and 7, in French, with accents.
- Every arrowhead exactly on the side given in section 6.
- Each numbered circle 1 to 9 appears exactly once, sitting on its arrow.
- One icon per box, all the same size and style.
- Even spacing, aligned boxes, no text touching a line or a border.

=== 9. MUST NOT ===
- No title at the top of the image, no subtitle, no caption, no watermark.
- No word "ZONE", no zone numbers, no group name written twice.
- No arrow between "WAF CrowdSec" and "SIEM Wazuh"; no arrow from "TheHive" to "Isolateur"; no arrow other than the 11 listed.
- No box or frame drawn around the empty corridor.
- No brand logos, no real product logos, no people or faces except the hooded attacker silhouette.
- No numbers, IP addresses, ports or durations other than the circles 1 to 9 and the "3 min" of the note.
- No invented label, no English text, no spelling mistakes.

=== 10. FINAL CHECK BEFORE RENDERING ===
Count: 3 zones (Réseau d'entrée, Réseau applicatif, Réseau de quarantaine), 2 coloured groups inside Réseau applicatif (Serveur web, Outils du SOC), 11 icons from section 5 plus the hooded attacker, 11 arrow lines, 9 numbered circles, 1 legend. If anything differs, fix it before rendering.
```

## Contrôle de l'image v5 — VALIDÉE (26/10/2026) → `docs/diagrams/01-architecture-ensemble.png`
- Conforme : zones, groupes, icônes, libellés, flèches 2, 4, 6, 7, 8, 9, flèche Agent Wazuh -> SIEM, aucune flèche interdite.
- Défauts mineurs acceptés par l'utilisateur : pointe de la flèche « Journaux » côté proxy (le sens réel est proxy -> CrowdSec, précisé dans la légende Typst) ; libellés « Alerte » et « Réputation IP (CTI) » rapprochés des cercles 4 et 5.
