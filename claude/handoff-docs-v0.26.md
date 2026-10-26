# HANDOFF : phase documents (rapport Typst, diagrammes) — Projet SOC Efrei — état au 26/10/2026 (v0.28.0)

Lecture dans cet ordre : ce fichier (il prime), puis `claude/handoff-etat-projet.md` (règles de travail et pièges, état technique arrêté à v0.13.0 donc partiellement périmé), `claude/analyse-note-technique-v1.md` (tableau « cible → réalisé »), `Cours_Efrei_SOC_M2.pptx` (exigences). Ne rien affirmer qui ne soit lu dans le dépôt ou mesuré.

## 1. Mission et calendrier
- Ayoub BOUKADRE, M2 Cybersécurité & IA, EFREI, groupe de 3 (Abdelhak chef de projet, Hassan). Projet 3 « protection applicative » du cours « SOC pour une ambassade » (M. Fries) + complément IA.
- **Technique terminé** (tag v0.28.0, régression de 22 tests verte, 26/10/2026). Reste : documents, diagrammes, README, démo, vidéo.
- Dates : maquette 1/12, documents + soutenance 4/12. Gel technique visé 20/11.
- La note technique v1.0 (cible) a été rendue le 02/10 ; il n'y aura pas de v2. Le rapport décrit le **réalisé** et reprend le tableau « cible → réalisé » avec les ADR.
- Livrable école : PDF produits avec Typst (captures, diagrammes, tableaux) ; le nombre de documents (un ou trois) reste à décider avec l'utilisateur, voir `claude/protocole-audit-nouvelle-conversation.md`. Ils doivent contenir les données des captures déjà prises et tous les emplacements (chemins) utiles.

## 2. Règles de travail (obligatoires)
- Français, direct, concis. Pour chaque étape : commandes exactes, critère de validation, ligne MITRE si pertinent, ligne CV, prochaine action en une ligne.
- L'utilisateur colle les sorties. Ne jamais prétendre avoir exécuté un test ni affirmer un résultat non mesuré ; marquer « non vérifié ».
- **Commits sans aucune mention d'IA** : `git log -1 --format=%B | grep -ciE 'co-authored|claude'` doit afficher 0. Conventional Commits, SemVer, CHANGELOG, tag annoté par version.
- Captures : seulement pour un résultat final demandé par le projet, proposées après validation des sorties, nommées `docs/screenshots/NN-slug.png`, avec ce qu'il faut encadrer (rouge, jaune, vert). Pas de captures de debug.
- Diagrammes : un par un, avec Nano Banana. Chaque diagramme livre le nom complet `docs/diagrams/NN-nom.png` et son prompt complet versionné dans `docs/diagrams/prompts/`. Pas de logos de marques.
- Aucun secret dans Git ni dans le chat (clés TheHive, Gemini, Anthropic, jetons X-SOC-Token). Noms de variables : `N8N_WEBHOOK_TOKEN`, `BLOCK_API_TOKEN` (dans `infra/.env`), `ANTHROPIC_API_KEY`, `THEHIVE_API_KEY` (dans `.env`, ignoré par Git).
- Scripts : patchs Python avec `assert`, jamais `sed -i` sur un fichier monté en bind, jamais `cscli decisions delete --all`. Tests d'attaque uniquement dans le laboratoire isolé.
- Priorité : exigences du cours d'abord ; tout ce qui améliore surtout le dépôt personnel (CI GitHub Actions, T6, T8, remédiation des images) après les documents.
- Dashboard : un collecteur (`./scripts/soc-dashboard.sh`) doit être relancé après toute modification de `collect.py`.

