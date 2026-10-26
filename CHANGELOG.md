# Changelog
Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) — versions : [SemVer](https://semver.org/lang/fr/).

## [0.28.0] - 2026-10-26
### Added
- Corrélation critique « détection WAF puis impact système en moins de 3 minutes » (exigence du cours) dans le workflow de triage : champ `waf_impact`, garde-fou `waf_then_impact_critical`, étiquette TheHive, test de bout en bout `waf-impact` dans `run-all` (22 tests), ADR 0002.
### Changed
- Repli statique du triage : gravité « high » si l'impact est prouvé, « critical » si la corrélation WAF est présente.

## [0.27.0] - 2026-10-26
### Added
- Tableau de bord : pastille de santé des alertes TheHive (10 dernières décisions réelles), barre Haiku (variante D), garde-fous lisibles, grille MITRE à six colonnes.
- Références de credentials n8n (id et nom, sans secret) versionnées dans les deux workflows.
### Changed
- Garde-fous du triage : un impact système prouvé relève la gravité à high au minimum (`impact_proven_raises_severity`), décision inchangée.
- Libellés de la scène d'architecture raccourcis, médiane du délai de réponse affichée.

## [0.26.0] - 2026-10-25
### Added
- Délai de notification (détection → alerte TheHive) : `tests/security/notify-delay.py`, intégré à `run-all` (21 tests) et au tableau de bord.
- `scripts/report-facts.py` : faits du rapport générés depuis le dépôt (`docs/report/facts.json`) ; fichier de passation pour la phase documents.
### Fixed
- Le collecteur du tableau de bord n'affiche plus les métriques d'un test en échec.
- Credential TheHive de n8n périmé (alertes en `http_401`) : corrigé, limite documentée.
### Known issues
- Voir `docs/known-limitations.md` (pas de reprise sur échec de création d'alerte, aucune notification sortante vers le RSSI).

## [0.25.0] - 2026-10-25
### Added
- Complétude des journaux (KPI « logs 100 % ») : règle témoin 100300, test `log-completeness` (101 requêtes marquées, 101 lignes nginx, 101 alertes Wazuh), carte « Logs collectés » du tableau de bord ; `tests/run-all.sh` passe à 20 tests.
- Audit Trivy des images (`scripts/scan-images.sh`, rapport `docs/vulnerability-report.md`), plan de remédiation `docs/vulnerability-remediation-plan.md`, ADR 0001 (WAF par scénarios CrowdSec sans AppSec).
- Banc de mesure : indicateurs d'ancrage (`grounding_flags`) stockés par `ab_eval.py`.
### Known issues
- Périmètre de la mesure de complétude et événements « reçus mais non traités » non expliqués : voir `docs/known-limitations.md`.

## [0.24.0] - 2026-10-25
### Added
- Variante D du banc de mesure : Haiku 5.5 sur les 16 cas (`ab_eval.py --model haiku`, résultats `haiku_ab_*.json`), comparateur `ab_compare.py`, tableaux `docs/ai-haiku-ab-tables.md`.
- Tableau de bord : source, date et effectif sous les cartes « faux positifs » et « alertes mal qualifiées ».
### Changed
- Le collecteur du tableau de bord relit le journal n8n toutes les 30 s au lieu de 5 s (moins d'exécutions n8n).
### Known issues
- C15 : Haiku choisit `block_ip` à chaque passage (3/3), le garde-fou ne le corrige pas. Voir `docs/known-limitations.md`.

## [0.23.0] - 2026-10-25
### Added
- Repli IA : Haiku 5.5 prend le relais si Gemini échoue (nœuds `Décider repli`, `Gemini a échoué ?`, `Appel Haiku`, `Convertir Haiku`), mêmes garde-fous, `ai_model` et coût par modèle au journal.
- Expiration automatique des blocages (TTL 15 min, `purge-blocklist.sh`) et test `block-ttl`.
- Test d'injection SQL en HTTPS (`03d`), contrôle de cohérence des listes d'impact et de la chaîne du repli dans `verify_paths.py`.
### Changed
- Tests 07/08 vers `tests/lib/soc-lab.sh` ; dossier `data/crowdsec-alerts` en 755.
### Known issues
- Voir `docs/known-limitations.md` (repli Haiku, TTL).

## [0.22.0] - 2026-10-25
### Added
- Architecture animée pilotée par données (`dashboard/paths.json`, 11 scénarios, 4 catégories) et contrôle automatique `dashboard/verify_paths.py` (règles, workflows n8n, Active Response, agents), intégré à `tests/run-all.sh` (17 tests).
- `dashboard/timeline.py` : timeline fusionnée de dix composants, utilisée pour valider les trajets.
- Faux positifs et délai de réponse du tableau de bord calculés depuis les rapports de régression ; test `benign-traffic` (22 requêtes légitimes).
### Fixed
- Test XSS instable : envoi des payloads en parallèle (seau du scénario du hub : capacité 5, fuite 1 s).
### Known issues
- Voir `docs/known-limitations.md` (XSS lent non détecté, architecture animée).

## [0.19.0] - 2026-10-24
### Added
- Évaluation A/B/C de la valeur ajoutée de l'IA (`tests/ai/ab_eval.py`, `ab_report.py`) : règles seules, modèle brut, workflow de production, sur 16 cas. Décisions conformes : 13, 15 et 16 ; alertes mal qualifiées : 18,8 %, 6,2 % et 0 % (cible du cours < 10 %).
- Cas C16 (jumeau de C15, IP de la blocklist communautaire), base `rules:static` dans `run_eval.py`, rapport `docs/ai-ab-evaluation.md`.
### Known issues
- Voir `docs/known-limitations.md` (section Évaluation de l'IA).

## [0.18.0] - 2026-10-24
### Added
- Enrichissement CTI avant le triage IA (slide 72) : nœuds `Enrichir CTI` et `Ajouter fait CTI` interrogent l'API locale CrowdSec (blocklist communautaire) et ajoutent un fait au prompt et à l'alerte TheHive. IP privée : « non applicable » ; source indisponible : signalé.
- `scripts/gen-cti-bouncer.sh` : clé de lecture dédiée (bouncer `soc-cti`) dans `infra/.env`. Le credential n8n `CrowdSec CTI` (Header Auth `X-Api-Key`) se crée à la main.
- `tests/security/cti-enrichment.sh` (à la demande, 1 appel Gemini, hors `run-all`).
### Changed
- Triage : limite de faits envoyés à l'IA portée de 8 à 9.
### Known issues
- Voir `docs/known-limitations.md` (section CTI).

## [0.17.0] - 2026-10-24
### Security
- Authentification par en-tête `X-SOC-Token` sur les 4 webhooks n8n. Avant : un appel sans jeton depuis un conteneur du réseau applicatif suffisait à faire bloquer une IP. Après : 403 sans jeton ou avec un mauvais jeton, 200 avec le bon.
- Appelants migrés : script Active Response de Wazuh, plugin CrowdSec, nœud `Triage IA` et `tests/ai/eval.py`.
### Added
- `scripts/gen-webhook-token.sh` (appelé par `bootstrap.sh`) : jeton généré hors Git ; `infra/crowdsec/http-n8n.yaml.example`.
- `tests/security/webhook-auth.sh` : 9 vérifications d'authentification.
### Known issues
- Voir `docs/known-limitations.md` (jeton unique, HTTP interne).

## [0.16.0] - 2026-10-24
### Added
- Terminaison TLS sur le proxy (port 443 du conteneur, publié sur 8444), HTTP conservé ; certificat auto-signé généré par `scripts/gen-tls.sh` (appelé par `bootstrap.sh`, clé ignorée par Git).
- En-têtes `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy` ; `server_tokens off` ; `X-Powered-By` masqué.
- `SOC_BIND_ADDR` (compose) : adresse d'écoute du proxy, `127.0.0.1` par défaut.
- `tests/security/https-proxy.sh`, intégré à `tests/run-all.sh` (14 tests).
### Known issues
- Voir `docs/known-limitations.md` (section HTTPS).

## [0.15.0] - 2026-10-24
### Fixed
- `soc/http-sqli-probing` : contournements par encodage corrigés. Avant correctif, `cscli explain` ne comptait pas 4 variantes sur 7 (`+`, `%2B`, `/**/`, double encodage). Le filtre normalise désormais l'argument (double `QueryUnescape`) et applique une regex ancrée sur `union ... select`, en plus de la liste de motifs du hub.
- Classification MITRE du scénario harmonisée sur T1190 (ancien T1595.002).
### Added
- `tests/attacks/03c-sqli-probing.sh` : test à verdict des évasions SQLi contre le démon réel (blocage en 2 s), intégré à `tests/run-all.sh`.
### Known issues
- Voir `docs/known-limitations.md` (faux positif `trade union select`).

## [0.14.0] - 2026-10-24
### Added
- `tests/run-all.sh` : régression de bout en bout (13 scénarios, nettoyage entre chaque, rapport JSON et Markdown dans `docs/test-runs/`).
- `tests/attacks/01b-bruteforce.sh` : test à verdict du brute force (rafale curl, mesure des tentatives avant blocage).
- `settle_unblock` dans `tests/lib/soc-lab.sh`.
### Known issues
- Voir `docs/known-limitations.md` (100101 instable avec 4 requêtes, blackhole CrowdSec, blocages asynchrones).

## [0.13.1] - 2026-10-24
### Added
- `scripts/soc-audit.sh` : audit en lecture seule (santé des services, dérive entre dépôt et live, contrôle des secrets).
- `infra/wazuh/config/wazuh_indexer/internal_users.yml.example`.
### Changed
- Triage n8n : table MITRE alignée sur les règles Wazuh (T1059.004, T1105, T1499.002 ; ajout de 100102, 100110, 100111, 100112, 100205 et des scénarios CrowdSec).
### Security
- Rotation des mots de passe par défaut des comptes `admin` et `kibanaserver` de l'indexer (désormais refusés en 401) ; `internal_users.yml` n'est plus suivi par Git.
### Removed
- 12 workflows n8n en double (restent : SOC - Blacklist IP, soc-ai-triage).

## [0.13.0] - 2026-10-23
### Added
- Règle Wazuh 100205 (T1499.002) : slowloris détecté par comptage des connexions ESTABLISHED par IP (`infra/nginx/conn-count.sh`, seuil 30, lecture de /proc/net/tcp).
- Réponse automatique à 100205 : l'IP est extraite de `src=` dans le full_log, puis blocage via n8n et le block API du proxy.
- Test `tests/attacks/05b-slowloris.sh` : détection, blocage en 4 s, connexions coupées en 12 s.
- `scripts/soc-up.sh --attack` démarre aussi Kali.
### Changed
- nginx : `client_header_timeout 10s` et `client_body_timeout 10s` (borne la durée d'une connexion lente).
### Fixed
- `soc-up.sh` attend maintenant 3 agents Active (manager, dvwa, proxy) avant de rendre la main.

## [0.12.0] - 2026-10-22
### Added
- Impact d'un DoS : règles Wazuh 100103 (erreur 502/503/504 renvoyée par le proxy) et 100204 (5 erreurs en 30 s provoquées par la même IP, niveau 14, MITRE T1499), ajoutées à l'Active Response et au workflow IA (impact système prouvé) : blocage de l'IP puis isolation du serveur ; test `tests/attacks/04c-ddos-impact-5xx.sh` (panne simulée d'Apache) ; bibliothèque `tests/lib/soc-lab.sh` (libération, déblocage, attente de l'agent).

## [0.11.0] - 2026-10-22
### Added
- Détection de DoS applicatif : scénario CrowdSec `soc/http-flood` (seau de 100 requêtes, fuite de 10/s par IP, MITRE T1499.002), règle Wazuh 100112 (niveau 10) pour la visibilité dans le SIEM ; test `tests/attacks/04b-ddos-flood.sh` (contrôle de faux positif, flood borné via 04-ddos.sh, blocage de l'IP).
### Changed
- Règle Wazuh 100111 : accepte `xss-probbing` (nom réel du scénario du hub, avec la faute) et `xss-probing`.

## [0.10.0] - 2026-10-22
### Added
- Détection de malware par signature : conteneur ClamAV (clamd, image épinglée par digest, base persistée), script de scan `infra/dvwa/clamav-scan.py` lancé par l'agent Wazuh de dvwa (toutes les 5 s, nouveaux fichiers d'upload seulement), règle Wazuh 100203 (niveau 14, MITRE T1105 + T1505.003), ajoutée à l'Active Response : corrélation avec l'upload vu par le proxy, blocage de l'IP puis isolation du serveur ; test `tests/attacks/08-upload-malware-eicar.sh` (fichier EICAR assemblé à l'exécution).
### Changed
- Workflow `soc-ai-triage` : la règle 100203 compte comme impact système prouvé ; les règles d'impact ne sont plus dédoublonnées (un impact n'est jamais supprimé en silence).
- Tests 07 et 08 : garde-fou si le conteneur kali n'est pas démarré.
- `soc-up.sh` attend aussi ClamAV.

## [0.9.1] - 2026-10-21
### Added
- Scripts `soc-up.sh` / `soc-stop.sh` : démarrage ordonné, attente des services et des agents Wazuh, arrêt propre ; cycle complet validé (arrêt 38 s, démarrage 1 min 37 s, test de régression PASS).
### Changed
- Politique de redémarrage Wazuh `always` -> `unless-stopped`.

## [0.9.0] - 2026-10-21
### Added
- Intégration native CrowdSec -> Wazuh (sans n8n) : plugin de notification `file` (JSON encapsulé sous `crowdsec`), dossier partagé `data/crowdsec-alerts`, lu par l'agent `proxy` (`agent_config name="proxy"`), règles Wazuh 100110 (alerte WAF, niveau 8) et 100111 (attaque applicative SQLi, XSS, injection de commandes, niveau 10), MITRE T1190 ; test `tests/security/crowdsec-wazuh-link.sh`.
### Changed
- Agent `proxy` : volume persistant sur `/var/ossec/etc` (clé conservée à la recréation du conteneur, agent 022).

## [0.8.0] - 2026-10-21
### Added
- Corrélation WAF/proxy + FIM : règle Wazuh 100102 (POST vers l'endpoint d'upload vu par le proxy, T1190) ; à l'alerte 100200, le script Active Response retrouve l'IP de l'uploadeur (fenêtre 180 s) et suit le chemin « avec IP » : blocage de l'IP puis isolation du serveur.
- TheHive : faits « Corrélation WAF/proxy » et « Fichier concerné » ; test `tests/attacks/07-upload-webshell-correlation.sh` (blocage + isolation en 7 s mesurées).
### Changed
- n8n « Normaliser l'alerte » : faits FIM propres (chemin du fichier) au lieu des lignes brutes du journal.

## [0.7.0] - 2026-10-21
### Added
- Détection d'injection de commandes : scénario CrowdSec custom `soc/http-cmdi-probing` (décodage `QueryUnescape`), MITRE T1190 / T1059.004 ; test `tests/attacks/03b-cmdi-probing.sh`.
- Règle Wazuh 100201 (niveau 15, T1059.004) : connexion TCP sortante inattendue depuis dvwa (commande `ss` poussée par `agent.conf`, bloc `agent_config name="dvwa"`), Active Response vers n8n puis isolation du serveur (8 à 14 s mesurées) ; test `tests/attacks/06-outbound-tcp-isolation.sh`.
- Volume persistant `/var/ossec/etc` pour dvwa : la clé de l'agent survit à la recréation du conteneur.
### Changed
- Active Response n8n-webhook : règles `100200,100201`.

## [0.6.0] - 2026-10-21
### Added
- Détection XSS : scénario CrowdSec hub `crowdsecurity/http-xss-probbing` (5 payloads distincts), validé bout en bout (CrowdSec -> n8n -> triage IA -> TheHive -> blocage proxy), MITRE T1190.
- Test reproductible `tests/attacks/02b-xss-probing.sh` (6 payloads, vérifie le 403 après blocage).

## [0.5.0] - 2026-10-17
### Added
- Détection d'upload de webshell : FIM temps réel (agent.conf partagé) + règle Wazuh 100200 (niveau 14, MITRE T1505.003).
- Active Response : chemin direct 100200/100201 -> /webhook/ai-triage (isolation centrée serveur, sans IP source).
- Déploiement reproductible : montages :ro de local_rules.xml, agent.conf et du script AR.
### Changed
- Triage IA : « Préparer et anonymiser » accepte une alerte d'impact sans IP ; « Préparer alerte TheHive » robuste à l'IP vide.
- eval.py : libération automatique de dvwa après les cas d'impact.
### Fixed
- Alerte TheHive 400 (Invalid json) quand l'IP source est absente.

## [0.4.0] - 2026-10-17
### Added
- Isolation réseau réelle du serveur compromis : réseau `soc-quarantine-net` (internal), API `isolator` (jeton, liste blanche, verrou, journal), accès Docker via socket proxy à privilèges minimaux (épinglé par digest).
- n8n « SOC - AI triage » : le nœud « Action : isoler le serveur » appelle réellement l'isolator (`isolation_confirmed` / `isolation_failed`, objet `isolation` dans le journal et dans l'alerte TheHive).
- Tests `tests/security/isolator-api.sh` (12 PASS) ; mesure alerte → isolation : 18 s.
### Changed
- Nginx : résolution DNS dynamique de dvwa (restauration sans reload).
- Wazuh : manager branché sur la quarantaine ; agents réinscrits (019 dvwa, 020 proxy).

## [0.3.0] - 2026-10-15

### Added
- TheHive 5.8.1 stack (Cassandra, Elasticsearch) under `infra/thehive/`: healthchecks, memory limits, generated secrets (`init.sh`), own `logback.xml`.
- The AI triage workflow now creates a TheHive alert after each decision: IP observable (IOC), native MITRE ATT&CK TTP, severity derived from the decision, tags, Markdown summary and native deduplication.
- TheHive outcome (`created`, `duplicate` or error) is recorded in the decision journal; a TheHive failure never breaks triage or blocking.
- `lab-test` tag on alerts generated by test traffic (10.99.x.x).
- End-to-end latency measurements (`docs/measurements.md`): about 15 to 18 s from the first attack request to the TheHive alert.
- Known limitations: SQLi `+` encoding evasion, TheHive license bound to one instance, default Cassandra credentials, TheHive memory usage.

### Changed
- `restart: unless-stopped` on proxy, crowdsec, n8n and dvwa.

### Verified
- Real SQLi attack from Kali: CrowdSec alert, IP blocked at the proxy (403), AI decision `block_ip` (T1190), TheHive alert created.
- AI evaluation re-run after the TheHive integration: 12/12.

## [0.2.0] - 2026-10-14

### Added
- AI triage: analyst-ready summary and exactly 3 next steps chosen from a closed action catalog, completed by a deterministic playbook.
- Cross-sensor correlation fact (same IP seen by Wazuh and CrowdSec within 30 minutes) and a counter of deduplicated occurrences.
- Grounding check on LLM text (fact references, placeholders, IPs, numbers) with automatic removal of unverified text and a `grounded` indicator.
- MITRE ATT&CK technique enforced for known lab detections.
- Inventory fact so known legitimate sources can be classified as false positives.
- Labelled evaluation set (`tests/ai/eval.py`) and report (`docs/ai-evaluation.md`): 12/12 cases pass.
- One automatic retry of the Gemini call before the static fallback.

### Changed
- Static fallback now returns a rule-based summary, 3 next steps, a default severity and the MITRE technique.

## [0.1.0] - 2026-10-11
### Ajouté
- Chaîne de détection et de réponse : Wazuh (brute force, T1110.001) et CrowdSec (SQLi, T1190) vers n8n, puis blocage Nginx.
- Triage IA (Gemini) avec faits anonymisés, schéma JSON strict, garde-fous, plafond d'appels, déduplication et journal des décisions.
- API de blocage authentifiée par jeton : validation IPv4 stricte, liste d'IP protégées, déblocage, retour arrière si `nginx -t` échoue.
- Tests de non-régression de l'API (`tests/security/block-api.sh`) et script d'initialisation (`scripts/bootstrap.sh`).
### Corrigé
- Le triage IA journalise le résultat réel du blocage et escalade vers un humain si le blocage échoue.
- Règles CrowdSec personnalisées chargées sous l'espace de noms `soc/` ; éléments du hub en conflit désactivés de façon déclarative.
### Sécurité
- Audit des secrets (gitleaks : aucune fuite), ports en écoute sur 127.0.0.1 uniquement, clé de chiffrement n8n sauvegardée hors du dépôt.
### Infrastructure
- Versions d'images figées, DVWA construit depuis le dépôt, noms d'hôte stables pour les agents Wazuh, volumes déclarés `external`.
