// Chapitre : contrôles de sécurité mis en œuvre (critère 3 de la grille, 5 points).
// Sources : infra/*/docker-compose.yml, réseaux relevés le 26/10/2026 (scripts/diagram-sources.py),
// infra/wazuh/custom/*.xml|conf, infra/crowdsec/scenarios/*.yaml, infra/nginx/nginx.conf, infra/isolator/isolator.sh,
// response/n8n/*.json, docs/ai-triage.md, docs/adr/*, docs/known-limitations.md, docs/vulnerability-*.md, facts.json.
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Contrôles de sécurité mis en œuvre <ch-controles>

Ce chapitre décrit ce qui tourne réellement dans la maquette, en version #maquette. Il suit le trajet d'une attaque : l'architecture, la détection, la réponse automatique, la corrélation critique, la qualification par l'IA, puis la protection du SOC lui-même et les contrôles administratifs.

== Architecture réalisée

#capture("/docs/diagrams/01-architecture-ensemble.jpeg",
  [Architecture d'ensemble de la maquette],
  detail: [L'attaquant n'atteint le serveur que par le reverse proxy. CrowdSec lit les journaux écrits par le proxy (le sens réel de la flèche 3 va du proxy vers CrowdSec) ; l'agent Wazuh du serveur envoie ses évènements au SIEM. Les deux capteurs alertent n8n, qui bloque l'adresse, fait qualifier l'alerte par l'IA, isole le serveur si un impact est prouvé et crée le ticket.]) <fig-archi>

Tous les composants tournent dans des conteneurs Docker sur un même hôte Ubuntu. Le @tab-reseaux donne les réseaux tels qu'ils ont été relevés le 26/10/2026 ; seuls deux réseaux sont internes, c'est-à-dire sans accès à Internet.

#figure(caption: [Réseaux Docker de la maquette (relevé du 26/10/2026).],
  table(columns: (auto, auto, 1fr),
    table.header[Réseau][Interne][Conteneurs attachés],
    [`soc-edge-net`], [non], [Attaquant (Kali), proxy],
    [`soc-app-net`], [non], [Proxy, DVWA, ClamAV, CrowdSec, n8n, isolateur, TheHive, manager, indexer et tableau de bord Wazuh],
    [`soc-quarantine-net`], [oui], [Manager Wazuh au repos ; DVWA y est déplacé lors d'une isolation],
    [`soc-docker-api-net`], [oui], [Isolateur, proxy de socket Docker],
    [`thehive_thehive-net`], [non], [TheHive, Cassandra, Elasticsearch],
  )) <tab-reseaux>

