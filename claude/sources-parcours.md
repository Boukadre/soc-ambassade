# Parcours du projet, généré le 2026-10-26 01:27 UTC par scripts/journey-sources.py

Source : historique Git (tags annotés et commits), rapports de régression. Tout récit reste à valider par l'utilisateur.

## Versions et commits

### v0.1.0 (2026-10-11) : v0.1.0 - Phase 0: chaîne SOC durcie et reproductible (100 commit(s))
- ad54e9b 2026-10-11 docs: add MIT license and changelog for v0.1.0
- e8c4c3d 2026-10-11 chore(repo): untrack runtime blocklist, add bootstrap script
- f515413 2026-10-11 build(infra): pin image versions, build DVWA from source, stable hostnames, external volumes
- 583f10c 2026-10-11 fix(crowdsec): load custom rules under soc/ namespace and disable conflicting hub items
- 2734bed 2026-10-11 fix(ai): escalate when the real block failed and journal block_status
- 0320278 2026-10-11 fix(n8n): chain block then triage and propagate real block result
- 90a09d6 2026-10-11 test(security): add block API regression tests
- c2084ad 2026-10-11 fix(security): authenticate and validate block API, add unblock and rollback
- 30e960a 2026-10-11 chore(security): dedupe .gitignore and document default lab credentials
- 83fbf1c 2026-10-11 docs(ai): AI triage architecture, guardrails, results, limits and restore steps
- 0288e44 2026-10-11 feat(response): forward Wazuh/CrowdSec alerts to AI triage after static block (e2e validated)
- 82308e3 2026-10-11 docs: screenshots 65a/65b - real alert triage with prompt injection resisted
- e28e889 2026-10-11 feat(wazuh): forward full alert to n8n in active-response for AI triage
- 59c9259 2026-10-09 feat(n8n): route ai-triage decisions to actions and keep a decision journal
- 19b3f95 2026-10-09 feat(n8n): add rate cap and deterministic guardrails to ai-triage; use thinkingLevel low
- 2fcba41 2026-10-09 feat(n8n): add ai-triage workflow calling Gemini with anonymized facts
- 00c7f68 2026-10-08 feat(ai): require inventory proof before dismissing alerts; log MITRE in eval results
- 25213c9 2026-10-08 test(ai): add evaluation set and model comparison runner
- 1f1d8f8 2026-10-08 feat(ai): Gemini triage call, first case validated, cost check
- e0a3414 2026-10-08 docs: Gemini API key validated, models listed
- 69dbefe 2026-10-08 chore: add GEMINI_API_KEY placeholder
- 82c5e04 2026-10-08 docs: security 8B ignores think=false, reserved for offline audit
- d619b0c 2026-10-08 docs: security 8B reasoning mode exhausts token budget before answering
- 611b721 2026-10-08 docs: security 8B test returns empty output, diagnostic needed
- 1e8befd 2026-10-08 docs: add security model pulled screenshot
- eba0eb2 2026-10-08 docs: AI test shows model ignores constraint, guardrail required
- 108c40d 2026-10-08 feat(ai): add Ollama service and structured SOC triage request
- f469cd3 2026-10-08 docs: add Ubuntu stack validation, Ollama and first AI test screenshots
- c0d8cf6 2026-10-08 feat(ai): add Ollama service and first test request
- 402645e 2026-10-08 feat(ai): add Ollama service on internal network
- 390309f 2026-10-08 chore(proxy): bind port 8080 to localhost only
- 40519ed 2026-10-08 docs: remove personal migration notes
- f961ab8 2026-10-08 fix(wazuh): embed n8n active-response block in mounted manager config
- 711e122 2026-10-04 chore: ignore Windows Zone.Identifier files
- 96455d0 2026-10-04 docs: add Ubuntu restore procedure
- a916b29 2026-10-04 feat(crowdsec): add n8n notification config and profiles
- f01c212 2026-10-04 chore: export wazuh custom rules and n8n workflow for reproducibility
- 40a73bd 2026-10-02 feat(soc): complete second detection path - CrowdSec WAF to automated IP block via n8n
- abc3b35 2026-10-02 fix(n8n): increase memory limit to 1GB to prevent OOM crashes
- 23cbe95 2026-10-02 docs: document CrowdSec scenario threshold tuning for lab environment
- 4907e54 2026-10-02 feat(crowdsec): tune SQLi scenario thresholds for lab testing, first successful detection
- 7c910af 2026-10-02 feat(crowdsec): add custom JSON parser for nginx logs, neutralize private IP whitelist
- 70685b8 2026-10-02 docs: add n8n workflow overview (Webhook -> Code -> HTTP Request)
- ae6a0b8 2026-10-02 fix(nginx): correct awk insertion for single localfile block + ignore nginx cache
- 97ed298 2026-10-02 feat(soc): complete automated response chain - detection to IP block (T1110.001)
- 361a42b 2026-10-02 feat(wazuh): add active response script to call n8n webhook on rule 100101
- 9b8b84e 2026-10-02 feat(proxy): persist socat blocking service via Dockerfile and entrypoint
- 8523e41 2026-10-02 feat(proxy): add automated IP blocking HTTP endpoint via socat
- f92a58a 2026-10-02 feat(proxy): manually validate IP blocklist mechanism (403 on blocked IP)
- a12c709 2026-10-02 feat(proxy): add dynamic IP blocklist via geo directive
- 4c8d498 2026-10-02 feat(n8n): extract attacker_ip, rule_id, level from Wazuh webhook payload
- 90cf679 2026-10-02 feat(n8n): webhook trigger receives simulated Wazuh alert
- 0fc401d 2026-10-02 docs: confirm n8n first login and setup
- a6a37a2 2026-10-02 feat(infra): add n8n SOAR service
- 64f15c5 2026-10-02 feat(wazuh): correlation rule 100101 fires on brute force with correct attacker IP (T1110.001)
- 9224ae8 2026-10-02 feat(wazuh): custom rule 100100 detects login.php POST with real attacker IP
- 358a529 2026-10-02 docs: confirm Wazuh ingests nginx JSON logs with real attacker IP (172.19.0.3)
- 2a26b44 2026-10-02 feat(proxy): configure Wazuh agent to parse nginx access.json as JSON
- ce1f4e7 2026-10-02 docs: confirm both DVWA and proxy agents registered and active
- ad608ff 2026-10-02 feat(proxy): switch to custom image with embedded Wazuh agent
- 3839c77 2026-10-02 feat(nginx): build custom proxy image with Wazuh agent (Debian bookworm)
- 56e3b4c 2026-10-02 docs: first native Wazuh detection - Apache logs reveal proxy IP, not attacker IP
- 8901526 2026-10-02 docs: confirm DVWA agent registered and active on Wazuh manager
- e188c0e 2026-10-02 feat(dvwa): switch to custom image with embedded Wazuh agent
- f2de0fb 2026-10-02 feat(dvwa): build custom DVWA image with Wazuh agent (offline, Debian stretch archive)
- 10f8fd5 2026-10-01 chore: cache Wazuh agent package locally for offline continuation
- bd958a5 2026-10-01 docs: confirm Wazuh dashboard connected to manager API
- 81be7fe 2026-10-01 fix(wazuh): use plaintext API password in dashboard config (env var not interpolated here)
- 4c0c661 2026-10-01 docs: document Wazuh indexer/dashboard password limitation
- 90e09d0 2026-10-01 feat(wazuh): bring up Wazuh manager, indexer and dashboard stack
- e95c5f6 2026-10-01 feat(wazuh): bring up Wazuh manager, indexer and dashboard stack
- 300f338 2026-10-01 docs: add Wazuh source structure screenshot
- d43a78a 2026-10-01 chore(wazuh): add configuration files (cluster, dashboard, indexer)
- b4f9188 2026-10-01 chore(wazuh): add missing source files (README, cert generator)
- 6c7baa7 2026-10-01 chore(wazuh): generate TLS certificates and exclude them from git
- 2bca70f 2026-10-01 feat(wazuh): bind all Wazuh ports to localhost only
- e58a560 2026-10-01 fix(wazuh): restore named volumes and external network flag
- cd034a5 2026-10-01 feat(wazuh): externalize Wazuh secrets to .env file
- cff646f 2026-10-01 test(attacks): add scripted Slowloris scenario (T1499.002) - service resilient
- 44219c9 2026-10-01 test(attacks): add scripted application-layer DDoS scenario (T1498)
- b0ed74c 2026-10-01 test(attacks): add scripted SQL injection scenario (T1190)
- a60a997 2026-10-01 test(attacks): add scripted XSS scenario (T1059.007)
- b5a41d7 2026-10-01 test(attacks): add scripted brute force scenario (T1110.001)
- 6d246a4 2026-10-01 docs: demonstrate successful brute force attack (no protection)
- c95cff7 2026-10-01 docs: demonstrate successful brute force attack (no protection)
- 9451100 2026-10-01 chore: enforce LF line endings for text files
- 0c38577 2026-10-01 feat(infra): add Kali attacker container on edge network
- ac7402e 2026-10-01 feat(infra): add edge network to separate attacker from servers
- b17eb22 2026-10-01 docs: add DVWA login through reverse proxy screenshot
- bdd6c5c 2026-10-01 feat(infra): expose DVWA only through the reverse proxy
- 5949005 2026-10-01 docs: add source IP visibility test
- 47a2a59 2026-10-01 feat(infra): add nginx reverse proxy in front of DVWA
- 5488176 2026-10-01 feat(infra): add nginx reverse proxy config with JSON access logs
- 3a94f88 2026-10-01 docs: add DVWA Login admin up screenshot
- 638b9fa 2026-10-01 docs: add DVWA up screenshot
- a525ec0 2026-10-01 feat(infra): add DVWA target on isolated docker network
- 54c6fd8 2026-10-01 docs: add annotated repo init screenshot
- 6b0e082 2026-10-01 docs: add annotated prerequisites screenshot
- 2b409fa 2026-10-01 chore: add repository structure placeholders
- 7496775 2026-10-01 chore: initialise soc-ambassade repository

