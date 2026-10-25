# HANDOFF : phase documents (rapport Typst, diagrammes) — Projet SOC Efrei — état au 25/10/2026

Lecture dans cet ordre : ce fichier (il prime), puis `claude/handoff-etat-projet.md` (règles de travail et pièges, état technique arrêté à v0.13.0 donc partiellement périmé), `claude/analyse-note-technique-v1.md` (tableau « cible → réalisé »), `Cours_Efrei_SOC_M2.pptx` (exigences). Ne rien affirmer qui ne soit lu dans le dépôt ou mesuré.

## 1. Mission et calendrier
- Ayoub BOUKADRE, M2 Cybersécurité & IA, EFREI, groupe de 3 (Abdelhak chef de projet, Hassan). Projet 3 « protection applicative » du cours « SOC pour une ambassade » (M. Fries) + complément IA.
- **Technique terminé** (v0.25.0 + 1 commit de version à venir). Reste : documents, diagrammes, README, démo, vidéo.
- Dates : maquette 1/12, documents + soutenance 4/12. Gel technique visé 20/11.
- La note technique v1.0 (cible) a été rendue le 02/10 ; il n'y aura pas de v2. Le rapport décrit le **réalisé** et reprend le tableau « cible → réalisé » avec les ADR.
- Livrable école : **un PDF Typst** (captures, diagrammes, tableaux). Il doit contenir les données des captures déjà prises et tous les emplacements (chemins) utiles.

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
4. Maquette (Docker, validée par le professeur) présentée à la soutenance.
5. Slide 47 marque « à faire » : support de réunion de lancement, DAT, plan de test. Aussi listés : plan d'assurance qualité et sécurité, dossier technique d'installation et d'exploitation.
6. Complément IA (bonus) : aide au diagnostic, valeur ajoutée de l'IA sans hallucination.