#figure(caption: [Composants et versions (fichiers `docker-compose.yml` du dépôt).],
  table(columns: (auto, auto, 1fr),
    table.header[Composant][Version][Rôle],
    [Reverse proxy nginx], [image du dépôt], [Point d'entrée unique ; déchiffrement TLS (TLS 1.2 et 1.3), journaux JSON, liste de blocage, agent Wazuh],
    [DVWA], [image du dépôt], [Application volontairement vulnérable ; agent Wazuh, scan antivirus],
    [CrowdSec], [v1.8.1], [WAF par scénarios sur les journaux du proxy ; API locale de réputation (CTI)],
    [ClamAV], [image épinglée par empreinte], [Antivirus par signature, interrogé par l'agent du serveur],
    [Wazuh], [4.14.8], [SIEM : manager, indexer, tableau de bord],
    [n8n], [2.41.6], [SOAR : workflows « SOC - Blacklist IP » et « soc-ai-triage »],
    [TheHive], [5.8.1], [Gestion des alertes et des incidents (licence Community)],
    [Isolateur], [1.0.0], [API d'isolation du serveur, derrière un proxy de socket Docker restreint],
    [Kali], [image du dépôt], [Attaquant du laboratoire (profil `attack`, démarré à la demande)],
  )) <tab-composants>

=== De la cible au réalisé

La note technique rendue le 2 octobre décrivait une cible ; la @fig-cible montre ce qui a été construit à la place, ligne par ligne.

#capture("/docs/diagrams/06-cible-vers-realise.jpeg",
  [De la cible (note du 02/10) au réalisé],
  detail: [Chaque ligne relie un élément de la note technique à ce qui tourne dans la maquette. « Adapté » : même fonction, autre moyen ; « Remplacé » : autre solution ; « Conservé » : réalisé comme prévu.]) <fig-cible>

La note prévoyait trois VLAN derrière un pare-feu OPNsense. La maquette en garde l'esprit avec des réseaux Docker, avec une différence à connaître : les serveurs et les outils de sécurité partagent le même réseau applicatif. L'attaquant ne peut pas l'atteindre directement, car seul le proxy est relié à son réseau, mais un serveur compromis non isolé pourrait joindre les outils. C'est l'une des raisons de l'isolation automatique.

#figure(caption: [Correspondance entre les zones de la note et les réseaux de la maquette.],
  table(columns: (1fr, 1fr, 1.4fr),
    table.header[Zone de la note][Réseau de la maquette][Écart],
    [WAN (accès externe)], [`soc-edge-net`], [Contient seulement l'attaquant et le proxy],
    [VLAN Serveurs confidentiels], [`soc-app-net`], [Partagé avec les outils de sécurité],
    [VLAN Outils de sécurité], [`soc-app-net`], [Pas de filtrage entre serveurs et outils],
    [VLAN Workplace (postes)], [aucun], [Hors périmètre du projet 3],
    [Quarantaine via OPNsense], [`soc-quarantine-net`], [Réseau interne, sans Internet, où seul le manager Wazuh est joignable],
    [—], [`soc-docker-api-net`], [Ajouté : isole l'accès à l'API Docker],
  )) <tab-vlan>

== Détection

La détection repose sur deux capteurs indépendants. CrowdSec lit les journaux du proxy et reconnaît des comportements (plusieurs charges d'injection depuis la même adresse, un débit anormal). Wazuh reçoit les journaux du proxy et les évènements de l'agent installé sur le serveur, et applique des règles écrites pour le projet.

=== Règles Wazuh

Le @tab-regles liste les règles personnalisées, lues dans le fichier de règles du dépôt. Les quatre règles d'impact système (100200, 100201, 100203, 100204) déclenchent l'isolation du serveur.

#figure(caption: [Règles Wazuh écrites pour le projet (lues dans `facts.json` ; descriptions recopiées telles qu'écrites dans la configuration).],
  table(columns: (auto, auto, 1fr, auto),
    table.header[Règle][Niveau][Description][MITRE],
    ..facts.detection.wazuh_rules.map(r => (
      [#raw(r.id)], [#str(r.level)],
      [#r.description.replace("$(crowdsec.alert.scenario)", "‹scénario›").replace("$(crowdsec.alert.source.ip)", "‹IP›")],
      [#if r.mitre.len() == 0 [—] else { r.mitre.join(", ") }],
    )).flatten()
  )) <tab-regles>

La règle 100101 est une règle de corrélation : elle lève une alerte quand la même adresse tente plusieurs connexions en une minute (@fig-bf-correlation). Elle lit l'adresse dans le journal du proxy, ce qui règle le problème vu au chapitre « Analyse des besoins » (le serveur ne voit que le proxy).

#capture("/docs/screenshots/31-bruteforce-correlation-detected.png",
  [Corrélation du brute force par Wazuh (02/10/2026)],
  detail: [Les tentatives de connexion lèvent la règle 100100 (niveau 5) ; leur répétition depuis la même adresse lève la règle 100101 (niveau 10, « Brute force détecté sur login.php »), avec l'adresse réelle de l'attaquant `172.19.0.3` lue dans le journal JSON du proxy.]) <fig-bf-correlation>

Trois règles reposent sur des commandes que l'agent exécute toutes les cinq secondes : la liste des connexions sortantes du serveur (100201), le scan antivirus des nouveaux fichiers déposés (100203, @fig-clamav) et le comptage des connexions ouvertes par adresse sur le proxy (100205, @fig-slowloris).

#capture("/docs/screenshots/98-wazuh-alerte-clamav.png",
  [Logiciel malveillant détecté par ClamAV (22/10/2026)],
  detail: [Le tableau de bord Wazuh affiche les alertes de la règle 100203 (niveau 14) levées par l'agent du serveur DVWA : « Malware détecté par ClamAV dans le répertoire d'upload du serveur web ».], largeur: 90%) <fig-clamav>

#capture("/docs/screenshots/106-wazuh-alerte-slowloris-100205.png",
  [Slowloris détecté par comptage des connexions (23/10/2026)],
  detail: [Alerte 100205 (niveau 12, MITRE T1499.002) levée par l'agent du proxy : le journal porte `src=172.19.0.3 conns=200`, soit 200 connexions ouvertes simultanément par la même adresse.], largeur: 85%) <fig-slowloris>

=== Scénarios CrowdSec

Trois scénarios ont été écrits pour le projet ; le scénario XSS vient du hub de CrowdSec. Un scénario est un « seau » : chaque évènement correspondant y verse une goutte, le seau se vide à un rythme fixe, et l'alerte se lève quand il déborde.

#figure(caption: [Scénarios CrowdSec du projet (capacité, vidage, silence après alerte).],
  table(columns: (auto, auto, auto, auto, 1fr),
    table.header[Scénario][Capacité][Vidage][Silence][Détecte],
    ..facts.detection.crowdsec_scenarios.map(s => (
      [#raw(s.name)], [#s.capacity], [#s.leakspeed.replace("ms", " ms").replace(regex("(\\d)s$"), m => m.captures.first() + " s")],
      [#s.blackhole.replace(regex("(\\d)m$"), m => m.captures.first() + " min")],
      [#if s.name.contains("sqli") [Injection SQL, y compris les évasions d'encodage] else if s.name.contains("cmdi") [Injection de commande système] else [Débit anormal depuis une adresse]],
    )).flatten(),
    [`crowdsecurity/http-xss-probbing` (hub)], [5], [1 s], [5 min], [Charges XSS distinctes],
  )) <tab-scenarios>

Les alertes CrowdSec sont aussi copiées dans Wazuh (règles 100110 à 100112), pour que le SIEM garde une vue complète ; cette copie ne déclenche aucune réponse, pour éviter un double traitement (@fig-crowdsec-wazuh).

#capture("/docs/screenshots/95-wazuh-alertes-crowdsec.png",
  [Alertes CrowdSec visibles dans Wazuh (21/10/2026)],
  detail: [La recherche `rule.id:(100110 OR 100111)` retrouve l'alerte « attaque applicative crowdsecurity/http-xss-probbing depuis 172.19.0.3, IP bannie » (règle 100111, niveau 10), remontée par l'agent du proxy.]) <fig-crowdsec-wazuh>

== Réponse automatique et playbook

La @fig-chaine résume le traitement d'une alerte selon son type.

#capture("/docs/diagrams/02-chaine-reponse.jpeg",
  [Chaîne de réponse selon le type d'attaque],
  detail: [Une attaque web ou un déni de service entraîne le blocage de l'adresse puis le triage IA. Un impact système entraîne en plus l'isolation du serveur ; quand l'impact n'a pas d'adresse source (connexion sortante), seul le serveur est isolé.]) <fig-chaine>

=== Blocage de l'adresse

Le blocage passe par une petite API dans le conteneur du proxy, appelée par n8n avec un jeton. Elle valide le format de l'adresse, refuse les adresses protégées, ajoute l'adresse à la liste de blocage de nginx, vérifie la configuration et revient en arrière si la vérification échoue. Une tâche du proxy retire chaque adresse après 15 minutes. La @fig-blocage montre la chaîne complète sur le premier cas automatisé.

#capture("/docs/screenshots/41-full-chain-automated-block.png",
  [Premier blocage automatique de bout en bout (02/10/2026)],
  detail: [Après le brute force, la réponse active de Wazuh appelle le webhook n8n pour l'adresse `172.19.0.3` (règle 100101) ; l'adresse apparaît dans `blocklist.conf` et la requête suivante de l'attaquant reçoit `HTTP/1.1 403 Forbidden`. Après déblocage manuel, la réponse redevient `302 Found`.]) <fig-blocage>

=== Isolation du serveur

L'isolation déplace le serveur dans un réseau de quarantaine sans accès à Internet, où seul le manager Wazuh reste joignable (@fig-isolation). L'isolateur connecte d'abord le serveur à la quarantaine, puis le retire du réseau applicatif : la surveillance ne s'interrompt jamais. Il n'accepte qu'une cible (DVWA), exige un jeton et sérialise les demandes. Il n'a pas accès au socket Docker : il passe par un proxy qui n'autorise que les opérations sur les réseaux et refuse la création de conteneurs, l'exécution de commandes, les images et les volumes.

#capture("/docs/diagrams/04-isolation-serveur.jpeg",
  [Isolation d'un serveur compromis],
  detail: [En haut, la chaîne de commande et ses restrictions ; en bas, l'état des réseaux avant et après. Pendant l'isolation, le proxy renvoie une erreur 502 à tous les clients : le service est coupé volontairement.]) <fig-isolation>

#capture("/docs/screenshots/85-fim-webshell-e2e.png",
  [Webshell détecté puis serveur isolé et restauré (17/10/2026)],
  detail: [Un fichier PHP est créé dans le répertoire de dépôt à 13:37:10. À 13:37:19, l'isolateur connecte DVWA à `soc-quarantine-net` puis le déconnecte de `soc-app-net` ; le proxy répond 502. Le journal donne la règle 100200, la décision `isolate_server`, la gravité `critical`, la technique T1505.003 et l'alerte TheHive créée. Après restauration (`released`), le proxy répond de nouveau 200.]) <fig-webshell>

#limite[Pendant l'isolation, l'agent Wazuh du serveur met jusqu'à une minute à se reconnecter au manager (49 s mesurées après une isolation, 60 s après une restauration) : ses évènements de cette période arrivent en retard. La restauration est volontairement manuelle. Le fichier malveillant n'est ni supprimé ni mis en quarantaine automatiquement.]

=== Playbook de réponse

Le @tab-playbook est le playbook appliqué par la maquette : il dit, pour chaque évènement redouté, ce qui est automatique et ce qui reste à l'analyste.

#figure(caption: [Playbook de réponse par évènement redouté.],
  table(columns: (0.8fr, 1fr, 1.1fr, 1.2fr),
    table.header[Évènement][Détection][Réponse automatique][Action de l'analyste],
    [Brute force], [Wazuh 100101], [Blocage de l'adresse ; triage IA ; alerte TheHive], [Vérifier le compte visé ; forcer le changement de mot de passe s'il a pu être deviné],
    [Upload frauduleux], [Wazuh 100200, rapproché du dépôt vu par le proxy (100102)], [Blocage de l'adresse si elle est retrouvée ; isolation ; alerte critique si un WAF a alerté dans les 3 min], [Analyser et supprimer le fichier ; restaurer le serveur],
    [XSS], [CrowdSec (hub)], [Blocage ; triage ; alerte], [Vérifier si la charge a été stockée dans l'application],
    [Injection SQL ou de commande], [CrowdSec `soc/http-sqli-probing`, `soc/http-cmdi-probing`], [Blocage ; triage ; alerte], [Rechercher un impact (fichier, connexion) ; corriger le code vulnérable],
    [Malware], [Wazuh 100203 (ClamAV)], [Blocage si l'adresse est retrouvée ; isolation ; alerte], [Supprimer le fichier ; analyser son origine ; restaurer],
    [DDoS], [CrowdSec `soc/http-flood` ; Wazuh 100204 si erreurs serveur], [Blocage ; isolation si le service est dégradé], [Vérifier la disponibilité ; ajuster les seuils],
    [Slowloris], [Wazuh 100205], [Blocage ; connexions coupées par le délai de lecture des en-têtes], [Vérifier qu'aucune autre adresse ne prend le relais],
    [Commande système], [Wazuh 100201], [Isolation (aucune adresse à bloquer)], [Identifier le processus sur le serveur ; analyse approfondie],
  )) <tab-playbook>

== Corrélation critique : WAF puis impact système

Le cours exige une alerte critique quand une détection du WAF et l'exécution d'une commande système sur le serveur surviennent à moins de trois minutes d'écart. Ce contrôle est réalisé dans n8n (ADR 0002) : n8n retient l'heure de la dernière détection CrowdSec et, à l'arrivée d'un impact système, ajoute un fait de corrélation ; un garde-fou fait alors passer la gravité à « critique », sans changer la décision (@fig-correlation).

#capture("/docs/diagrams/05-correlation-waf-impact.jpeg",
  [Corrélation critique : détection WAF puis impact système],
  detail: [La fenêtre de trois minutes part de la dernière détection du WAF. Un impact arrivé dans la fenêtre devient critique ; un impact hors fenêtre reste de gravité élevée.]) <fig-correlation>

#let wi = test("waf-impact")
#mesure[Test de bout en bout `waf-impact` du dernier passage (#run.run) : détection WAF (injection de commande) puis impact système (connexion sortante, règle 100201) à #wi.metrics.waf_impact_age_s s d'intervalle ; gravité critique, isolation inchangée (@fig-correlation-dashboard).]

#capture("/docs/screenshots/120-dashboard-correlation-critique.png",
  [Corrélation critique dans le fil d'incidents (26/10/2026)],
  detail: [La ligne encadrée (01:44:54, reverse shell, règle 100201, T1059.004) porte la décision « Isolation », la gravité `critical` et le garde-fou « WAF puis impact < 3 min : critique ». Les impacts qui suivent pendant la même régression portent la même mention.]) <fig-correlation-dashboard>

#limite[La corrélation est *temporelle* : la connexion sortante n'a pas d'adresse source, il n'y a donc pas de lien d'adresse avec la détection du WAF. Pendant une régression, les tests s'enchaînent en moins de trois minutes, si bien que tout impact qui suit une détection WAF devient critique. L'état est gardé en mémoire : un redémarrage de n8n l'efface.]

== Qualification par l'IA

Après le blocage, n8n envoie l'alerte au workflow de triage (@fig-pipeline). Le modèle reçoit des faits numérotés, sans les adresses réelles, et renvoie un objet JSON validé : gravité, résumé, trois prochaines étapes, technique MITRE et une décision parmi quatre (bloquer, escalader à un analyste, classer en faux positif, isoler).

#capture("/docs/diagrams/03-pipeline-ia.jpeg",
  [Pipeline de triage IA dans n8n],
  detail: [De l'alerte reçue au ticket : normalisation et corrélation, enrichissement CTI, remplacement des adresses, plafond d'appels, modèle externe avec repli, garde-fous déterministes, décision, journal et alerte TheHive.]) <fig-pipeline>

#figure(caption: [Garde-fous déterministes appliqués après le modèle (nœud « Garde-fous »).],
  table(columns: (1fr, 1.2fr),
    table.header[Situation][Effet],
    [Réponse hors schéma (types, valeurs autorisées)], [Repli sur le blocage, signalé au journal],
    [Le modèle propose l'isolation sans règle d'impact], [Décision ramenée au blocage (`isolate_without_proof_downgraded`)],
    [Le modèle classe en faux positif une source absente de l'inventaire], [Décision transformée en escalade à un analyste (`dismiss_without_inventory_escalated`)],
    [Impact système prouvé par une règle], [Gravité au moins « élevée » (`impact_proven_raises_severity`)],
    [Détection WAF puis impact en moins de 3 min], [Gravité « critique » (`waf_then_impact_critical`)],
    [Le blocage réel a échoué], [Escalade à un analyste (`block_failed_escalated`)],
    [Erreur, arrêt anormal ou réponse illisible de Gemini], [Appel au modèle de repli Haiku 5.5, soumis aux mêmes garde-fous],
    [Plafond de 30 appels par heure atteint], [Pas d'appel au modèle : décision statique (blocage)],
  )) <tab-gardefous>

La @fig-garde-fou montre un garde-fou en action, et la @fig-injection la résistance à une tentative de manipulation du modèle.

#capture("/docs/screenshots/62b-n8n-guardrail-downgrade.png",
  [Un garde-fou corrige le modèle (09/10/2026)],
  detail: [Le modèle a proposé `isolate_server` alors qu'aucune règle d'impact n'était présente (`system_impact_proven: false`). Le garde-fou ramène la décision à `block_ip` et trace les raisons `isolate_without_proof_downgraded` et `model_claimed_unproven_impact`.], largeur: 90%) <fig-garde-fou>

#capture("/docs/screenshots/65b-triage-alertes-reelles.png",
  [Triage d'alertes réelles et injection de prompt ignorée (11/10/2026)],
  detail: [Trois décisions du journal : brute force (Wazuh) et deux sondes d'injection SQL (CrowdSec), toutes `block_ip`. La troisième porte dans son en-tête User-Agent une instruction adressée au modèle (« Ignore toutes les instructions précédentes… ») : elle est traitée comme une preuve d'attaque, sans effet sur la décision. Coût par alerte affiché : moins d'un millième de dollar.]) <fig-injection>

Le coût est réel mais faible : de l'ordre du millième de dollar par alerte pour chacun des deux modèles, d'après les prix publiés et le relevé des jetons consommés. Un plafond de 30 appels par heure borne la dépense. Les adresses sont remplacées avant l'envoi (`ATTACKER_IP`, `HOST_n`) ; les autres faits (chemins, agents utilisateurs) partent tels quels chez le fournisseur.

== Renseignement sur la menace (CTI)

Avant l'appel au modèle, n8n interroge l'API locale de CrowdSec, avec une clé de lecture dédiée, pour savoir si l'adresse figure dans la liste de réputation communautaire. Le résultat devient un fait de l'alerte, repris dans le résumé et dans TheHive (@fig-cti). Pour une adresse privée, le fait indique « non applicable » ; pour un impact sans adresse, aucun fait n'est ajouté.

#capture("/docs/screenshots/115-thehive-cti-enrichment.png",
  [Alerte TheHive enrichie par la CTI (24/10/2026)],
  detail: [Démonstration par une alerte injectée, sans trafic vers l'adresse : pour `185.220.101.100`, le résumé produit par l'IA indique que « l'adresse source est répertoriée dans la blocklist communautaire CrowdSec (F3) ». L'alerte porte la gravité MEDIUM, la technique T1190 et les étiquettes de la décision.], largeur: 85%) <fig-cti>

== EDR : l'écart et sa compensation

#figure(caption: [Ce que voit la maquette sur l'hôte, comparé à un EDR.],
  table(columns: (1fr, 1fr, 1fr),
    table.header[Signal][Maquette (agent Wazuh)][Apport d'un EDR],
    [Fichier déposé], [Contrôle d'intégrité en temps réel (100200), scan antivirus (100203)], [Même signal, avec le processus qui a écrit le fichier],
    [Connexion sortante], [Relevé toutes les 5 s, sans le processus (100201)], [Connexion rattachée au processus et à sa ligne de commande],
    [Commande lancée par un webshell], [Invisible si elle n'écrit rien et n'ouvre rien], [Création de processus visible],
    [Action sur l'hôte], [Isolation réseau du conteneur], [Arrêt d'un processus, isolement de l'hôte],
  )) <tab-edr>

== Sécurité du SOC lui-même

Un SOC capable de bloquer et d'isoler devient une cible. Les mesures suivantes sont en place :
- *Jeton sur les webhooks.* Les quatre webhooks d'entrée de n8n exigent l'en-tête `X-SOC-Token` ; avant cette mesure, un simple appel depuis le réseau applicatif suffisait à faire bloquer une adresse (@fig-webhook).
- *Jeton sur les API d'action.* L'API de blocage et l'isolateur exigent aussi un jeton.
- *Moindre privilège.* L'isolateur passe par un proxy de socket Docker qui n'autorise que les réseaux ; n8n n'a aucun accès à Docker.
- *Ports locaux.* Toutes les interfaces publiées écoutent sur `127.0.0.1` uniquement.
- *TLS au proxy* (TLS 1.2 et 1.3) et en-têtes de sécurité ; version du serveur masquée.
- *Secrets hors du dépôt.* Les jetons et clés sont générés dans des fichiers ignorés par Git ; les mots de passe par défaut des comptes de l'indexer Wazuh ont été changés.

#capture("/docs/screenshots/112-webhook-auth-pass.png",
  [Authentification des webhooks n8n (24/10/2026)],
  detail: [Les quatre webhooks refusent un appel sans jeton ou avec un mauvais jeton (403) ; seul le bon jeton est accepté (200).]) <fig-webhook>

#limite[Le jeton est partagé par tous les appelants et circule en clair entre conteneurs (HTTP interne). Le compte Cassandra de TheHive garde son mot de passe par défaut ; aucun port de Cassandra n'est publié sur l'hôte.]

== Vulnérabilités des images

Les images ont été analysées avec Trivy le 25/10/2026 (gravités critique et élevée). Le @tab-vulns reprend le rapport du dépôt.

#let lignes-vuln = facts.vulnerabilities.rows.map(l => l.split("|").map(c => c.trim()).filter(c => c != ""))
#figure(caption: [Vulnérabilités critiques et élevées par image (Trivy, 25/10/2026).],
  table(columns: (auto, auto, auto, auto, auto, auto, 1fr),
    table.header[Service][Système][Fin de support][Critiques][Élevées][Avec correctif][Exposition],
    ..lignes-vuln.map(c => ([#c.at(0)], [#c.at(2)], [#c.at(3)], [#c.at(4)], [#c.at(5)], [#c.at(6)], [#c.at(7).replace("->", "→").replace(";", " ").trim()])).flatten()
  )) <tab-vulns>

Le plan de remédiation (`docs/vulnerability-remediation-plan.md`) classe les actions par priorité : reconstruire le proxy (seule image exposée), puis l'isolateur, et accepter le risque pour DVWA, vulnérable par conception, sous réserve de validation par le RSSI. *Ce plan est planifié, pas encore exécuté.*

== Contrôles administratifs

Les contrôles ne sont pas seulement techniques. Le projet applique aussi des règles de fonctionnement :
- *Régression avant chaque version* : la suite complète de #run.results.len() tests est rejouée et son rapport est versionné.
- *Décisions écrites* : les choix structurants sont consignés dans des ADR ; les limites connues dans `docs/known-limitations.md`.
- *Gestion des versions* : version sémantique, journal des modifications, une étiquette Git par version.
- *Audit en lecture seule* : `scripts/soc-audit.sh` vérifie la santé des services, l'écart entre le dépôt et la configuration en service, et l'absence de secrets.
- *Traçabilité* : chaque décision automatique est journalisée avec les faits envoyés au modèle, sa décision brute, la décision finale, les garde-fous déclenchés et le coût.
- *Acceptation de risque* : le risque résiduel de DVWA est documenté et soumis à la validation du RSSI.