### v0.2.0 (2026-10-14) : v0.2.0 - triage IA durci (8 commit(s))
- 1262f48 2026-10-14 docs: add changelog for v0.2.0
- f3ef6f4 2026-10-14 fix(ai): give the static fallback a default severity, confidence and MITRE
- 67bb7c8 2026-10-14 feat(ai): retry the Gemini call once before the static fallback
- 721973c 2026-10-14 fix(ai): stop inviting invented HOST_n and signal inventoried sources to the model
- 4d99c9e 2026-10-14 test(ai): add labelled evaluation set with baseline results (10/12)
- df35834 2026-10-13 feat(ai): add grounding check on LLM text and enforce MITRE for known rules
- cee403c 2026-10-13 feat(ai): add cross-sensor correlation fact and dedup suppression counter
- f76d7e2 2026-10-13 feat(ai): add analyst summary and 3 next steps from a closed action catalog

### v0.3.0 (2026-10-15) : v0.3.0 - TheHive integration and end-to-end validation (13 commit(s))
- 416b350 2026-10-15 chore(release): v0.3.0
- bb427c3 2026-10-15 docs: add end-to-end latency measurements
- f3a2d78 2026-10-15 docs(limits): document SQLi encoding evasion, TheHive license binding and default credentials
- a9abbb5 2026-10-15 docs(screenshots): add end-to-end real attack evidence (CrowdSec to TheHive)
- d527a70 2026-10-14 docs(screenshots): add TheHive eval alerts and Community license captures
- 6d57214 2026-10-14 docs(screenshots): add TheHive eval alerts capture
- fc60d2c 2026-10-14 docs(screenshots): add TheHive stack, auto-created alert and n8n workflow captures
- 68aeb47 2026-10-14 feat(response): create a TheHive alert with IP observable and MITRE TTP after each AI triage
- cde5f3a 2026-10-14 docs(ai): re-run triage evaluation after TheHive integration (12/12)
- 021f583 2026-10-14 docs(screenshots): add TheHive license and organisation proof
- e7e5962 2026-10-14 feat(infra): add TheHive 5.8.1 lab stack without Cortex and Nginx
- 9241028 2026-10-14 docs(screenshots): add RAM budget and restart policy proofs
- aea89a4 2026-10-14 fix(infra): restart lab services automatically after a crash or reboot