## 4. Architecture réalisée (tout en Docker, hôte Ubuntu)
- Réseaux : `soc-edge-net` (Kali, proxy), `soc-app-net` (proxy, DVWA, Wazuh, CrowdSec, n8n, TheHive), `soc-quarantine-net` (interne, sans Internet). Équivalence avec la note v1 (VLAN OPNsense) : voir `claude/analyse-note-technique-v1.md`.
- Services : proxy nginx (agent Wazuh, TLS 443 publié sur 8444, HTTP 8080, API de blocage :9000, purge TTL), DVWA (agent Wazuh, Debian 9.5, vulnérable par conception), CrowdSec (WAF par scénarios sur les journaux nginx, pas d'AppSec : ADR 0001), ClamAV (clamd TCP 3310), Wazuh 4.14.8 (manager, indexer, dashboard), n8n 2.41.6 (workflows « SOC - Blacklist IP » et « soc-ai-triage »), TheHive 5.8.1, isolateur (API :9100) + proxy de socket Docker, Kali (profil `attack`).
- Chaîne : détection (CrowdSec, Wazuh règles 1001xx/1002xx) → Active Response du manager ou notification HTTP CrowdSec → n8n blocage IP (API du proxy) → triage IA (CTI locale CrowdSec, Gemini 3.8 Flash, garde-fous, repli Haiku 5.5) → isolation éventuelle de DVWA → journal des décisions → alerte TheHive.
- Réponse : blocage de l'IP immédiat, triage IA ensuite ; l'impact système prouvé impose l'isolation (règles 100200, 100201, 100203, 100204).
- Dashboard HTML en lecture seule (`dashboard/`, port 8090 local), architecture animée pilotée par `dashboard/paths.json` (11 scénarios, 4 catégories) et contrôlée par `dashboard/verify_paths.py`.

## 5. Scénarios, règles et mesures (passage run-all 20/20 du 25/10/2026)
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
Autres tests de la régression de 21 : API de blocage, API d'isolation, TTL des blocages, complétude des journaux, trafic légitime, authentification des webhooks, TLS, lien WAF vers SIEM, cohérence des trajets, délai de notification. Le 21e (`notify-delay`) n'est validé que si le dernier run-all le confirme (voir l'annexe).

## 6. KPI (slide 15) et valeurs mesurées
- Alertes mal qualifiées (production) : 0 sur 16 cas (banc A/B/C), cible < 10 %.
- Faux positifs : 0 sur 22 requêtes légitimes (une seule IP source, un scénario de navigation). 0 sur n est compatible avec un taux réel jusqu'à environ 14 %. Cible < 20 %.
- Réponse automatique : 2 à 14 s (médiane 6 s sur 7 scénarios mesurables), cible < 15 min.
- Logs collectés : 101 sur 101 événements témoins (règle 100300), un chemin d'URL, environ 4 requêtes par seconde.
- Délai de notification : médiane 7,6 s, maximum 8,3 s sur 9 alertes (détection → alerte TheHive). **Aucune notification sortante vers le RSSI.**
- Tests de régression : 20 sur 20 au passage du 25/10 (le 21e à valider).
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
- La liste exacte, avec nombre et dernier numéro, est dans l'annexe générée plus bas. Dernières captures connues : 108 (run-all), 109 et 110 (SQLi), 111 (TLS), 112 à 114 (authentification des webhooks), 115 (alerte TheHive avec CTI), 116 (dashboard, vue d'ensemble, à refaire avec les 6 cartes), 117 (couverture MITRE), 118 (fiche attaquant). La 119 (architecture animée) est proposée : vérifier son existence.
- Trou 44 → 46 à documenter. Le contenu des captures 1 à 107 n'est pas décrit ici : lire les images.
- Chaque capture du rapport doit avoir une légende qui reprend les données visibles (chiffres, règles, délais), vérifiées sur l'image.

## 11. Diagrammes à produire (proposition, à valider)
Un par un, nom `docs/diagrams/NN-nom.png`, prompt dans `docs/diagrams/prompts/NN-nom.md`.
1. Architecture d'ensemble (réseaux Docker, zones, flux).
2. Chaîne détection → réponse (séquence, avec les délais mesurés).
3. Pipeline IA dans n8n (CTI, anonymisation, Gemini, repli Haiku, garde-fous, journal, TheHive).
4. Isolation d'un serveur (réseau applicatif vers quarantaine, ordre garanti).
5. Collecte des journaux et corrélation (nginx, agents, Wazuh, règle témoin).
6. Couverture MITRE ATT&CK des scénarios.
7. Équivalence VLAN de la note v1 et réseaux Docker.
8. Organisation du projet et phases (v0.1 à v0.25).

## 12. Structure proposée du rapport Typst
Fiche, synthèse, contexte et risques, architecture réalisée et tableau « cible → réalisé », stratégie de détection (11 scénarios, MITRE), réponse et playbook, IA (méthode, banc A/B/C/D, limites), indicateurs et KPI (slide 15), plan et dossier de test (régression, mesures), sécurité et vulnérabilités, ADR, limites, organisation et RACI réel (à confirmer avec les coéquipiers, ne pas inventer), installation et exploitation, annexes (règles, trajets, tableaux A/B).
Typst : vérifier `command -v typst`. Source dans `docs/report/` (à créer), sortie PDF, images en chemins relatifs vers `docs/screenshots` et `docs/diagrams`. Reprendre la charte visuelle de la note v1 si fournie.

## 13. Reste technique, optionnel, après les documents
Remédiation des images (`apt-get upgrade` du proxy, reconstruction de l'isolateur, rescan, run-all) ; T6 ; scripts de démarrage reproductibles ; CI GitHub Actions ; notification sortante vers le RSSI ; démo ouverte à la classe (IP source vue par nginx non mesurée) ; nettoyage des alertes TheHive de test (`ab-eval`, `cti-test-*`, `haiku-test-*`, `[TEST]`) **avant la démo**.

## 14. Démarrage dans la nouvelle conversation
Premier message : « Lis `claude/handoff-docs-v0.26.md`, son annexe, puis `claude/handoff-etat-projet.md`. Commence par vérifier l'installation de Typst et propose le plan du rapport. »

]633;E;echo '## Annexe générée le '"$(date -u +%F\\ %H:%M)"' UTC (lue dans le dépôt)';97ecdf1e-16fd-4f45-a181-733e6ebbe453]633;C## Annexe générée le 2026-10-25 18:24 UTC (lue dans le dépôt)

### Tags et derniers commits
v0.18.0
v0.19.0
v0.20.0
v0.21.0
v0.22.0
v0.23.0
v0.24.0
v0.25.0