## 3. Livrables attendus par le cours (slides 47 et 54)
1. Note technique (stratégie, solutions, organisation) : **faite en v1 le 02/10**.
2. HLD/LLD : architecture technique, règles de détection, playbook de réponse, indicateurs et dashboard.
3. Dossier de test démontrant la remédiation des évènements redoutés.
4. Maquette présentée à la soutenance (1/12) : réalisée en Docker ; la validation de ce choix par l'enseignant n'est pas documentée (voir 16.4).
5. Slide 47 marque « à faire » : support de réunion de lancement, DAT, plan de test. Aussi listés : plan d'assurance qualité et sécurité, dossier technique d'installation et d'exploitation.
6. Complément IA (bonus) : aide au diagnostic, valeur ajoutée de l'IA sans hallucination.

## 4. Architecture réalisée (tout en Docker, hôte Ubuntu)
- Réseaux Docker réels (relevés le 26/10/2026 par `scripts/diagram-sources.py`, voir `sources-diagrammes.md`) : `soc-edge-net` (kali, proxy) ; `soc-app-net` (proxy, dvwa, crowdsec, clamav, n8n, isolator, thehive, manager, indexer et dashboard Wazuh) ; `soc-quarantine-net` (interne ; au repos seul le manager Wazuh y est attaché, dvwa y est déplacé lors d'une isolation) ; `soc-docker-api-net` (interne ; socket-proxy et isolator) ; `thehive_thehive-net` (thehive, cassandra, elasticsearch). Seuls `soc-quarantine-net` et `soc-docker-api-net` sont internes (sans accès Internet). Équivalence avec la note v1 (VLAN OPNsense) : voir `claude/analyse-note-technique-v1.md`.
- Services : proxy nginx (agent Wazuh, TLS 443 publié sur 8444, HTTP 8080, API de blocage :9000, purge TTL), DVWA (agent Wazuh, Debian 9.5, vulnérable par conception), CrowdSec (WAF par scénarios sur les journaux nginx, pas d'AppSec : ADR 0001), ClamAV (clamd TCP 3310), Wazuh 4.14.8 (manager, indexer, dashboard), n8n 2.41.6 (workflows « SOC - Blacklist IP » et « soc-ai-triage »), TheHive 5.8.1, isolateur (API :9100) + proxy de socket Docker, Kali (profil `attack`).
- Chaîne : détection (CrowdSec, Wazuh règles 1001xx/1002xx) → Active Response du manager ou notification HTTP CrowdSec → n8n blocage IP (API du proxy) → triage IA (CTI locale CrowdSec, Gemini 3.8 Flash, garde-fous, repli Haiku 5.5) → isolation éventuelle de DVWA → journal des décisions → alerte TheHive.
- Réponse : blocage de l'IP immédiat, triage IA ensuite ; l'impact système prouvé impose l'isolation (règles 100200, 100201, 100203, 100204).
- Dashboard HTML en lecture seule (`dashboard/`, port 8090 local), architecture animée pilotée par `dashboard/paths.json` (11 scénarios, 4 catégories) et contrôlée par `dashboard/verify_paths.py`.

## 5. Scénarios, règles et mesures (passage run-all 22/22 du 26/10/2026 ; dernier rapport vert dans `docs/test-runs/` et `docs/report/facts.json`)
| Scénario | Détection | Réponse | MITRE | Mesure |
|---|---|---|---|---|
| Brute force | Wazuh 100100/100101 | blocage IP | T1110.001 | bloquée après 6 tentatives, 3 s |
| XSS | CrowdSec `http-xss-probbing` (+ copie Wazuh 100111) | blocage IP | T1190 | 403 constaté |
| Injection SQL (évasions) | CrowdSec `soc/http-sqli-probing` | blocage IP | T1190 | 3 s ; en HTTPS 2 s |
| Injection de commande | CrowdSec `soc/http-cmdi-probing` | blocage IP | T1190 | 403 constaté |
| Upload + webshell | FIM Wazuh 100200 (corrélation 180 s avec 100102) | blocage + isolation | T1190, T1505.003 | 7 s |
| Malware (EICAR) | ClamAV, Wazuh 100203 | blocage + isolation | T1105, T1505.003 | 9 s |
| Reverse shell | Wazuh 100201 (`ss`, 5 s) | isolation (sans IP) | T1059.004 | 9 s |
| Flood HTTP | CrowdSec `soc/http-flood` (+ 100112) | blocage IP | T1499.002 | 3 s |
| DoS avec impact 5xx | Wazuh 100103 puis 100204 | blocage + isolation | T1499 | 12 s |
| Slowloris | `conn-count.sh`, Wazuh 100205 | blocage IP | T1499.002 | 6 s, connexions sous le seuil en 11 s |
Autres tests de la régression de 22 : API de blocage, API d'isolation, TTL des blocages, complétude des journaux, trafic légitime, authentification des webhooks, TLS, lien WAF vers SIEM, cohérence des trajets, délai de notification, corrélation WAF puis impact (waf-impact).

## 6. KPI (slide 15) et valeurs mesurées
- Alertes mal qualifiées (production) : 0 sur 16 cas (banc A/B/C), cible < 10 %.
- Faux positifs : 0 sur 22 requêtes légitimes (une seule IP source, un scénario de navigation). 0 sur n est compatible avec un taux réel jusqu'à environ 14 %. Cible < 20 %.
- Réponse automatique : médiane et fourchette en secondes dans `facts.json` (champ measures, délais `resp_s` des scénarios dont le verdict les contient ; `crowdsec-link` exclu) ; cible < 15 min.
- Logs collectés : 101 sur 101 événements témoins (règle 100300), un chemin d'URL, environ 4 requêtes par seconde.
- Délai de notification : détection → alerte TheHive ; valeurs exactes du dernier passage vert dans `facts.json` (`measures.metrics_by_test.notify-delay`). **Aucune notification sortante vers le RSSI.**
- Tests de régression : 22 sur 22 au dernier passage vert (voir `facts.json`).
- Mesurés par script et affichés sur le dashboard avec source et date ; les cibles du cours sont des exigences, pas des mesures.

## 7. IA
- Modèle principal : Gemini 3.8 Flash (plafond 30 appels par heure, anonymisation des IP avant envoi, garde-fous déterministes, repli statique). Repli : Haiku 5.5 si Gemini échoue (nœuds `Décider repli`, `Appel Haiku`, `Convertir Haiku`), même nœud `Garde-fous`, champ `ai_model` et coût par modèle au journal.
- Banc de mesure sur 16 cas annotés avant la mesure : règles seules 13/16, Gemini brut 15/16, Gemini production 16/16. Variante D : Haiku brut 15/16, Haiku production 15/16. Décision brute identique entre les deux modèles sur 15 cas sur 16.
- C15 : Haiku choisit `block_ip` 3 fois sur 3, l'attendu est `escalate_human`, le garde-fou de production ne le corrige pas. Gemini a varié entre passages sur ce cas.
- Ancrage (`grounded=false`) : 4 sur 16 pour chaque modèle, un seul cas commun. Pour Haiku, l'indicateur constant est `ungrounded_number:24` (durée « 24 h » proposée par le modèle). Aucune preuve que Haiku hallucine moins. Un seul passage par cas : aucune conclusion statistique.
- Coût : Haiku environ 0,001 $ par alerte (0,10 $ et 0,50 $ par million de tokens, d'après le relevé de l'utilisateur) ; Gemini environ 0,0024 $ sur le même cas (prix du workflow). Indicatif.
- Anomalie non élucidée : brute force, deux appels d'Active Response mais une seule entrée au journal (hypothèse non prouvée : écritures concurrentes des données statiques n8n).

## 8. Sécurité et durcissement
- Jetons `X-SOC-Token` sur les webhooks n8n, API de blocage et d'isolation, TLS au proxy, en-têtes de sécurité, mots de passe de l'indexer Wazuh changés, droits du dossier d'alertes durcis (755), expiration automatique des blocages (15 min).
- Audit Trivy du 25/10/2026 (`docs/vulnerability-report.md`) : DVWA Debian 9.5 sans support (270 critiques, 579 élevées, risque accepté, aucun port publié) ; proxy Debian 12.11 (11 critiques, 171 élevées, 88 corrigibles sur 182) ; isolateur Alpine 3.22.6 (10 élevées, toutes corrigibles). Plan de remédiation dans `docs/vulnerability-remediation-plan.md` : **planifié, non exécuté**.
- ADR 0001 : WAF par scénarios CrowdSec sans AppSec (AppSec non installé).
- T6 : le mot de passe Cassandra de TheHive est celui par défaut (aucun port publié). Reporté.

## 9. Limites à citer honnêtement (détail : `docs/known-limitations.md`)
XSS lent non détecté (seau capacité 5, fuite 1 s) ; détection après coup (environ 300 requêtes passent lors du flood) ; une seule IP source dans le test de faux positifs ; complétude mesurée sur un seul chemin sans rafale ; 776 événements « reçus mais non traités » sans explication ; durées d'étape de l'architecture animée estimées ; un second fournisseur d'IA externe reçoit des faits anonymisés (argument RGPD) ; décision CrowdSec locale de 4 h non supprimée à l'expiration du blocage.

## 10. Captures
- La liste exacte des captures est dans `docs/report/facts.json` (champ screenshots, avec le commit d'ajout de chacune). Repères : 108 (run-all), 109 et 110 (SQLi), 111 (TLS), 112 à 114 (authentification des webhooks), 115 (alerte TheHive avec CTI), 116 (tableau de bord à six cartes, refaite le 25/10), 117 (couverture MITRE), 118 (fiche attaquant), 119 (architecture animée), 120 (corrélation critique dans le fil d'incidents, prise le 26/10). La 121 (fiche TheHive de la corrélation) n'a pas été prise.
- Numéro 45 absent (trou à documenter ; les suffixes comme `61a`, `61b`, `02b` sont normaux). Le contenu des captures 1 à 107 n'est pas décrit ici : lire les images.
- Chaque capture du rapport doit avoir une légende qui reprend les données visibles (chiffres, règles, délais), vérifiées sur l'image.

## 11. Diagrammes à produire (SUPERSEDÉ par `claude/protocole-diagrammes.md` : familles P parcours et A architecture)
Un par un, nom `docs/diagrams/NN-nom.png`, prompt dans `docs/diagrams/prompts/NN-nom.md`.
1. Architecture d'ensemble (réseaux Docker, zones, flux).
2. Chaîne détection → réponse (séquence, avec les délais mesurés).
3. Pipeline IA dans n8n (CTI, anonymisation, Gemini, repli Haiku, garde-fous, journal, TheHive).
4. Isolation d'un serveur (réseau applicatif vers quarantaine, ordre garanti).
5. Collecte des journaux et corrélation (nginx, agents, Wazuh, règle témoin).
6. Couverture MITRE ATT&CK des scénarios.
7. Équivalence VLAN de la note v1 et réseaux Docker.
8. Organisation du projet et phases (voir la famille P du protocole des diagrammes).

## 12. Structure proposée du rapport Typst (SUPERSEDÉE par la section 16.6)
Fiche, synthèse, contexte et risques, architecture réalisée et tableau « cible → réalisé », stratégie de détection (11 scénarios, MITRE), réponse et playbook, IA (méthode, banc A/B/C/D, limites), indicateurs et KPI (slide 15), plan et dossier de test (régression, mesures), sécurité et vulnérabilités, ADR, limites, organisation et RACI réel (à confirmer avec les coéquipiers, ne pas inventer), installation et exploitation, annexes (règles, trajets, tableaux A/B).
Typst : vérifier `command -v typst`. Source dans `docs/report/` (à créer), sortie PDF, images en chemins relatifs vers `docs/screenshots` et `docs/diagrams`. Reprendre la charte visuelle de la note v1 si fournie.

## 13. Reste technique, optionnel, après les documents
Remédiation des images (`apt-get upgrade` du proxy, reconstruction de l'isolateur, rescan, run-all) ; T6 ; scripts de démarrage reproductibles ; CI GitHub Actions ; notification sortante vers le RSSI ; démo ouverte à la classe (IP source vue par nginx non mesurée) ; nettoyage des alertes TheHive de test (`ab-eval`, `cti-test-*`, `haiku-test-*`, `[TEST]`) **avant la démo**.

## 14. Démarrage dans la nouvelle conversation
Premier message : voir `claude/protocole-audit-nouvelle-conversation.md` (audit obligatoire avant toute rédaction). Les fichiers de passation et de sources sont à la racine du Projet ou dans `claude/` (même nom).



## 15. Faits ajoutés le 25/10/2026 (fin de la phase technique)
- **Incident TheHive** : une clé d'API périmée dans le credential n8n `TheHive-API-key` a fait échouer toutes les créations d'alertes (`http_401`) pendant un passage dont 20 tests sur 21 restaient verts ; seul `notify-delay` l'a détecté. Corrigé le même jour. Aucune reprise automatique des alertes manquées (voir `docs/known-limitations.md`). Cause du renouvellement de la clé non prouvée.
- **Faits du rapport** : `docs/report/facts.json`, généré par `scripts/report-facts.py` (à relancer après tout `run-all`). Le rapport lit ce fichier et ne recopie aucun chiffre.
- **Grille de notation** : LUE le 25/10/2026 dans `Cours_Efrei_SOC_M2.pdf` (dans le Projet). Voir la section 16, qui prime sur la section 12.
- **Rôles** : l'utilisateur a tout réalisé seul (171 commits sur 171). Il veut présenter le travail en trois lots (Red, Blue, IA et intégration). Écrire lots, tâches et preuves ; la colonne Réalisé par ne contient que des faits ; ne jamais attribuer à Abdelhak ou Hassan un travail non confirmé par eux (section 16.7).
- **Typst** : non installé au 25/10, choisir et vérifier la méthode d'installation.
- **Note v1** : plus à aligner (décision de l'utilisateur) ; section optionnelle « Écarts avec la note du 02/10 ».
- **Capture 116** : refaite le 25/10 avec les six cartes ; la 120 (corrélation critique) a été prise le 26/10.

- **v0.27.0 (26/10/2026)** : garde-fou `impact_proven_raises_severity` (impact système prouvé : gravité au moins high, décision inchangée) ; références de credentials n8n versionnées dans `response/n8n/*.json` (id et nom, aucun secret), un import depuis le dépôt conserve les credentials (vérifié par un test TheHive et par run-all 21/21) ; tableau de bord final (pastille de santé des alertes TheHive sur les 10 dernières décisions réelles, barre Haiku, garde-fous lisibles) ; capture 116 finale du 25/10.
- **v0.28.0 (26/10/2026)** : corrélation WAF puis impact système en moins de 3 minutes dans n8n (ADR 0002, test `waf-impact`), régression de 22 tests ; le test de bout en bout a révélé un défaut que 14 tests unitaires ne voyaient pas (les impacts sans IP arrivent avec `force: true`). Pendant une régression, les impacts qui suivent une détection WAF sont aussi critiques (limite dans l'ADR).
- **Écarts encore ouverts** : aucun EDR ; efficacité de la CTI non mesurée ; rôles des coéquipiers à confirmer ; choix Docker de la maquette à faire valider ; alertes TheHive de test à supprimer avant la démo.

## 16. Grille de notation, exigences du projet 3 et plan du rapport (lu dans le PDF du cours le 25/10/2026)
Source : `Cours_Efrei_SOC_M2.pdf`. Citer les slides par leur titre, pas par leur numéro.

### 16.1 Partie 1, rédaction du PoC (rendu collectif à domicile, 20 points)
- Analyse des besoins en sécurité (menaces, besoins de l'organisation), en prenant en compte l'EDR et la CTI : 5
- Stratégie de sécurité (cohérence avec les besoins, bonnes pratiques), en prenant en compte l'EDR et la CTI : 5
- Contrôles de sécurité (techniques et administratifs, pertinence, efficacité), en prenant en compte l'EDR et la CTI : 5
- Suivi et évaluation (indicateurs, méthodes), en prenant en compte l'EDR, la CTI et l'impact de leurs efficacités respectives : 3
- Qualité de la rédaction (analyse, synthèse, orthographe ; cadre législatif, réglementaire et normatif appliqué à la formalisation des risques et des recommandations) : 2

### 16.2 Partie 2, soutenance (collectif, en centre d'examen, 20 points)
Plan de présentation et support sans fautes (4) ; justification et argumentation des choix, démonstration pertinente et fonctionnelle (6) ; posture professionnelle et vocabulaire (4) ; discours organisé et vulgarisé pour un décideur non technique (6). Bonification pour le complément de projet (IA).

### 16.3 Planning (version CSC1, celle de l'utilisateur)
Note solution cible le 2/10 (faite) ; mise en oeuvre de la maquette jusqu'au 30/11 ; présentation de la maquette le 1/12 ; fourniture des documents (HLD/LLD et plan de test) et soutenance le 4/12. Le PDF contient aussi un planning CSC2 aux dates différentes.

### 16.4 Exigences du projet 3 (texte du cours)
- 7 événements redoutés, attendu : détecter, couper l'IP, isoler le serveur si impact système.
- Composants : WAF open source du type CrowdSec AppSec, reverse proxy avec déchiffrement à la volée (HTTP d'abord, HTTPS ensuite), DVWA.
- Le WAF reste en détection (pas de blocage). Une alerte critique est montée si une détection WAF et l'exécution d'une commande système sur le serveur ont lieu dans les 3 minutes.
- IMPLÉMENTÉE le 26/10/2026 dans n8n (ADR 0002, test de bout en bout `waf-impact`) : détection CrowdSec puis impact système (100200, 100201, 100203, 100204) en moins de 3 minutes, gravité critique ; corrélation temporelle sans lien d'IP pour le reverse shell ; ce n'est PAS une règle composite Wazuh (choix justifié dans l'ADR).
- La réponse réelle bloque l'IP dès la détection (réversible, expiration à 15 minutes) et n'isole que sur impact prouvé : à expliquer par rapport à « WAF en détection » (ADR 0001 et playbook).
- Maquette attendue sur VMware, VirtualBox ou Proxmox avec des OVA ; la maquette réalisée est en Docker : écrire l'ADR. La validation du choix Docker par l'enseignant n'est pas documentée dans le dépôt (à confirmer).

### 16.5 Points de la grille à traiter explicitement
- CTI : réalisée (API locale CrowdSec, bouncer dédié, fait ajouté à l'alerte TheHive). Efficacité isolée NON mesurée. Une lecture sans appel d'API est possible (champ `cti` par cas dans `tests/ai/results/ab_*.json`) ; une ablation avec et sans CTI coûterait des appels Gemini.
- EDR : AUCUN EDR déployé. L'agent Wazuh fait du HIDS (journaux, FIM, commandes planifiées, Active Response). Ne pas le présenter comme un EDR : décrire l'écart, ce qu'un EDR apporterait, et la recommandation pour la production.
- Cadre législatif, réglementaire, normatif : le cours cite RGPD, LPM, ISO 27001, NIS2. Argument RGPD existant : anonymisation des IP avant envoi à des LLM externes (deux fournisseurs). Vérifier toute référence sur une source officielle avant de la citer.
- Démonstration : script de démo avec pré-vérifications, version vulgarisée pour un décideur non technique, nettoyage des alertes de test TheHive avant.

### 16.6 Structure du rapport alignée sur la grille (remplace la section 12)
1 Fiche et synthèse pour décideur ; 2 Analyse des besoins (contexte, risques, 7 événements, MITRE, EDR et CTI) [5] ; 3 Stratégie (défense en profondeur, choix et ADR, alternatives écartées, EDR et CTI) [5] ; 4 Contrôles mis en oeuvre (architecture réalisée et tableau cible vers réalisé, détection, réponse, IA, playbook, sécurité du SOC, vulnérabilités) [5] ; 5 Suivi et évaluation (KPI du cours, dashboard, plan et dossier de test, banc IA, limites, impact CTI et EDR) [3] ; 6 Cadre législatif, réglementaire et normatif ; 7 Organisation et lots Red, Blue, IA ; 8 Installation et exploitation ; annexes. Qualité de rédaction [2] : relecture orthographique obligatoire.

### 16.7 Rôles : la vérité d'abord
171 commits sur 171 sont de l'utilisateur ; une seule source d'attaque dans le journal nginx. La note v1 rendue place Abdelhak en chef de projet et Hassan sur XSS et upload (voir `claude/analyse-note-technique-v1.md`) : ne pas la contredire sans l'expliquer. Présentation retenue : trois lots (Red : scénarios d'attaque et preuves de détection ; Blue : règles, corrélation, playbook, qualification ; IA et intégration : n8n, TheHive, dashboard, CTI, banc de mesure), chacun avec tâches ciblées, livrables et preuves. Réalisé par = les personnes qui l'ont réellement fait. Pour les coéquipiers, proposer des contributions courtes et vérifiables (exécution indépendante des scripts d'attaque avec journaux joints ; relecture écrite du playbook et du dossier de test), puis les citer seulement si elles ont eu lieu.

### 16.8 Fichier à ajouter au Projet
`Note_technique_SOC_Scenario3_EFREI_v2.pdf` est dans les fichiers du Projet (charte graphique ; son contenu est la cible rendue le 02/10).

## Annexe générée le 2026-10-26 01:27 UTC (lue dans le dépôt)

### Tags et derniers commits
v0.23.0
v0.24.0
v0.25.0
v0.26.0
v0.27.0
v0.28.0

f966612 docs: ADR 0002 corrigé, passation à jour (22 tests), notify-delay strict, sources du rapport regroupées
3720315 feat(ai): corrélation critique détection WAF puis impact système en moins de 3 minutes (v0.28.0)
cb17545 feat(ai): impact prouvé relève la gravité à high, références de credentials n8n versionnées (v0.27.0)
c87c9e0 docs: capture finale du tableau de bord (six cartes, pastille TheHive)
31c7f5c feat(dashboard): pastille des alertes TheHive, barre Haiku, garde-fous lisibles, grille MITRE à six colonnes
f8252c2 fix(dashboard): grille de six cartes, médiane du délai de réponse, libellé des tests calculé
965add4 docs: grille de notation et plan du rapport dans la passation, capture du dashboard à six cartes
ce028a4 feat(tests): délai de notification validé (21 tests), faits du rapport générés, passation de la phase documents
1c7642b docs: fichier de passation pour la phase documents (rapport Typst, diagrammes)
756cf58 test(security): délai de notification détection vers alerte TheHive, intégré à run-all (21 tests) et au tableau de bord
907cd48 feat(dashboard): carte Logs collectés, complétude des journaux dans run-all (20 tests), rapport de régression du 25/10
139d512 test(security): complétude des journaux par règle témoin 100300 (KPI logs 100 %)

### Dernier rapport de régression
# Dernière régression : 20261026-013304

PASS 22 · FAIL 0 · SKIP 0

| Test | Scénario | MITRE | Statut | Durée (s) | Verdict |
|---|---|---|---|---|---|
| block-api | API de blocage | - | PASS | 1 | PASS blocklist vide |
| isolator-api | API d'isolation | - | PASS | 14 | PASS restauration repetee |

### Captures
127 fichiers, dernier numéro 120-dashboard-correlation-critique.png ; liste complète dans `docs/report/facts.json`.