### v0.4.0 (2026-10-17) : v0.4.0 - Isolation réelle du serveur (quarantaine Docker, isolator, n8n) (2 commit(s))
- 09afcdd 2026-10-17 feat(soar): isolation réelle déclenchée par n8n après triage IA
- d98d076 2026-10-17 feat(response): isolation réseau réelle du serveur (quarantaine Docker + API isolator)

### v0.5.0 (2026-10-17) : v0.5.0 - Detection webshell (FIM 100200) et isolation serveur (1 commit(s))
- f5b6c41 2026-10-17 feat(detection): upload de webshell -> isolation serveur (FIM + regle 100200)

### v0.6.0 (2026-10-21) : feat(detection): XSS via scénario hub, validé bout en bout (T1190) (1 commit(s))
- 7580fd7 2026-10-21 feat(detection): XSS via scénario hub, validé bout en bout (T1190)

### v0.7.0 (2026-10-21) : feat(detection): règle 100201 connexion sortante inattendue -> isolation serveur (T1059.004) (2 commit(s))
- a9b9367 2026-10-21 feat(detection): règle 100201 connexion sortante inattendue -> isolation serveur (T1059.004)
- 8ed5358 2026-10-21 feat(detection): injection de commandes, scénario soc/http-cmdi-probing (T1190, T1059.004)