756cf58 test(security): délai de notification détection vers alerte TheHive, intégré à run-all (21 tests) et au tableau de bord
907cd48 feat(dashboard): carte Logs collectés, complétude des journaux dans run-all (20 tests), rapport de régression du 25/10
139d512 test(security): complétude des journaux par règle témoin 100300 (KPI logs 100 %)
f215d23 docs(security): plan de remédiation des images, indicateurs d'ancrage stockés par le banc de mesure
27d01e5 docs(security): audit Trivy des images (rapport reproductible), ADR WAF par scénarios sans AppSec
2862d77 docs: comparaison Gemini/Haiku, limites (C15, ancrage, coût), CHANGELOG 0.24.0
2752351 feat(ai): variante D (Haiku) du banc de mesure, comparateur Gemini/Haiku, source et date sur les cartes, journal relu toutes les 30 s
9a46695 docs: CHANGELOG 0.23.0, rapport de régression 19 tests
f7bbda5 feat(ai): repli Haiku 5.5 si Gemini échoue (conversion testée, coût par modèle au journal), contrôles de chaîne
c723d92 feat(proxy): expiration automatique des blocages (TTL 15 min), test block-ttl intégré à run-all
4f0e9a2 test: SQLi en HTTPS, tests 07/08 vers la bibliothèque, listes d'impact contrôlées, droits du dossier d'alertes
e613ae7 feat(dashboard): ligne « Mesuré » sous les étapes de l'architecture animée, capture
f012a5d docs: CHANGELOG 0.22.0
087256f test: contrôle de cohérence des trajets dans run-all (17 tests), XSS envoyé en parallèle (seau à fuite 1 s)
8a839ea feat(dashboard): architecture animée validée par trace réelle (trajets par scénario, contrôle automatique, mesures)

### État Git
 M docs/test-runs/latest.md
?? claude/
?? docs/test-runs/run-20261025-190802.json

