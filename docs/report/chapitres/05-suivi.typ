// Chapitre : suivi et évaluation (critère 4 de la grille, 3 points).
// Sources : facts.json (dernier passage vert), tests/ai/results/*.json, dashboard/collect.py (méthode de la médiane),
// docs/known-limitations.md, en-têtes des scripts de test, historique des passages (docs/test-runs, sources-parcours.md).
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Suivi et évaluation <ch-suivi>

Un indicateur n'a de valeur que si l'on sait comment il est produit. Ici, tous les chiffres viennent du même endroit : la suite de tests de régression, qui rejoue les attaques sur la vraie chaîne et écrit des mesures structurées. Le rapport et le tableau de bord lisent ces mesures ; aucune valeur n'est saisie à la main.

== Indicateurs du cours et valeurs mesurées

Le cours fixe six engagements de service (slide « Les engagements »). Le @tab-kpi les met en regard des mesures du dernier passage de régression (#run.run). Les cibles du cours sont des exigences, pas des mesures.

// Calculs à partir des mesures du dernier passage vert (même méthode que dashboard/collect.py)
#let resp = run.results.filter(r => r.status == "PASS" and "resp_s" in r.metrics and r.id != "crowdsec-link").map(r => r.metrics.resp_s).sorted()
#let resp-med = resp.at(int(resp.len() / 2))
#let fp = test("benign-traffic").metrics
#let fp-borne = calc.round(300 / fp.requests)
#let lg = test("log-completeness").metrics
#let nd = test("notify-delay").metrics
#let fr(x) = str(x).replace(".", ",")
#let ia-c = facts.ai.gemini.C
#let ia-a = facts.ai.gemini.A
#let mal(v) = facts.ai.cases - v.at("décision conforme")

#figure(caption: [Indicateurs du cours : cible et mesure du dernier passage de régression.],
  table(columns: (1fr, 0.9fr, 1.3fr, 1.1fr),
    table.header[Indicateur (cours)][Cible][Mesure][Comment elle est obtenue],
    [Taux de faux positifs], [< 20 %], [#fp.fp_alerts alerte et #fp.fp_blocked blocage sur #fp.requests requêtes légitimes], [Test `benign-traffic` : navigation normale sur la vraie chaîne],
    [Prise en charge d'un incident critique], [< 15 min], [Réponse automatique : médiane #resp-med s sur #resp.len() mesures (de #resp.first() à #resp.last() s)], [Délai entre l'attaque et le blocage ou l'isolation constatés par chaque test],
    [Alertes mal qualifiées], [< 10 %], [#mal(ia-c) sur #facts.ai.cases cas en production (règles seules : #mal(ia-a) sur #facts.ai.cases)], [Banc de mesure de l'IA, vérité terrain écrite avant la mesure],
    [Délai de notification], [2 h (critique), 4 h (élevée), 6 h (autres)], [Médiane #fr(nd.notify_median_s) s, maximum #fr(nd.notify_max_s) s sur #nd.notify_n alertes], [De la détection à la création de l'alerte TheHive (`notify-delay`)],
    [Traitement des logs], [100 %], [#lg.logs_siem sur #lg.logs_sent évènements témoins arrivés au SIEM], [Requêtes marquées, retrouvées par la règle témoin 100300],
    [Appel au guichet], [< 5 min], [Non mesuré], [Pas de guichet téléphonique dans la maquette],
  )) <tab-kpi>

Chaque mesure a ses limites, qu'il faut lire avec elle :
- *Faux positifs.* Le cours définit un pourcentage d'*alertes* fausses ; la maquette mesure l'absence d'alerte et de blocage sur du trafic légitime, depuis une seule adresse et un seul scénario de navigation. Zéro sur #fp.requests reste compatible avec un taux réel allant jusqu'à environ #fp-borne % (règle de trois, confiance de 95 %).
- *Prise en charge.* La cible du cours vise la réaction du SOC ; la maquette mesure le délai de la réponse automatique, ce qui est une lecture favorable de l'indicateur. La médiane est calculée comme sur le tableau de bord (valeur centrale haute), sur les scénarios dont le verdict contient un délai.
- *Notification.* Elle est mesurée jusqu'à l'alerte TheHive, visible par l'analyste. *Aucune notification sortante vers le RSSI n'existe* (courriel, messagerie). Les cibles du cours sont lues comme des maximums. #nd.notify_skipped décisions n'ont pas créé d'alerte (doublon ou erreur) et sont comptées à part.
- *Journaux.* La mesure porte sur un seul chemin d'URL, à environ quatre requêtes par seconde, sans rafale. Un écart de 776 évènements « reçus mais non traités » par le moteur d'analyse de Wazuh, relevé le 25/10, n'est pas expliqué.

== Tableau de bord

Une console en lecture seule (dossier `dashboard/`) affiche ces indicateurs avec leur source et leur date, le fil des incidents, la couverture MITRE et une architecture animée. Ses chiffres sont calculés par un collecteur à partir des rapports de régression et du journal des décisions.

#capture("/docs/screenshots/116-dashboard-overview.png",
  [Console SOC : vue d'ensemble (25/10/2026)],
  detail: [Six cartes : alertes mal qualifiées 0 %, faux positifs 0,0 %, tests de régression 21/21, réponse automatique 8 s, logs collectés 100 %, délai de notification 7,6 s. Ces valeurs sont celles du passage du 25/10 (20261025-201653) ; le @tab-kpi donne celles du passage suivant, avec un test de plus. Chaque carte rappelle sa source et la cible du cours.], largeur: 88%) <fig-dashboard>

#capture("/docs/screenshots/117-dashboard-mitre.png",
  [Console SOC : couverture MITRE ATT&CK (24/10/2026)],
  detail: [Chaque technique liste les tests qui la couvrent, avec leur statut et leur durée au passage affiché.], largeur: 80%) <fig-dashboard-mitre>

Deux vues servent surtout à l'analyste et à la démonstration. La fiche d'un attaquant regroupe tout ce que le SOC sait d'une adresse (@fig-dashboard-attaquant) ; l'architecture animée rejoue le trajet d'une attaque dans les composants, et met en évidence le trajet réel quand une vraie alerte arrive (@fig-dashboard-anime).

#capture("/docs/screenshots/118-dashboard-attacker.png",
  [Console SOC : fil d'incidents et fiche attaquant (24/10/2026)],
  detail: [À gauche, le fil des décisions (heure, adresse, méthode, MITRE, décision, gravité, garde-fous). À droite, la fiche de `172.19.0.3` : état du blocage au proxy et du bannissement CrowdSec, nombre de requêtes, codes HTTP, agents utilisateurs, chemins visités, puis les résumés de l'IA, dont celui d'un slowloris et celui d'une dégradation de service où « le modèle proposait : Blocage » et la décision finale est l'isolation.], largeur: 95%) <fig-dashboard-attaquant>

#capture("/docs/screenshots/119-architecture-animee.png",
  [Console SOC : architecture animée (25/10/2026)],
  detail: [Trajet du scénario « DoS avec impact (5xx) » déclenché par une alerte réelle : entrée, détection, réponse. La console précise que les durées d'étape sont estimées (15 étapes, 14,6 s simulées) et que seul le délai de bout en bout est mesuré (12 s au dernier passage de l'époque).], largeur: 90%) <fig-dashboard-anime>

== Plan et dossier de test

=== Méthode

La suite `tests/run-all.sh` rejoue chaque scénario sur la chaîne réelle, depuis le conteneur de l'attaquant, et attend un verdict observable : un refus 403 au proxy, le serveur dans le réseau de quarantaine, une alerte au SIEM. Entre deux scénarios, elle remet le laboratoire à zéro (déblocage, restauration du serveur). Elle produit un rapport JSON et Markdown versionné dans `docs/test-runs/`. Elle refuse de démarrer moins de dix minutes après un passage précédent, pour ne pas être faussée par la déduplication des alertes.

La @fig-chaine-preuve montre le chemin d'un chiffre, du test au rapport : aucun intermédiaire n'est manuel.

#let boite(titre, sous, couleur) = box(width: 100%, inset: 6pt, radius: 3pt, fill: couleur.lighten(85%), stroke: 0.6pt + couleur)[
  #align(center)[#text(size: 8pt, weight: "bold", fill: navy)[#titre] \ #text(size: 7pt, fill: gris)[#sous]]]
#let fleche = align(center + horizon, text(size: 14pt, fill: accent)[→])
#figure(caption: [Chaîne de preuve : du test automatique au rapport et au tableau de bord.], kind: image,
  grid(columns: (1fr, auto, 1fr, auto, 1fr, auto, 1fr, auto, 1fr), column-gutter: 3pt, align: horizon,
    boite([Scripts de test], [`tests/attacks/`, `tests/security/`], c-red),
    fleche,
    boite([Régression], [`run-all.sh` : verdicts et mesures], accent),
    fleche,
    boite([Rapports versionnés], [`docs/test-runs/`], navy3),
    fleche,
    boite([Faits], [`report-facts.py` → `facts.json`], c-ia),
    fleche,
    stack(dir: ttb, spacing: 6pt, boite([Rapport PDF], [Typst + `report-check`], c-mesure), boite([Console SOC], [`collect.py`], c-mesure)),
  )) <fig-chaine-preuve>

La @fig-regression montre la croissance de la suite : chaque nouvelle exigence a ajouté son test, et chaque passage versionné est resté sans échec.

// Historique des passages : docs/test-runs (14 rapports), relevé par scripts/journey-sources.py le 26/10/2026.
#let historique = (
  ("24/10 02:04", 12, 1), ("24/10 02:30", 13, 0), ("24/10 02:53", 14, 0), ("24/10 03:32", 14, 0),
  ("24/10 03:58", 15, 0), ("24/10 04:51", 15, 0), ("24/10 23:27", 15, 0), ("25/10 00:03", 16, 0),
  ("25/10 01:58", 17, 0), ("25/10 14:39", 19, 0), ("25/10 18:18", 20, 0), ("25/10 20:16", 21, 0),
  ("26/10 00:12", 21, 0), ("26/10 01:33", 22, 0),
)
#let max-h = 24
#figure(caption: [Nombre de tests réussis à chaque passage de régression versionné (aucun échec ; un test sauté au premier passage).],
  kind: image,
  block(width: 100%, inset: (top: 6pt))[
    #grid(columns: historique.len(), column-gutter: 4pt, align: bottom,
      ..historique.map(((d, p, s)) => {
        stack(dir: ttb, spacing: 3pt,
          align(center, text(size: 7.5pt, weight: "bold", fill: navy)[#p]),
          rect(width: 100%, height: p / max-h * 4.2cm, fill: if s > 0 { ciel } else { accent }, radius: (top: 2pt)),
          align(center, text(size: 6pt, fill: gris)[#d]))
      }))
  ]) <fig-regression>

=== Dossier de test

Le @tab-regression est le procès-verbal du dernier passage : un test par ligne, avec son verdict tel qu'il est écrit par le script.

#figure(caption: [Dernier passage de régression (#run.run) : #run.pass réussis, #run.fail échec, #run.skip sauté.],
  table(columns: (auto, 1fr, auto, auto, 1.6fr),
    table.header[Test][Scénario][MITRE][Statut][Verdict],
    ..run.results.map(r => (
      [#raw(r.id)], [#r.scenario], [#r.mitre.replace(",", ", ")],
      text(fill: if r.status == "PASS" { c-mesure } else { c-red }, weight: "bold")[#r.status],
      [#r.verdict.replace("PASS : ", "").replace("PASS ", "")],
    )).flatten()
  )) <tab-regression>

=== Conditions réelles et conditions simulées

Certains scénarios ne peuvent pas être rejoués à l'identique sans risque ou sans délai : le @tab-conditions dit, scénario par scénario, ce que le test prouve réellement.

#figure(caption: [Ce que chaque test d'attaque prouve, et ce qu'il simule.],
  table(columns: (auto, 1.2fr, 1.2fr),
    table.header[Test][Réel][Simulé ou non couvert],
    [`bruteforce`], [Rafale de connexions depuis l'attaquant, blocage constaté], [—],
    [`xss`, `sqli`, `cmdi`], [Charges envoyées au proxy, blocage constaté], [Détection seulement : aucune commande n'est exécutée sur le serveur],
    [`sqli-https`], [Même attaque en HTTPS, déchiffrée au proxy], [—],
    [`webshell`, `malware`], [Requête de dépôt vue par le proxy, détection sur le serveur, blocage et isolation], [Le fichier est créé directement sur le serveur par le test : le dépôt authentifié via DVWA n'est pas rejoué],
    [`outbound`], [Connexion sortante réelle du serveur vers l'attaquant, isolation], [La connexion est ouverte par le test, pas par un exploit],
    [`flood`], [Inondation bornée depuis l'attaquant, blocage], [Une seule adresse : un flood distribué n'est pas testé],
    [`dos-5xx`], [Erreurs serveur réelles vues par le proxy, isolation], [La panne est simulée en arrêtant le serveur web],
    [`slowloris`], [200 connexions lentes réelles, blocage et coupure], [Une seule adresse source],
    [`waf-impact`], [Détection WAF réelle puis impact réel], [Corrélation temporelle, sans lien d'adresse],
  )) <tab-conditions>

== Évaluation de l'IA

=== Protocole

Pour mesurer ce que l'IA apporte, le même jeu de #facts.ai.cases cas est traité de trois façons : *A*, des règles seules (isoler si un impact est prouvé, classer en faux positif si la source est connue, sinon bloquer) ; *B*, la décision brute du modèle ; *C*, la décision finale du workflow de production, après les garde-fous. La décision attendue de chaque cas a été écrite et versionnée *avant* la première mesure. Une variante *D* rejoue les mêmes cas avec le modèle de repli (Haiku 5.5).

#let ab = json("/" + facts.ai.gemini_file)
#let hk = json("/" + facts.ai.haiku_file)
#let court(d) = d.replace("block_ip", "bloquer").replace("escalate_human", "escalader").replace("dismiss_false_positive", "faux positif").replace("isolate_server", "isoler")
#let marque(v, attendu) = if v in attendu [#court(v)] else [#text(fill: c-red, weight: "bold")[#court(v) ✗]]

#figure(caption: [Banc de mesure de l'IA, cas par cas (Gemini : A, B, C ; Haiku : B, C). En rouge : décision non conforme.],
  text(size: 7.8pt, hyphenate: false, table(columns: (auto, 2.6fr, 1.2fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    table.header[Cas][Situation][Attendu][A][B][C][D brut][D prod.],
    ..ab.rows.map(r => {
      let h = hk.rows.find(x => x.id == r.id)
      ([#r.id], [#r.title], [#r.expected.map(court).join(" ou ")],
       marque(r.A, r.expected), marque(r.B, r.expected), marque(r.C, r.expected),
       marque(h.B, r.expected), marque(h.C, r.expected))
    }).flatten()
  ))) <tab-ia-cas>

#figure(caption: [Synthèse du banc de mesure (lue dans `facts.json`).],
  table(columns: (1fr, auto, auto, auto),
    table.header[Variante][Décisions conformes][Isolation sans preuve][Faux positif à tort],
    ..(("A, règles seules", facts.ai.gemini.A), ("B, Gemini brut", facts.ai.gemini.B), ("C, Gemini en production", facts.ai.gemini.C),
       ("D, Haiku brut", facts.ai.haiku.B), ("D, Haiku en production", facts.ai.haiku.C)).map(((n, v)) => (
      [#n], [#v.at("décision conforme") / #facts.ai.cases], [#v.at("isolation sans preuve")], [#v.at("dismiss à tort")])).flatten()
  )) <tab-ia-synthese>

=== Ce que montrent les chiffres

#let n-identiques = ab.rows.filter(r => r.A == r.B and r.B == r.C).len()
- Sur #n-identiques cas sur #facts.ai.cases, règles, modèle brut et production donnent la même décision : *l'IA n'y apporte rien*, ce qui est attendu pour des attaques franches.
- L'écart porte sur trois cas (C06, C12, C15) où des règles fixes se trompent : elles bloqueraient un utilisateur légitime ou une seule adresse parmi les 800 d'une inondation distribuée. Le modèle y propose une meilleure décision, et le garde-fou « pas de faux positif sans inventaire » corrige ses excès.
- Haiku donne la même décision brute que Gemini sur 15 cas sur 16. Sur C15, il choisit le blocage à chaque passage (trois sur trois) au lieu de l'escalade attendue, et le garde-fou ne le corrige pas : Haiku reste un *repli*, pas un remplaçant.
- Le contrôle d'ancrage (le texte du modèle ne cite-t-il que des faits fournis ?) signale #ab.rows.filter(r => not r.grounded).len() cas sur #facts.ai.cases pour chaque modèle. Pour Haiku, la cause relue est une durée de surveillance de 24 h proposée par le modèle, absente des faits : l'indicateur mesure surtout la sensibilité du contrôle, pas des faits inventés.

#limite[#facts.ai.cases cas, dont trois portent l'écart, un passage par cas (trois sur les cas ambigus), une vérité terrain écrite par la même personne que le prompt : ces résultats *illustrent* l'apport de l'IA, ils ne permettent *aucune conclusion statistique*. Rien ne prouve qu'un modèle « hallucine » moins que l'autre.]

#capture("/docs/diagrams/09-parcours-ia.jpeg",
  [Parcours de l'IA, de l'essai local à la corrélation critique],
  detail: [Sept étapes datées : l'IA locale écartée, le passage à Gemini, les garde-fous, les tickets et la CTI, la mesure de la valeur ajoutée, le repli Haiku et la corrélation critique.]) <fig-parcours-ia>

== Efficacité de la CTI et de l'EDR

La grille demande d'évaluer l'impact de l'EDR et de la CTI sur l'efficacité du SOC. La réponse honnête est partielle.

#let n-cti = ab.rows.filter(r => r.cti).len()
*CTI.* L'enrichissement s'est exécuté sur #n-cti cas sur #facts.ai.cases du banc. Ce chiffre prouve que la chaîne fonctionne, pas qu'elle améliore les décisions. Le seul indice est la paire de cas jumeaux C15 et C16 : la même requête isolée est escaladée quand l'adresse est inconnue (C15) et bloquée quand elle figure dans la liste communautaire (C16). Aucun passage n'a été fait avec la CTI désactivée ; son effet propre n'est donc *pas mesuré*. Dans le laboratoire, l'attaquant a une adresse privée : la CTI ne s'applique pas aux attaques rejouées.

*EDR.* Sans EDR, l'impact se mesure par ses effets (fichier, connexion, erreurs), pas par le processus qui les produit. La conséquence est mesurable dans un cas : la corrélation des trois minutes ne peut pas relier la connexion sortante à la requête du WAF, faute d'adresse et de processus.

#principe[*Mesures à ajouter pour un déploiement réel.* Un passage du banc avec la CTI désactivée, sur les mêmes cas, pour isoler son effet ; un suivi du nombre d'alertes dont la décision change grâce au fait CTI ; et, avec un EDR, la part des impacts rattachés à un processus et à une requête d'origine.]

== Limites connues

Les limites sont tenues à jour dans `docs/known-limitations.md`. Les plus importantes pour juger les résultats :
- le XSS envoyé lentement (moins d'une charge distincte par seconde) n'est pas détecté par le scénario du hub ;
- la détection est réactive : lors du test d'inondation, environ 300 requêtes passent avant le blocage ;
- le test de faux positifs n'utilise qu'une adresse et un scénario de navigation ;
- une charge d'injection envoyée dans le corps d'une requête POST n'est pas journalisée par le proxy, donc pas vue par CrowdSec ;
- la création d'alerte TheHive n'a pas de reprise sur échec : une clé d'API périmée a fait échouer toutes les créations pendant un passage où 20 tests sur 21 restaient verts ; seul le test du délai de notification l'a détectée ;
- un second fournisseur d'IA externe reçoit les faits (adresses remplacées) quand Gemini échoue ;
- une décision « faux positif » n'exécute pas le déblocage : l'adresse reste bloquée jusqu'à l'expiration (15 minutes) ou une action manuelle ;
- les durées d'étape de l'architecture animée du tableau de bord sont estimées ; seuls les délais de bout en bout sont mesurés.