### v0.8.0 (2026-10-21) : feat(correlation): upload vu par le proxy puis webshell -> blocage de l'uploadeur + isolation (T1190, T1505.003) (1 commit(s))
- b5d4e10 2026-10-21 feat(correlation): upload vu par le proxy puis webshell -> blocage de l'uploadeur + isolation (T1190, T1505.003)

### v0.9.0 (2026-10-21) : feat(integration): CrowdSec -> Wazuh natif (plugin file, règles 100110/100111, T1190) (1 commit(s))
- 608e797 2026-10-21 feat(integration): CrowdSec -> Wazuh natif (plugin file, règles 100110/100111, T1190)

### v0.9.1 (2026-10-21) : feat(ops): scripts de démarrage/arrêt du SOC, restart unless-stopped (1 commit(s))
- ecb514a 2026-10-21 feat(ops): scripts de démarrage/arrêt du SOC, restart unless-stopped

### v0.10.0 (2026-10-22) : feat(detection): malware par signature ClamAV (règle 100203, T1105/T1505.003) avec blocage IP et isolation (2 commit(s))
- 4c073a0 2026-10-22 feat(detection): malware par signature ClamAV (règle 100203, T1105/T1505.003) avec blocage IP et isolation
- bf2a428 2026-10-21 docs: entrée CHANGELOG 0.9.1 et capture du démarrage reproductible

### v0.11.0 (2026-10-22) : feat(detection): DoS applicatif (soc/http-flood, règle 100112, T1499.002) et règle 100111 XSS corrigée (1 commit(s))
- abd00e1 2026-10-22 feat(detection): DoS applicatif (soc/http-flood, règle 100112, T1499.002) et règle 100111 XSS corrigée

### v0.12.0 (2026-10-22) : feat(detection): impact d'un DoS par erreurs 5xx (règle 100204, T1499) avec blocage IP et isolation (1 commit(s))
- 45ef8cf 2026-10-22 feat(detection): impact d'un DoS par erreurs 5xx (règle 100204, T1499) avec blocage IP et isolation

### v0.13.0 (2026-10-23) : v0.13.0 : slowloris (détection, réponse, test) (1 commit(s))
- 8e66232 2026-10-23 feat(detection): slowloris 100205 avec réponse automatique (v0.13.0)

### v0.13.1 (2026-10-24) : v0.13.1 : hygiène sécurité (comptes par défaut, MITRE n8n, audit) (1 commit(s))
- 972c9e8 2026-10-24 fix(security): rotation des comptes par défaut de l'indexer, MITRE n8n aligné sur Wazuh, audit en lecture seule (v0.13.1)

### v0.14.0 (2026-10-24) : v0.14.0 : harnais de régression de bout en bout (1 commit(s))
- 0e5eff8 2026-10-24 test: harnais de régression run-all (13 scénarios), test brute force à verdict, nettoyage d'état robuste (v0.14.0)

### v0.15.0 (2026-10-24) : v0.15.0 : détection SQLi robuste aux évasions d'encodage (1 commit(s))
- 3865d97 2026-10-24 fix(detection): évasions d'encodage SQLi (+, %2B, /**/, double encodage), test 03c, 13 scénarios en régression (v0.15.0)

