// Annexes : dossier de preuves par évènement redouté, workflows n8n, inventaire des captures.
// Sources : facts.json (verdicts du dernier passage), en-têtes des scripts de test (sources-rapport.md),
// response/n8n/*.json (nœuds et connexions), captures citées (contenu relu sur l'image).
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

// ---------------------------------------------------------------------------
= Dossier de preuves par évènement redouté <ann-dossier>

Cette annexe est le dossier de test demandé par le cours : pour chaque évènement redouté, elle donne le test qui le rejoue, sa procédure, le résultat du dernier passage de régression (#run.run) et les preuves visuelles. Les captures datent du jour où chaque scénario a été mis au point ; leurs délais peuvent différer de ceux du dernier passage, qui font foi.

#let resultat(ids) = figure(
  caption: [Résultat du dernier passage (#ids.join(", ")).],
  table(columns: (auto, auto, auto, 1fr),
    table.header[Test][MITRE][Statut][Verdict],
    ..ids.map(id => { let r = test(id); (
      [#raw(r.id)], [#r.mitre.replace(",", ", ")],
      text(fill: if r.status == "PASS" { c-mesure } else { c-red }, weight: "bold")[#r.status],
      [#r.verdict.replace("PASS : ", "").replace("PASS ", "")]) }).flatten()))

#let fiche(objet, script, procedure) = {
  show table.cell.where(y: 0): set text(fill: encre, weight: "regular")
  table(columns: (auto, 1fr), stroke: none,
  fill: (x, y) => if x == 0 { fond } else { white },
  align: left + top,
  [*Ce qui est prouvé*], objet,
  [*Script*], raw(script),
  [*Procédure*], procedure)
}

== Brute force

#fiche([Une rafale de tentatives de connexion est détectée et l'adresse est bloquée.], "tests/attacks/01b-bruteforce.sh",
  [Rafale de requêtes POST vers `/login.php`, espacées de 0,5 s (40 au plus), depuis le conteneur de l'attaquant ; le test mesure le nombre de tentatives avant le refus 403. Lancé depuis l'hôte.])
#resultat(("bruteforce",))
Preuves : corrélation par la règle 100101 (@fig-bf-correlation) et chaîne de blocage complète (@fig-blocage).

== Dépôt de fichier frauduleux (webshell)

#fiche([Le dépôt d'un fichier PHP est détecté sur le serveur ; l'adresse de l'uploadeur est retrouvée et bloquée ; le serveur est isolé.], "tests/attacks/07-upload-webshell-correlation.sh",
  [Requête de dépôt vue par le proxy (règle 100102), puis création d'un fichier PHP dans le répertoire de dépôt (règle 100200). Le test vérifie le blocage et la présence du serveur dans la quarantaine, puis restaure. Le fichier est créé directement sur le serveur par le test : le dépôt authentifié via DVWA n'est pas rejoué.])
#resultat(("webshell",))
Preuves : détection, isolation et restauration (@fig-webshell) ; adresse de l'uploadeur retrouvée par corrélation (@fig-correlation-upload).

#pagebreak(weak: true)
== XSS

#fiche([Plusieurs charges XSS distinctes depuis une même adresse sont détectées et l'adresse est bloquée.], "tests/attacks/02b-xss-probing.sh",
  [Six charges XSS distinctes envoyées en parallèle depuis le conteneur de l'attaquant (le scénario du hub exige cinq charges distinctes et se vide d'un évènement par seconde).])
#resultat(("xss",))

#capture("/docs/screenshots/88-test-xss-probing-pass.png",
  [Test XSS depuis l'attaquant (21/10/2026)],
  detail: [Six charges distinctes (`<script>alert(1)</script>`, `<img src=x onerror=alert(1)>`, `<svg onload=alert(1)>`, etc.) envoyées vers `/vulnerabilities/xss_r/` ; verdict : adresse bloquée par le proxy (403).], largeur: 75%) <fig-xss-test>

#limite[Un XSS envoyé lentement (moins d'une charge distincte par seconde) n'atteint pas le seuil du scénario et n'est pas détecté.]

== Injection SQL et injection de commande

#fiche([Les injections, y compris encodées pour contourner la détection, sont détectées et l'adresse est bloquée, en HTTP comme en HTTPS.], "tests/attacks/03c-sqli-probing.sh, 03d-sqli-https.sh, 03b-cmdi-probing.sh",
  [Variantes d'évasion SQL (espaces en `+` ou `%2B`, commentaires, double encodage) en HTTP puis en HTTPS ; charges d'injection de commande (séparateur shell suivi d'une commande système). Détection seulement : aucune commande n'est exécutée sur le serveur.])
#resultat(("sqli", "sqli-https", "cmdi"))

#capture("/docs/screenshots/89-thehive-cmdi-ip-bloquee.png",
  [Alerte TheHive d'une injection de commande (21/10/2026)],
  detail: [Titre « IP bloquée - crowdsec/soc/http-cmdi-probing - 172.19.0.3 », gravité MEDIUM, étiquettes `block:blocked`, `decision:block_ip`, `mitre:T1190`. Le résumé cite les faits : quatre évènements, requêtes vers `/vulnerabilities/exec/` contenant des injections de commandes, aucun impact système prouvé.], largeur: 85%) <fig-cmdi-thehive>

Preuve complémentaire : évasions d'encodage détectées (@fig-sqli-evasion).

#pagebreak(weak: true)
== Logiciel malveillant

#fiche([Un fichier malveillant déposé sur le serveur est reconnu par signature ; l'adresse de l'uploadeur est bloquée et le serveur isolé.], "tests/attacks/08-upload-malware-eicar.sh",
  [Requête de dépôt vue par le proxy, puis dépôt du fichier de test EICAR (assemblé à l'exécution) dans le répertoire de dépôt ; le scan planifié (toutes les 5 s) le soumet à ClamAV.])
#resultat(("malware",))

#capture("/docs/screenshots/100-malware-terminal-pass.png",
  [Test du logiciel malveillant, deux passages (22/10/2026)],
  detail: [Dépôt vu par le proxy puis fichier EICAR créé (uploadeur attendu `172.19.0.3`) ; verdict : malware détecté, adresse bloquée et DVWA isolé en 8 s, deux fois de suite.], largeur: 80%) <fig-malware-test>

Preuves complémentaires : alertes Wazuh 100203 (@fig-clamav) et alerte TheHive (@fig-thehive-malware).

#limite[Le fichier n'est ni supprimé ni mis en quarantaine automatiquement : l'éradication reste manuelle.]

== Déni de service

#fiche([Une inondation de requêtes depuis une adresse est bloquée ; si le service se dégrade (erreurs serveur), le serveur est isolé.], "tests/attacks/04b-ddos-flood.sh, 04c-ddos-impact-5xx.sh",
  [Inondation bornée (300 requêtes, 10 en parallèle) après un contrôle de trafic normal ; puis panne simulée (serveur web arrêté dans DVWA) pendant que l'attaquant envoie ses requêtes, et restauration.])
#resultat(("flood", "dos-5xx"))

#capture("/docs/screenshots/103-ddos-flood-terminal-pass.png",
  [Test d'inondation HTTP (22/10/2026)],
  detail: [Trafic normal sans blocage, puis inondation de 300 requêtes ; verdict : inondation détectée (`soc/http-flood`), adresse bloquée (403) en 4 s.], largeur: 60%) <fig-flood-test>

#capture("/docs/screenshots/105-ddos-impact-terminal-pass.png",
  [Test de dégradation de service (22/10/2026)],
  detail: [Serveur web arrêté (panne simulée) : les requêtes de l'attaquant reçoivent six fois 502 puis 403 ; verdict : dégradation détectée, adresse bloquée et DVWA isolé en 12 s.]) <fig-5xx-test>

#limite[Lors de l'inondation, environ 300 requêtes passent avant le blocage : la détection est réactive. Une inondation distribuée (nombreuses adresses sous le seuil) n'est pas testée.]

#pagebreak(weak: true)
== Slowloris

#fiche([Des connexions lentes et nombreuses depuis une adresse sont détectées ; l'adresse est bloquée et les connexions coupées.], "tests/attacks/05b-slowloris.sh",
  [200 connexions lentes ouvertes depuis l'attaquant ; le test vérifie le refus 403 sur une nouvelle requête, puis la baisse du nombre de connexions sous le seuil.])
#resultat(("slowloris",))

#capture("/docs/screenshots/107-slowloris-terminal-pass.png",
  [Test slowloris (23/10/2026)],
  detail: [200 connexions depuis `172.19.0.3` ; nouvelle requête refusée (403) ; verdict : slowloris détecté (100205), adresse bloquée en 4 s, connexions sous le seuil après 12 s.], largeur: 75%) <fig-slowloris-test>

#limite[Le refus 403 ne coupe pas les connexions déjà ouvertes : c'est le délai de lecture des en-têtes (10 s) qui les ferme. Un attaquant qui reste sous le seuil de 30 connexions n'est pas vu.]

== Commande système et corrélation critique

#fiche([Une connexion sortante inattendue du serveur entraîne son isolation ; si elle suit une détection du WAF de moins de trois minutes, l'alerte devient critique.], "tests/attacks/06-outbound-tcp-isolation.sh, 09-waf-impact-correlation.sh",
  [Le serveur ouvre une connexion vers l'attaquant (port 4444), détectée par le relevé des connexions toutes les 5 s ; pour la corrélation, une injection de commande est d'abord détectée par CrowdSec, puis la connexion est ouverte.])
#resultat(("outbound", "waf-impact"))

#capture("/docs/screenshots/92-isolation-dvwa-quarantaine.png",
  [Isolation après une connexion sortante (21/10/2026)],
  detail: [L'isolateur connecte DVWA à `soc-quarantine-net` puis le retire de `soc-app-net` ; DVWA n'est plus attaché qu'à la quarantaine et le proxy renvoie 502.], largeur: 80%) <fig-outbound-isolation>

Preuve complémentaire : corrélation critique dans le fil d'incidents (@fig-correlation-dashboard).

// ---------------------------------------------------------------------------
= Workflows n8n, nœud par nœud <ann-n8n>

Les deux tableaux sont générés à partir des fichiers exportés du dépôt (`response/n8n/*.json`) : ils listent chaque nœud, son type et les nœuds qui le suivent. Le rôle de chaque nœud est décrit d'après son code.

#let types = (
  "n8n-nodes-base.webhook": "Webhook", "n8n-nodes-base.code": "Code (JavaScript)",
  "n8n-nodes-base.httpRequest": "Requête HTTP", "n8n-nodes-base.if": "Condition", "n8n-nodes-base.switch": "Aiguillage",
)
#let roles = (
  "Webhook Wazuh": [Reçoit l'alerte envoyée par la réponse active de Wazuh (jeton exigé)],
  "Webhook CrowdSec": [Reçoit la notification HTTP de CrowdSec (jeton exigé)],
  "Normaliser Wazuh": [Extrait l'adresse, la règle et le niveau],
  "Normaliser CrowdSec": [Extrait l'adresse et le scénario de la première alerte],
  "Bloquer IP": [Appelle l'API de blocage du proxy (jeton)],
  "Résultat blocage": [Lit le résultat réel du blocage (code HTTP, statut)],
  "Triage IA": [Transmet l'alerte et le résultat du blocage au workflow de triage],
  "Webhook ai-triage": [Point d'entrée du triage (jeton exigé)],
  "Normaliser l'alerte": [Faits numérotés, déduplication de 10 min, corrélation WAF puis impact],
  "Enrichir CTI": [Interroge l'API locale de CrowdSec sur l'adresse],
  "Ajouter fait CTI": [Ajoute le fait de réputation, ou « non applicable » pour une adresse privée],
  "Préparer et anonymiser": [Remplace les adresses, repère l'impact prouvé et l'inventaire des sources légitimes],
  "Plafond d'appels": [Compte les appels de l'heure (30 au plus)],
  "Plafond atteint ?": [Plafond atteint : décision statique sans appel au modèle],
  "Construire requête Gemini": [Message système, schéma JSON de réponse, catalogue fermé d'actions],
  "Appel Gemini": [Appel du modèle principal],
  "Décider repli": [Repère un échec de Gemini (erreur, arrêt anormal, JSON illisible)],
  "Gemini a échoué ?": [Oriente vers le modèle de repli si nécessaire],
  "Appel Haiku": [Appel du modèle de repli],
  "Convertir Haiku": [Met la réponse du repli au format de Gemini],
  "Garde-fous": [Validation du schéma, corrections déterministes, trois étapes, contrôle d'ancrage, coût],
  "Aiguiller la décision": [Oriente vers l'une des quatre actions],
  "Action : bloquer l'IP": [Rapporte le résultat réel du blocage déjà posé],
  "Action : escalader à un analyste": [Marque la décision « en attente de revue humaine »],
  "Action : classer en faux positif": [Marque une demande de déblocage, *sans l'exécuter*],
  "Appel isolator": [Appelle l'API d'isolation (jeton)],
  "Action : isoler le serveur": [Lit la réponse réelle de l'isolateur],
  "Journal des décisions": [Ajoute la décision au journal (200 dernières entrées)],
  "Préparer alerte TheHive": [Titre, étiquettes, observable, TTP, description et trois étapes],
  "Créer alerte TheHive": [Appel de l'API TheHive],
  "Résultat TheHive": [Rattache le résultat (créée, doublon, erreur) à la décision ; une panne de TheHive ne bloque pas le triage],
  "Webhook ai-decisions": [Lecture du journal par le tableau de bord (jeton exigé)],
  "Lire le journal": [Renvoie les 50 dernières décisions],
)
#let table-wf(fichier) = {
  let wf = json(fichier)
  let suivants(nom) = {
    let c = wf.connections.at(nom, default: none)
    if c == none { [—] } else { c.main.flatten().map(x => x.node).join(", ") }
  }
  table(columns: (1.1fr, auto, 1.6fr, 1.1fr),
    table.header[Nœud][Type][Rôle][Nœuds suivants],
    ..wf.nodes.map(n => {
      assert(n.name in roles, message: "rôle non décrit pour le nœud : " + n.name)
      ([*#n.name*], [#types.at(n.type, default: n.type)], roles.at(n.name), text(size: 7.5pt)[#suivants(n.name)])
    }).flatten())
}

== Workflow « SOC - Blacklist IP »

#figure(caption: [Nœuds du workflow « SOC - Blacklist IP » (`response/n8n/soc-blacklist-ip.json`).], table-wf("/response/n8n/soc-blacklist-ip.json")) <tab-wf-blacklist>

== Workflow « soc-ai-triage »

#figure(caption: [Nœuds du workflow « soc-ai-triage » (`response/n8n/soc-ai-triage.json`).], table-wf("/response/n8n/soc-ai-triage.json")) <tab-wf-triage>

#limite[Une décision « faux positif » n'exécute pas le déblocage : elle est seulement marquée au journal ; l'adresse se libère à l'expiration du blocage (15 minutes) ou par une action manuelle. Le journal vit dans les données internes de n8n (200 entrées).]

// ---------------------------------------------------------------------------
= Inventaire des preuves <ann-preuves>

Toutes les captures du dépôt sont listées ici, avec leur emplacement, leur date d'ajout et le message du commit qui les a ajoutées. Celles qui figurent dans le rapport sont citées dans l'index des figures. Le numéro #facts.screenshots.missing_numbers.map(str).join(", ") n'a jamais été attribué ; les suffixes `a`, `b`, `c` marquent plusieurs captures d'une même étape. #if facts.screenshots.last < 123 [Les captures 121 à 123, prises après la dernière génération de `facts.json`, n'y figurent pas encore.]

#figure(caption: [Inventaire des #facts.screenshots.count captures (`docs/screenshots/`).],
  table(columns: (auto, 1.2fr, auto, 1.6fr),
    table.header[N°][Fichier][Ajout][Commit],
    ..facts.screenshots.files.map(f => {
      let nom = f.file.split("/").last()
      let num = nom.split("-").first()
      ([#num], text(size: 7.5pt)[#raw(nom)], [#f.added.slice(8, 10)/#f.added.slice(5, 7)], text(size: 7.5pt)[#f.commit])
    }).flatten()
  )) <tab-inventaire>
