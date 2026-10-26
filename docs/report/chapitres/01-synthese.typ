// Chapitre : fiche du document et synthèse pour un décideur non technique.
// Tous les chiffres sont lus dans facts.json ; les recommandations reprennent les chapitres 3 à 6.
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Synthèse <ch-synthese>

== Fiche du document

#let resp = run.results.filter(r => r.status == "PASS" and "resp_s" in r.metrics and r.id != "crowdsec-link").map(r => r.metrics.resp_s).sorted()
#figure(caption: [Fiche du document.],
  table(columns: (auto, 1fr),
    table.header[Champ][Valeur],
    [Objet], [Rendre compte de la preuve de concept (PoC) d'un SOC protégeant les serveurs d'une ambassade contre les attaques applicatives (projet 3), avec son complément IA],
    [Périmètre], [Sept évènements redoutés : brute force, dépôt de fichier frauduleux, XSS, injection, logiciel malveillant, déni de service, slowloris],
    [Maquette décrite], [Version #maquette du dépôt],
    [Données chiffrées], [Lues automatiquement dans `docs/report/facts.json`, généré le #facts.generated_at.slice(0, 10) à partir du passage de régression #run.run],
    [Documents liés], [Note technique sur la solution cible (02/10/2026), décisions d'architecture (ADR), limites connues, rapports de test du dépôt],
  )) <tab-fiche>

== L'essentiel en une page

*Le besoin.* L'ambassade expose des serveurs web anciens. Son RSSI veut que chaque attaque applicative soit détectée, que l'attaquant soit coupé, et que le serveur soit mis à l'écart s'il a été touché, le tout avec peu de personnel. Il veut aussi qu'une IA aide à juger la gravité de chaque alerte.

*Ce qui a été construit.* Une maquette complète, en conteneurs, qui reproduit ce scénario : un serveur volontairement vulnérable derrière un point d'entrée unique, deux systèmes de détection complémentaires, un automate qui bloque l'attaquant et isole le serveur touché, une IA qui rédige le diagnostic sous le contrôle de règles fixes, et un outil de tickets pour l'analyste.

#let ia-c = facts.ai.gemini.C.at("décision conforme")
#let ia-a = facts.ai.gemini.A.at("décision conforme")
#let fp = test("benign-traffic").metrics
#figure(caption: [Résultats principaux (dernier passage de régression).],
  table(columns: (1.2fr, 1fr, 1fr),
    table.header[Question du décideur][Résultat][Engagement du cours],
    [Les sept attaques sont-elles traitées ?], [Oui, toutes les sept : #run.pass tests réussis sur #run.results.len() (attaques et contrôles), aucun échec], [—],
    [En combien de temps l'attaque est-elle contenue ?], [#resp.at(int(resp.len() / 2)) s (médiane), au plus #resp.last() s], [Moins de 15 min],
    [Le trafic légitime est-il gêné ?], [#fp.fp_blocked blocage sur #fp.requests requêtes légitimes], [Moins de 20 % de faux positifs],
    [L'IA qualifie-t-elle correctement ?], [#ia-c décisions conformes sur #facts.ai.cases, contre #ia-a avec des règles seules], [Moins de 10 % d'erreurs],
    [Une attaque suivie d'un effet sur le serveur est-elle signalée en priorité ?], [Oui : alerte critique si l'effet suit la détection de moins de 3 min], [Exigé par le cours],
  )) <tab-essentiel>

*Ce qu'il faut savoir avant de décider.* Les résultats viennent d'un laboratoire, avec un seul attaquant et peu de cas pour l'IA : ils montrent que la chaîne fonctionne, pas son taux d'erreur réel en production. Trois écarts restent ouverts : il n'y a pas d'EDR sur les serveurs, le SOC ne prévient pas encore le RSSI par lui-même, et les données envoyées aux services d'IA externes doivent faire l'objet d'un cadre contractuel.

*Ce que nous recommandons*, par ordre de priorité :
+ ajouter une notification automatique du RSSI pour les incidents critiques ;
+ encadrer juridiquement l'usage des services d'IA externes, ou choisir un modèle hébergé dans l'Union européenne ;
+ déployer un EDR sur les serveurs pour relier chaque effet constaté au programme qui l'a produit ;
+ appliquer le plan de correction des vulnérabilités des composants ;
+ mesurer l'apport réel du renseignement sur la menace avant d'y investir davantage.