### v0.16.0 (2026-10-24) : v0.16.0 : TLS et en-têtes de sécurité sur le proxy (1 commit(s))
- ecea968 2026-10-24 feat(proxy): terminaison TLS, en-têtes de sécurité, test https-proxy, 14 tests en régression (v0.16.0)

### v0.17.0 (2026-10-24) : v0.17.0 : authentification par jeton des webhooks n8n (1 commit(s))
- fdf103c 2026-10-24 feat(security): authentification par jeton des webhooks n8n, appelants migrés, test webhook-auth (v0.17.0)

### v0.18.0 (2026-10-24) : v0.18.0 : enrichissement CTI du triage IA (1 commit(s))
- 871099c 2026-10-24 feat(ai): enrichissement CTI via l'API locale CrowdSec avant le triage, test cti-enrichment (v0.18.0)

### v0.19.0 (2026-10-24) : v0.19.0 : preuve de la valeur ajoutée de l'IA (A/B/C) (4 commit(s))
- be27e7f 2026-10-24 docs(ai): évaluation A/B/C de la valeur ajoutée de l'IA, appariement des résultats corrigé (v0.19.0)
- c0dd4b0 2026-10-24 test(ai): rapport A/B/C et résultats de stabilité (3 passages sur les cas ambigus)
- fe6603e 2026-10-24 test(ai): résultats A/B/C sur 16 cas (A 13, B 15, C 16 décisions conformes)
- 19b402b 2026-10-24 test(ai): protocole A/B/C (règles, modèle brut, workflow réel), cas C16 jumeau de C15 pour la CTI

### v0.20.0 (2026-10-24) : v0.20.0 : console SOC en lecture seule (6 commit(s))
- 18efb9d 2026-10-24 feat(dashboard): captures de la console, rapport de régression du 24/10 (v0.20.0)
- 2b490ae 2026-10-24 feat(dashboard): notifications, animations d'entrée rejouables, indicateur de fraîcheur
- 44cf79e 2026-10-24 feat(dashboard): console SOC en lecture seule (KPI, A/B/C, courbe multi-périodes, fiche attaquant, couverture MITRE)
- 7c3203f 2026-10-24 feat(dashboard): collecteur d'indicateurs en lecture seule (sources isolées, aucune action)
- 87903f5 2026-10-24 feat(scripts): soc-reset redémarre CrowdSec par défaut (blackhole mesuré), --keep pour l'éviter
- 8b1aeb9 2026-10-24 feat(scripts): soc-reset, remise à zéro du labo (tout ou une IP), sans toucher aux décisions communautaires

### v0.21.0 (2026-10-25) : v0.21.0 : dashboard alimenté par les mesures de régression (3 commit(s))
- 4becf8f 2026-10-25 docs: rapport de régression 16/16 du 25/10, capture du dashboard avec indicateurs mesurés (v0.21.0)
- 9a9821a 2026-10-25 feat(dashboard): indicateurs calculés depuis les mesures de régression (faux positifs, délai de réponse), plus aucune valeur saisie à la main
- ee54397 2026-10-24 test(security): trafic légitime sans faux positif (22 requêtes), intégré à run-all

### v0.22.0 (2026-10-25) : v0.22.0 : architecture animée validée, 17 tests de régression (4 commit(s))
- f012a5d 2026-10-25 docs: CHANGELOG 0.22.0
- 087256f 2026-10-25 test: contrôle de cohérence des trajets dans run-all (17 tests), XSS envoyé en parallèle (seau à fuite 1 s)
- 8a839ea 2026-10-25 feat(dashboard): architecture animée validée par trace réelle (trajets par scénario, contrôle automatique, mesures)
- c9058d8 2026-10-25 feat(dashboard): trajets d'attaque par scénario (4 catégories, 11 scénarios)

### v0.23.0 (2026-10-25) : v0.23.0 : repli Haiku, TTL des blocages, 19 tests (5 commit(s))
- 9a46695 2026-10-25 docs: CHANGELOG 0.23.0, rapport de régression 19 tests
- f7bbda5 2026-10-25 feat(ai): repli Haiku 5.5 si Gemini échoue (conversion testée, coût par modèle au journal), contrôles de chaîne
- c723d92 2026-10-25 feat(proxy): expiration automatique des blocages (TTL 15 min), test block-ttl intégré à run-all
- 4f0e9a2 2026-10-25 test: SQLi en HTTPS, tests 07/08 vers la bibliothèque, listes d'impact contrôlées, droits du dossier d'alertes
- e613ae7 2026-10-25 feat(dashboard): ligne « Mesuré » sous les étapes de l'architecture animée, capture