### Captures (nombre, dernier numéro, liste)
126
119-architecture-animee.png
00-prereqs.png
01-repo-init.png
02b-dvwa-login.png
02-dvwa-up.png
03-nginx-conf-test.png
04-proxy-up.png
05-ip-source.png
06-dvwa-via-proxy-only.png
07-dvwa-login-via-proxy.png
08-network-segmentation.png
09-kali-ready.png
10-bruteforce-success.png
11-attack-script-bruteforce.png
12-attack-script-xss.png
13-attack-script-sqli.png
14-attack-script-ddos.png
15-attack-script-slowloris.png
16-wazuh-source-copied.png
17-wazuh-env-secured.png
18-wazuh-certs-generated.png
19-wazuh-stack-up.png
20-wazuh-dashboard-login.png
21-dvwa-wazuh-image-built.png
22-dvwa-agent-running.png
23-wazuh-agent-registered.png
24-wazuh-first-detection.png
25-nginx-wazuh-image-built.png
26-proxy-agent-running.png
27-two-agents-registered.png
28-proxy-json-localfile-configured.png
29-proxy-json-ingested-no-rule.png
30-wazuh-logtest-rule-match.png
31-bruteforce-correlation-detected.png
32-n8n-up.png
33-n8n-first-login.png
34-n8n-webhook-triggered.png
35-n8n-code-extraction.png
36-nginx-blocklist-config-valid.png
37-manual-ip-block-success.png
38-block-ip-script-working.png
39-block-ip-persistent.png
40-ossec-conf-fixed.png
41-full-chain-automated-block.png
42-n8n-workflow-overview.png
43-crowdsec-parser-working.png
44-crowdsec-sqli-alert.png
46-crowdsec-n8n-full-chain.png
47-ubuntu-native-stack-validated.png
48-ollama-service-up.png
49-ai-test-phi4-mini-failure.png
50-ai-test-phi4-mini-guardrail-needed.png
51-ollama-security-model-pulled.png
52-ai-test-sec8b-empty-output.png
53-sec8b-reasoning-consumes-budget.png
54-sec8b-think-false-ignored.png
55-gemini-api-key-valid.png
56-gemini-3-8-flash-triage-ok.png
57-eval-gemini.png
58-eval-phi4.png
59-n8n-credential-gemini.png
60-n8n-ai-triage-skeleton.png
61a-n8n-ai-triage-workflow.png
61b-n8n-ai-triage-gemini-output.png
62a-n8n-ai-triage-guardrails-workflow.png
62b-n8n-guardrail-downgrade.png
63a-n8n-ai-triage-actions-workflow.png
63b-ai-decisions-journal.png
64-wazuh-ar-enriched-payload.png
65a-workflow-ai-triage-v6.png
65b-triage-alertes-reelles.png
66a-workflow-blacklist-ia.png
66b-e2e-sqli-bloque-puis-ia.png
66c-e2e-bruteforce-bloque-puis-ia.png
67-ram-budget-before-thehive.png
68-restart-policy-fixed.png
69-thehive-stack-healthy.png
70-thehive-ram-after.png
71-thehive-license-and-org.png
72-thehive-auto-alert.png
73-n8n-workflow-thehive.png
74-thehive-eval-alerts.png
75-thehive-community-license.png
76-e2e-real-attack-chain.png
77-thehive-alert-real-attack.png
78-isolation-quarantaine-manuelle.png
79-isolation-rollback.png
80-isolator-api-tests.png
81-isolator-journal-agents.png
82-isolation-e2e-terminal.png
83-n8n-execution-isolation.png
84-thehive-alerte-isolation.png
85-fim-webshell-e2e.png
86-thehive-webshell-alert.png
87-thehive-xss-ip-bloquee.png
88-test-xss-probing-pass.png
89-thehive-cmdi-ip-bloquee.png
90-dvwa-agent-persistant.png
91-thehive-connexion-sortante-isolation.png
92-isolation-dvwa-quarantaine.png
93-thehive-correlation-upload-webshell.png
94-correlation-terminal.png
95-wazuh-alertes-crowdsec.png
96-crowdsec-vers-wazuh-terminal.png
97-soc-up-demarrage.png
98-wazuh-alerte-clamav.png
99-thehive-malware-isolation.png
100-malware-terminal-pass.png
101-wazuh-alerte-flood.png
102-thehive-flood-ia.png
103-ddos-flood-terminal-pass.png
104-wazuh-alerte-impact-5xx.png
105-ddos-impact-terminal-pass.png
106-wazuh-alerte-slowloris-100205.png
107-slowloris-terminal-pass.png
108-run-all-regression.png
109-sqli-evasion-pass.png
110-run-all-13-pass.png
111-run-all-14-pass-https.png
112-webhook-auth-pass.png
113-run-all-14-pass-auth.png
114-run-all-15-pass.png
115-thehive-cti-enrichment.png
116-dashboard-overview.png
117-dashboard-mitre.png
118-dashboard-attacker.png
119-architecture-animee.png

### Dernier rapport de régression
# Dernière régression : 20261025-190802

PASS 20 · FAIL 1 · SKIP 0

| Test | Scénario | MITRE | Statut | Durée (s) | Verdict |
|---|---|---|---|---|---|
| block-api | API de blocage | - | PASS | 1 | PASS blocklist vide |
| isolator-api | API d'isolation | - | PASS | 14 | PASS restauration repetee |

### Documents et dossiers clés
docs:
adr
ai-ab-evaluation.md
ai-ab-tables.md
ai-evaluation-results.json
ai-evaluation.md
ai-haiku-ab-tables.md
ai-triage.md
cost-check.md
diagrams
known-limitations.md
measurements.md
screenshots
test-runs
vulnerability-remediation-plan.md
vulnerability-report.md

docs/adr:
0001-waf-scenarios-crowdsec-sans-appsec.md

docs/diagrams:

docs/test-runs:
latest.md
run-20261024-020432.json
run-20261024-023046.json
run-20261024-025310.json
run-20261024-033235.json
run-20261024-035853.json
run-20261024-045139.json
run-20261024-232755.json
run-20261025-000338.json
run-20261025-015813.json
run-20261025-143933.json
run-20261025-181857.json
run-20261025-190802.json

### Résultats du banc de mesure
ab_20261024-184118.json
ab_20261024-184340.json
ab_20261024-184457.json
gemini_gemini-3.8-flash.json
haiku_ab_20261025-143306.json
haiku_ab_20261025-143803.json
haiku_ab_20261025-143843.json
mock_naive.json
mock_oracle.json
ollama_phi4-mini.json
rules_static.json