### v0.24.0 (2026-10-25) : v0.24.0 : variante Haiku du banc de mesure, sources des indicateurs (2 commit(s))
- 2862d77 2026-10-25 docs: comparaison Gemini/Haiku, limites (C15, ancrage, coût), CHANGELOG 0.24.0
- 2752351 2026-10-25 feat(ai): variante D (Haiku) du banc de mesure, comparateur Gemini/Haiku, source et date sur les cartes, journal relu toutes les 30 s

### v0.25.0 (2026-10-25) : v0.25.0 : complétude des journaux, audit des images, 20 tests (4 commit(s))
- 907cd48 2026-10-25 feat(dashboard): carte Logs collectés, complétude des journaux dans run-all (20 tests), rapport de régression du 25/10
- 139d512 2026-10-25 test(security): complétude des journaux par règle témoin 100300 (KPI logs 100 %)
- f215d23 2026-10-25 docs(security): plan de remédiation des images, indicateurs d'ancrage stockés par le banc de mesure
- 27d01e5 2026-10-25 docs(security): audit Trivy des images (rapport reproductible), ADR WAF par scénarios sans AppSec

### v0.26.0 (2026-10-25) : v0.26.0 : technique terminé, 21 tests, faits du rapport (3 commit(s))
- ce028a4 2026-10-25 feat(tests): délai de notification validé (21 tests), faits du rapport générés, passation de la phase documents
- 1c7642b 2026-10-25 docs: fichier de passation pour la phase documents (rapport Typst, diagrammes)
- 756cf58 2026-10-25 test(security): délai de notification détection vers alerte TheHive, intégré à run-all (21 tests) et au tableau de bord

### v0.27.0 (2026-10-26) : v0.27.0 : gravité sur impact prouvé, credentials versionnés, tableau de bord final (5 commit(s))
- cb17545 2026-10-26 feat(ai): impact prouvé relève la gravité à high, références de credentials n8n versionnées (v0.27.0)
- c87c9e0 2026-10-25 docs: capture finale du tableau de bord (six cartes, pastille TheHive)
- 31c7f5c 2026-10-25 feat(dashboard): pastille des alertes TheHive, barre Haiku, garde-fous lisibles, grille MITRE à six colonnes
- f8252c2 2026-10-25 fix(dashboard): grille de six cartes, médiane du délai de réponse, libellé des tests calculé
- 965add4 2026-10-25 docs: grille de notation et plan du rapport dans la passation, capture du dashboard à six cartes

### v0.28.0 (2026-10-26) : v0.28.0 : corrélation WAF puis impact, 22 tests (1 commit(s))
- 3720315 2026-10-26 feat(ai): corrélation critique détection WAF puis impact système en moins de 3 minutes (v0.28.0)

### Après v0.28.0 (non taggé)
- c7b6d80 2026-10-26 docs: capture de la corrélation critique dans le fil d'incidents (WAF puis impact)
- f966612 2026-10-26 docs: ADR 0002 corrigé, passation à jour (22 tests), notify-delay strict, sources du rapport regroupées

## Historique des passages de régression (docs/test-runs)

| passage | PASS | FAIL | SKIP |
|---|---|---|---|
| 20261024-020432 | 12 | 0 | 1 |
| 20261024-023046 | 13 | 0 | 0 |
| 20261024-025310 | 14 | 0 | 0 |
| 20261024-033235 | 14 | 0 | 0 |
| 20261024-035853 | 15 | 0 | 0 |
| 20261024-045139 | 15 | 0 | 0 |
| 20261024-232755 | 15 | 0 | 0 |
| 20261025-000338 | 16 | 0 | 0 |
| 20261025-015813 | 17 | 0 | 0 |
| 20261025-143933 | 19 | 0 | 0 |
| 20261025-181857 | 20 | 0 | 0 |
| 20261025-201653 | 21 | 0 | 0 |
| 20261026-001218 | 21 | 0 | 0 |
| 20261026-013304 | 22 | 0 | 0 |
