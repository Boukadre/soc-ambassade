# Sources du rapport, générées le 2026-10-26 00:51 UTC par scripts/report-bundle.py

Chaque section reprend un fichier du dépôt tel quel. Aucun secret.


---
## Fichier : CHANGELOG.md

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


---
## Fichier : docs/known-limitations.md

## Mots de passe Wazuh indexer/dashboard

Le fichier `infra/wazuh/config/wazuh_indexer/internal_users.yml` contient des hash bcrypt
figés pour les comptes `admin` et `kibanaserver`, correspondant aux mots de passe par
défaut documentés publiquement par Wazuh (`SecretPassword`, `kibanaserver`).

Changer `WAZUH_INDEXER_PASSWORD`/`WAZUH_DASHBOARD_PASSWORD` dans `.env` ne suffit pas :
l'indexer vérifie contre ces hash, pas contre les variables d'environnement.

Pour un déploiement réel, il faudrait régénérer ces hash avec l'outil `securityadmin.sh`
fourni par Wazuh. Non fait ici par contrainte de temps : les mots de passe par défaut
sont utilisés uniquement pour `INDEXER_PASSWORD`/`DASHBOARD_PASSWORD`, le mot de passe
de l'API Wazuh (`API_PASSWORD`) reste personnalisé car il n'est pas concerné.

## Ajustement des seuils CrowdSec (scénario SQLi)

Le scénario officiel `crowdsecurity/http-sqli-probbing-detection` exige 10 payloads SQLi
distincts en moins d'1 seconde (`capacity: 10`, `leakspeed: 1s`), calibré pour un vrai
trafic de scan automatisé à haut débit. En environnement de test manuel, ce seuil est
difficile à atteindre de façon fiable.

Pour la démonstration et les tests du labo, ces seuils ont été ajustés localement
(`capacity: 3`, `leakspeed: 30s`) via un fichier de surcouche monté dans le conteneur,
sans modifier le scénario officiel du Hub CrowdSec. En production, les valeurs par
défaut seraient conservées.

## IA : réflexion non désactivable et cas ambigus

- `gemini-3.8-flash` ne permet pas de désactiver la réflexion (niveaux low/medium/high). Même en `low`, un cas ambigu consomme environ 700 tokens de réflexion (≈ 0,0035 USD par alerte contre ≈ 0,001 USD). La limite de sortie est fixée à 4096 tokens pour éviter les coupures (`MAX_TOKENS`), et le plafond est de 30 appels par heure.
- Sur un cas ambigu (requête isolée vers /setup.php, C15), le modèle choisit parfois `block_ip`, parfois `dismiss_false_positive`. Garde-fou : un classement en faux positif n'est jamais appliqué sans IP présente dans l'inventaire des sources légitimes connues.
## Identifiants par défaut
- Indexer Wazuh : hashes par défaut (internal_users.yml). Labo en écoute sur 127.0.0.1 uniquement. À changer avant tout passage du dépôt en public.

- Cassandra (TheHive) : identifiants par défaut. Aucun port publié sur l'hôte (réseau Docker interne `thehive-net`). À changer avant tout passage du dépôt en public.

## Détection : évasion par encodage des espaces

- Les motifs de `sqli_probe_patterns.txt` sont écrits en URL-encodé (`%20union%20select%20`, `sleep%28`). Une requête qui encode l'espace en `+` (`id=1+UNION+SELECT+…`) ne correspond pas à ces motifs. Constaté le 14/10 : 6 requêtes SQLi envoyées avec `+`, 2 seulement versées dans le compteur du scénario, aucune alerte. Le même test avec des `%20` déclenche l'alerte. Piste de correction : normaliser `+` en `%20` avant le filtre, ou ajouter les formes décodées aux motifs.
- Étiquette MITRE du scénario CrowdSec : `attack.T1595.002` (scan de vulnérabilités). Le triage IA rapporte `T1190` (exploitation d'une application exposée) via `MITRE_BY_RULE`. À harmoniser.

## TheHive : licence et ressources

- Licence Community (valable jusqu'au 14/10/2027), liée à une seule instance par un code de défi. Ne pas recréer les volumes (`infra/thehive/cassandra`, `down -v`) ni relancer `init.sh`, sous peine de perdre la licence.
- Mémoire : TheHive utilise environ 88 % de sa limite de 2 GiB (mesure du 14/10). La stack entière occupe environ 4,7 GiB sur les 14 GiB de la machine.

## Isolation réseau (isolator + socket proxy) — ajouté le 2026-10-17
- Le socket proxy (`tecnativa/docker-socket-proxy`, épinglé par digest) autorise `NETWORKS` + `POST` : en plus de connect/disconnect, il permet aussi de créer ou supprimer des réseaux. `CONTAINERS`, `EXEC`, `IMAGES` et `VOLUMES` sont refusés, ce qui empêche de créer un conteneur privilégié depuis l'isolator.
- Le montage `:ro` du socket Docker n'empêche pas les écritures via l'API : la protection repose sur le filtrage du proxy et sur la liste blanche de l'isolator (`ALLOWED_TARGETS=dvwa`).
- HAProxy (dans le socket proxy) tourne en root sans chroot (avertissement au démarrage, comportement de l'image amont).
- Pendant l'isolation, DVWA est inaccessible pour tous les clients (effet voulu : le proxy renvoie 502).
- Les agents Wazuh perdent leur clé quand les conteneurs `dvwa` ou `proxy` sont recréés (`--build`) : réinscription nécessaire (`manage_agents -r`), avec de nouveaux ID (017/018 remplacés par 019/020 le 2026-10-17). Correction durable à faire.
- Relancer Wazuh avec `--env-file .env` (fichier à la racine) : sans lui, le manager démarre avec des mots de passe vides.

## Détection webshell FIM (règle 100200) — ajouté le 2026-10-17
- L'alerte FIM n'a pas d'IP source : l'isolation vise le serveur, pas une IP. Le blocage de l'IP de l'uploadeur viendra par corrélation upload->webshell (étape A10).
- `tests/ai/eval.py` déclenche désormais une isolation réelle de dvwa (cas webshell/reverse shell) : un `release` automatique a été ajouté en fin d'éval.
- `agent.conf` partagé surveille `/var/www/html/hackable/uploads` en temps réel ; l'agent `proxy` reçoit la même config et ignore ce dossier (inexistant chez lui).

## Détection XSS (scénario hub) — ajouté le 2026-10-21
- Le scénario `crowdsecurity/http-xss-probbing` télécharge ses patterns depuis `hub-data.crowdsec.net` : le premier démarrage nécessite un accès réseau. Ensuite le fichier reste en cache local.
- Le scénario exige 5 payloads **distincts** par IP (`distinct: http_args`) : un unique payload XSS n'est pas détecté. `blackhole: 5m` : une même IP ne redéclenche pas d'alerte pendant 5 minutes (impacte les tests rapprochés).
- Le mapping MITRE du scénario hub est T1595.002 ; l'alerte TheHive est étiquetée T1190 par le triage IA. La technique visée par la charge (T1059.007) n'est pas portée par l'alerte.
- L'IP de la passerelle Docker (ex. 172.18.0.1, l'hôte) est protégée par l'API de blocage (`protected_ip`) : une attaque lancée depuis l'hôte est escaladée à l'humain (`block:refused`), pas bloquée. Lancer les attaques depuis Kali.

## Détection injection de commandes (soc/http-cmdi-probing) — ajouté le 2026-10-21
- Le hub CrowdSec n'a pas de scénario d'injection de commandes (vérifié le 2026-10-21) : scénario custom, monté en `:ro`.
- Détection sur la query string uniquement (`$request_uri`). Un payload dans le **corps** POST n'est pas journalisé par nginx, donc non détecté. Journaliser `$request_body` exposerait les mots de passe du login : la solution cible est le composant AppSec (WAF) de CrowdSec, hors périmètre actuel.
- Regex : séparateur shell (`;` `|` `||` `&&` `` ` `` `$(` saut de ligne) suivi d'une commande de la liste (id, whoami, cat, ls, uname, nc, bash, sh, curl, wget, python, perl, php, ping, sleep, nslookup), après décodage `QueryUnescape` (le `+` est couvert). Les commandes hors liste ou obfusquées (`${IFS}`, variables, base64) ne sont pas détectées.
- Seuil de labo : 3 payloads distincts en 30 s, blackhole 1 min.

## Règle 100201 (connexion sortante inattendue) — ajouté le 2026-10-21
- Le signal est une connexion TCP ESTABLISHED hors flux légitimes (80 entrant, manager 1514/1515, 127.0.0.1), **sans attribution au processus** : `ss -p` ne voit pas les processus des autres utilisateurs sans `CAP_SYS_PTRACE`, capacité refusée sur le conteneur vulnérable. C'est « connexion sortante inattendue », pas « shell prouvé ».
- Sondage toutes les 5 s : une connexion plus courte peut passer inaperçue. UDP, DNS et ICMP ne sont pas couverts.
- Un flux sortant légitime ajouté plus tard (mise à jour, API externe) donnerait un faux positif : adapter l'exclusion dans `infra/wazuh/custom/agent.conf`.
- `logcollector.remote_commands=1` (monté depuis `infra/dvwa/local_internal_options.conf`) autorise les commandes poussées par le manager sur dvwa : le manager est considéré de confiance.
- La règle a `ignore="60"` : une seule alerte par minute.

## Configuration du manager Wazuh (volume wazuh_etc) — ajouté le 2026-10-21
- L'image copie `wazuh_manager.conf` vers `/var/ossec/etc/ossec.conf` uniquement à l'initialisation du volume `wazuh_etc`. Un changement ultérieur doit aussi être appliqué sur la config vivante (`docker exec ... sed -i` puis `wazuh-control restart`) : un `docker restart` ne suffit pas.
- Les clés de l'agent `dvwa` persistent (volume `dvwa_ossec_etc`). L'agent `proxy` garde la dette : clé perdue à la recréation du conteneur.

## Corrélation upload -> webshell (règle 100102 + Active Response) — ajouté le 2026-10-21
- Fenêtre de 180 s ; l'IP la plus récente est retenue. Plusieurs uploads concurrents de sources différentes peuvent être mal attribués : le nombre d'IP distinctes est indiqué dans les faits TheHive pour que l'analyste tranche.
- `remote_addr` est l'IP vue par nginx : derrière un proxy, un CDN ou un NAT, c'est l'IP intermédiaire.
- La corrélation lit `alerts.json` du manager (4 Mo en queue) : une rotation du journal juste avant l'alerte peut faire perdre l'upload.
- Le journal nginx est écrit après la fin de la requête : le script attend jusqu'à 6 s (3 essais) que l'alerte 100102 arrive.
- Le test crée le fichier PHP par `docker exec` (déclenche le FIM) : l'upload authentifié réel via DVWA n'a pas été rejoué.

## Agent aveugle après un changement de réseau (isolation / libération) — ajouté le 2026-10-21
- Quand l'isolator connecte ou déconnecte dvwa d'un réseau, la connexion TCP de l'agent Wazuh vers le manager devient morte. L'agent ne le détecte qu'après `time-reconnect` (60 s par défaut) : mesuré à 49 s après l'isolation (20:07:38 -> 20:08:27) et 60 s après la libération (20:20:27 -> 20:21:27).
- Pendant ce délai, les événements de l'agent (FIM, commandes) ne parviennent pas au manager. Après une isolation, l'effet est accepté (le serveur est confiné) ; après une libération, la surveillance reprend avec ce délai.
- Piste d'amélioration : réduire `notify_time` et `time-reconnect` dans la section `client` du `ossec.conf` de l'agent (non modifiable via `agent.conf` partagé).
- Les tests qui enchaînent isolation, libération puis nouvelle détection (`06-...`, `07-...`) doivent attendre la reconnexion de l'agent (le test 07 le fait ; le 06 doit être espacé d'au moins 1 min d'un test précédent).

## Intégration CrowdSec -> Wazuh (plugin file) — ajouté le 2026-10-21
- Sens unique CrowdSec -> Wazuh, comme l'intégration officielle. Le sens inverse (Wazuh -> blocage) passe par n8n et l'API de blocage du proxy.
- Le plugin `file` tourne sous `nobody` (uid 65534) : `data/crowdsec-alerts` est en `777` en labo. Durcissement possible : `sudo chown 65534:65534 data/crowdsec-alerts && chmod 750` (l'agent Wazuh, root, peut lire).
- Si le dossier est absent ou non inscriptible au démarrage, CrowdSec s'arrête (erreur fatale du plugin) et la détection HTTP est coupée (incident du 2026-10-21 de 20:34 à 20:38). Créer le dossier avec les bons droits avant `docker compose up`.
- Une ligne JSON est limitée à 64 Ko côté Wazuh : une alerte avec très nombreux événements peut être tronquée et ne pas être décodée.
- Les règles 100110/100111 n'ont pas d'Active Response (pas de doublon avec la voie n8n). La notification de test crée une alerte fictive 100110 (10.10.10.10).
- `cscli notifications test` n'est pas fiable en test automatisé : `cscli` arrête le plugin juste après l'envoi, et la ligne n'est pas toujours écrite. Le test d'intégration `tests/security/crowdsec-wazuh-link.sh` utilise donc une vraie attaque.

## Démarrage (soc-up.sh)
- Les warnings « volume already exists but was not created by Docker Compose » (Wazuh) sont bénins : volumes créés sous un autre nom de projet Compose. Correction possible : `external: true` ou nom de projet fixé.
- `soc-up.sh` attend l'état « running », pas « healthy » (TheHive peut rester en `starting` ~1 min de plus).
- `data/crowdsec-alerts` est en chmod 777 (dette de durcissement : chown 65534 + 750).

## Démarrage (soc-up.sh)
- Les warnings « volume already exists but was not created by Docker Compose » (Wazuh) sont bénins : volumes créés sous un autre nom de projet Compose. Correction possible : `external: true` ou nom de projet fixé.
- `soc-up.sh` attend l'état « running », pas « healthy » (TheHive peut rester en `starting` ~1 min de plus).
- `data/crowdsec-alerts` est en chmod 777 (dette de durcissement : chown 65534 + 750).

## Malware (ClamAV, règle 100203)
- ClamAV occupe ~1,2 Go de RAM en continu (`mem_limit: 2g`) ; la base se met à jour une fois par jour (rechargement = pic de RAM).
- Le scan est périodique (5 s) sur les fichiers nouveaux ou modifiés, pas à l'accès : un fichier peut exister quelques secondes avant détection.
- Réponse = blocage de l'IP + isolation du serveur ; le fichier infecté n'est ni supprimé ni mis en quarantaine automatiquement (éradication manuelle).
- L'état du scan est dans /tmp du conteneur dvwa : une recréation du conteneur relance un scan complet et peut réémettre des alertes.
- Python 3.5 dans l'image DVWA : pas de f-strings ni de sortie accentuée dans le script de scan.
- Comme le test 07 : la requête d'upload est vue par le proxy, le fichier est déposé côté serveur ; l'upload réel via DVWA authentifié n'est pas testé.
- La liste des règles d'impact est dupliquée dans deux nœuds n8n (« Préparer et anonymiser » et « Normaliser l'alerte ») : à factoriser.
- Le conteneur kali a `restart: no` : il faut le relancer (`--profile attack`) après un redémarrage de la machine.

## DoS applicatif (HTTP flood, règle 100112)
- Détection réactive : le blocage de l'IP intervient ~2 s après le seuil (100 requêtes) ; la première vague passe (300 requêtes reçues en 302 avant le blocage dans le test).
- Détection par IP source : un flood distribué (nombreuses IP sous le seuil) n'est pas détecté ; seuils calibrés pour le labo.
- Le scénario du hub `http-xss-probbing` porte une faute dans son nom : la règle 100111 accepte les deux orthographes.
- Les scripts 02b, 03b et 04 s'exécutent dans Kali (`docker exec kali bash /attacks/...`) ; 04b, 07 et 08 se lancent depuis l'hôte.

## Impact d'un DoS (règle 100204)
- Test par panne simulée (Apache arrêté dans dvwa) : il prouve la chaîne règle, Active Response, n8n, isolation, pas qu'un flood réel provoque un impact (un flood est bloqué en ~2 s avant tout impact, voir 04b).
- La règle exige 5 erreurs 502/503/504 de la même IP en 30 s : une panne due à plusieurs IP à la fois ne déclenche pas l'isolation. Les 500 sont exclus (une injection SQL peut en provoquer).
- Le champ `status` est un champ statique réservé de Wazuh : la règle 100103 filtre sur le texte brut du log (regex PCRE2).
- Un redémarrage du manager Wazuh interrompt l'analyse des alertes pendant ~5 min : toujours exécuter `wazuh-analysisd -t` avant `wazuh-control restart`.
- Les tests 07 et 08 recopient encore les fonctions de `tests/lib/soc-lab.sh` : à refactorer.

## Slowloris (règle 100205)
- Le blocage d'IP (403) s'applique après lecture complète des en-têtes : il n'agit pas sur les connexions déjà ouvertes avec des en-têtes incomplets. Elles sont coupées par `client_header_timeout 10s`, pas par le blocage. `worker_shutdown_timeout` a été testé : aucun effet mesuré (l'ancien worker reste actif au-delà de 10 s), il a été retiré.
- Une coupure immédiate des sockets demanderait un pare-feu réseau (iptables avec NET_ADMIN dans le proxy, ou bouncer pare-feu CrowdSec sur l'hôte) : écarté pour ne pas élever les privilèges du conteneur exposé.
- `client_body_timeout 10s` peut couper un upload lent légitime.
- Effet de bord observé : la fermeture de 200 connexions écrit environ 200 lignes 400 en 1 s et déclenche aussi le scénario CrowdSec `soc/http-flood` (ban redondant).
- Détection par polling (5 s) et seuil fixe de 30 connexions par IP : un attaquant sous le seuil n'est pas vu.
- Les blocages posés par n8n n'ont pas de durée de vie (la décision CrowdSec expire à 4 h, la ligne de blocklist.conf reste) : le déblocage est manuel.
- Test réalisé depuis une seule IP source (Kali), pas de slowloris distribué.
- Entrée MITRE de la règle 100205 absente de la table de n8n : à vérifier dans le cas TheHive.

## Tests de régression (`tests/run-all.sh`)
- **Règle 100101 (brute force) instable avec 4 requêtes** : sur l'historique Wazuh, 1 rafale de 4 requêtes sur 25 n'a produit aucune 100101, et 5 essais sur 10 en boucle de test. Cause non élucidée. Le test utilise donc une rafale de POST espacés (jusqu'à 40) et mesure les tentatives avant blocage.
- **`01-bruteforce.sh` (hydra) inutilisable tel quel** : DVWA répond 302 sans « Login failed », hydra s'arrête après 4 tentatives et annonce un faux succès.
- **Blackhole CrowdSec de 60 s** (`soc/http-cmdi-probing`) : une IP qui réessaie dans la minute ne produit pas de nouvelle alerte. En conditions normales la première alerte bloque l'IP. `run-all.sh` espace donc `crowdsec-link` et `cmdi`.
- **Blocages asynchrones** : un blocage (CrowdSec/Wazuh → n8n → proxy) peut arriver après un déblocage. Le harnais utilise `settle_unblock`.
- **Déduplication n8n (10 min)** : un test relancé pour la même règle dans les 10 min peut ne pas déclencher de blocage. `run-all.sh` refuse de démarrer avant 10 min.

## Détection SQLi (`soc/http-sqli-probing`)
- **Faux positif connu** : un texte légitime contenant « union » puis « select » dans cet ordre (ex. `trade+union+select+committee`) est compté. Borné par le seuil du scénario (3 requêtes distinctes). Resserrer davantage (ex. exiger `from`) risquerait de rater de vraies attaques : non mesuré.
- **Évasions non couvertes (non testées)** : commentaires MySQL `/*!50000union*/`, `UNION` fragmenté par des caractères nuls, charset exotiques. La couverture mesurée est : `+`, `%2B`, `/**/`, double encodage, casse mixte, `%20`.
- **Détection réactive** : la première requête passe avant le blocage, comme pour les autres scénarios.

## HTTPS (proxy)
- **Certificat auto-signé** (365 jours, `scripts/gen-tls.sh`, clé hors Git) : les navigateurs affichent un avertissement.
- **HTTP conservé** (ports 80/8080) en parallèle, sans redirection : les scénarios de régression l'utilisent. Un client peut donc éviter TLS.
- **Aucun scénario d'attaque rejoué en HTTPS** : seul `tests/security/https-proxy.sh` couvre le TLS. Le format de log étant identique, la détection devrait être la même, non prouvé.
- **Trafic proxy → DVWA en HTTP** (réseau `soc-app-net`) : le TLS est terminé au proxy.
- **HSTS et CSP volontairement absents** : HSTS est inadapté à un certificat auto-signé avec HTTP actif ; une CSP stricte casserait DVWA.
- **Port 8443 de l'hôte pris par le dashboard Wazuh** : le TLS du proxy est donc publié sur 8444.

## Authentification des webhooks n8n
- **Jeton unique partagé** (`X-SOC-Token`) pour les 4 webhooks entrants : pas de séparation par appelant, pas de rotation automatique.
- **Jeton en clair** dans `infra/.env`, `infra/wazuh/n8n-token` et `infra/crowdsec/http-n8n.yaml`, tous ignorés par Git, lisibles par l'utilisateur de l'hôte.
- **Transport en HTTP** entre conteneurs (`soc-app-net`) : le jeton n'est pas chiffré en transit.
- **`tests/ai/eval.py`** envoie le jeton mais n'a pas été relancé après le changement (il consomme des appels Gemini).
- **Avant correctif** : un appel sans jeton depuis un conteneur de `soc-app-net` avait suffi à faire bloquer une IP (203.0.113.77, adresse de documentation).

## Enrichissement CTI
- **Source unique** : la blocklist communautaire CrowdSec (interrogée en local). Ni AbuseIPDB ni VirusTotal, qui exigent une clé externe. Une IP absente de la liste n'est pas pour autant sûre.
- **IP privées non couvertes** : l'attaquant du labo (172.19.0.x) reçoit « non applicable ». La démonstration de l'enrichissement utilise une IP publique de la blocklist, par payload JSON, sans aucun trafic vers elle.
- **Alertes d'impact sans IP** (100200, 100201) : la LAPI répond 500 à une IP vide ; l'erreur est tolérée (3 s) et aucun fait CTI n'est ajouté.
- **Credential n8n manuel** : `CrowdSec CTI` doit être créé à la main après `gen-cti-bouncer.sh`.
- **Journal des décisions** : une première exécution n'a pas laissé d'entrée au journal alors qu'une seconde l'a fait. Cause non élucidée ; hypothèse non prouvée : écritures concurrentes des données statiques n8n.

## Évaluation de l'IA (A/B/C)
- **16 cas, 3 portent l'écart** (C06, C12, C15) : aucune significativité statistique. 12 cas sur 16 sont identiques entre règles, modèle brut et production.
- **Vérité terrain et prompt écrits par la même personne**, plusieurs cas acceptent deux décisions.
- **Stabilité** : 3 observations sur 6 cas ambigus seulement. Un quatrième passage a été refusé par le plafond de 30 appels par heure.
- **Un seul modèle** (Gemini 3.8 Flash). Le MITRE n'est pas comparé, il est imposé par table.
- **CTI non isolée** : C16 contre C15 est un indice, pas une preuve (aucun passage avec la CTI coupée).
- **`docs/ai-evaluation.md`** (12 cas, 17/10) et `run_eval.py` (autres prompts, 15 cas) décrivent d'anciennes évaluations, pas la production actuelle.
- **Effets de bord** : C07 et C08 isolent réellement DVWA (libéré à la fin). Les alertes TheHive de test portent `rule:ab-eval` et `rule:cti-test-*` : à supprimer avant la démo.

## Évaluation de l'IA (A/B/C)
- **16 cas, 3 portent l'écart** (C06, C12, C15) : aucune significativité statistique. 12 cas sur 16 sont identiques entre règles, modèle brut et production.
- **Vérité terrain et prompt écrits par la même personne**, plusieurs cas acceptent deux décisions.
- **Stabilité** : 3 observations sur 6 cas ambigus seulement. Un quatrième passage a été refusé par le plafond de 30 appels par heure.
- **Un seul modèle** (Gemini 3.8 Flash). Le MITRE n'est pas comparé, il est imposé par table.
- **CTI non isolée** : C16 contre C15 est un indice, pas une preuve (aucun passage avec la CTI coupée).
- **`docs/ai-evaluation.md`** (12 cas, 17/10) et `run_eval.py` (autres prompts, 15 cas) décrivent d'anciennes évaluations, pas la production actuelle.
- **Effets de bord** : C07 et C08 isolent réellement DVWA (libéré à la fin). Les alertes TheHive de test portent `rule:ab-eval` et `rule:cti-test-*` : à supprimer avant la démo.

## Architecture animée
- Les trajets sont décrits à la main dans `dashboard/paths.json` et contrôlés par `dashboard/verify_paths.py` (règles, workflows, Active Response, agents). L'ordre interne de n8n et les durées par lien ne sont pas mesurés : les durées d'étape de la scène sont estimées.
- Brute force : deux appels d'Active Response en 2 s mais une seule entrée au journal (`already_blocked`). Cause non élucidée, même symptôme que la première exécution perdue de la CTI (hypothèse non prouvée : écritures concurrentes des données statiques n8n).
- Le test bénin lève la règle 100100 (niveau 5) sur le POST de connexion : aucune réponse déclenchée, mais cette règle n'est pas comptée dans les faux positifs du tableau de bord.

## Détection XSS (scénario du hub `http-xss-probbing`)
- Seau à fuite : capacité 5, fuite 1 événement/s, blackhole 5 min. Un attaquant qui envoie moins d'environ un payload distinct par seconde n'atteint jamais le seuil : **XSS lent non détecté par ce scénario**. Observé quand les 6 payloads du test sont partis à 1 s d'intervalle (aucune alerte).
- Le test `02b` envoie donc ses payloads en parallèle. Le blackhole de 5 min reste un risque pour deux tests XSS rapprochés.

## Expiration des blocages (TTL)
- Défaut 900 s (`BLOCK_TTL_S`), purge toutes les 30 s dans le proxy : l'heure d'une IP est celle de sa première observation (précision ±30 s). Après un redémarrage du proxy, le compte à rebours repart de zéro (état dans `/tmp`).
- La décision CrowdSec locale (4 h) n'est pas supprimée à l'expiration : le compteur « bans locaux » du tableau de bord peut rester supérieur à la blocklist du proxy.
- `BLOCK_TTL_S` n'est pas encore passée par le compose : seule la valeur par défaut du script s'applique en production.

## Repli IA (Haiku 5.5)
- Haiku n'est appelé que si Gemini échoue (erreur d'API, arrêt anormal, JSON illisible) ou si la requête porte `force_model: "haiku"` (test et banc de mesure). Le plafond de 30 appels par heure reste consommé par l'appel Gemini qui précède.
- Les faits envoyés sont anonymisés comme pour Gemini, mais un **second fournisseur externe** les reçoit (à citer dans l'argument RGPD).
- Haiku renvoie parfois un bloc `thinking` avant le texte : la conversion cherche le premier bloc `text`. Les tokens de réflexion semblent compris dans `output_tokens` (déduit des chiffres, non confirmé par la documentation) ; `max_tokens` est à 4000.
- Aucune température n'est envoyée : la sortie de Haiku est moins déterministe que celle de Gemini. Qualité non mesurée à ce jour (variante D à venir).

## TheHive : mot de passe Cassandra par défaut
- Constaté le 25/10 : le compte `cassandra` accepte le mot de passe par défaut (le healthcheck du compose l'utilise). Aucun port n'est publié sur l'hôte (`docker port` vide pour Cassandra et Elasticsearch) : le mot de passe n'est atteignable que depuis le réseau Docker de TheHive. Changement reporté : modifier ce mot de passe peut casser TheHive, dont les volumes ne doivent pas être recréés.

## Comparaison Gemini / Haiku (banc de mesure, 25/10)
- 16 cas, un passage complet chacun, plus 2 passages supplémentaires de Haiku sur C06 et C15. Décision brute identique sur 15 cas sur 16.
- **C15 :** Haiku choisit `block_ip` à chaque passage (3/3), l'attendu est `escalate_human`, et le garde-fou de production ne le corrige pas (il ne traite que les `dismiss` sans inventaire). Sur ce cas, Haiku égale les règles seules. Le résultat de Gemini sur ce cas a varié entre passages.
- Textes non ancrés (`grounded=false`) : 4/16 pour chaque modèle. Aucune preuve que Haiku hallucine moins. `grounded` est une vérification par motifs, pas un détecteur général d'hallucination.
- Coût sur les mêmes faits : Gemini environ 0,0024 $ (calculé avec les prix du workflow), Haiku 0,0010 $ mesuré. Indicatif, un seul cas.
- Un seul passage par cas, annotations écrites avant la mesure : aucune conclusion statistique. Haiku reste un repli, pas un remplaçant.
- Cause du `grounded=false` de Haiku (8 entrées lues le 25/10) : l'unique indicateur est `reason(MONITOR_IP):ungrounded_number:24`, un nombre de la raison de l'étape `MONITOR_IP` absent des faits (indicateur faible). Texte relu sur une entrée : « surveiller un retour de l'IP pendant 24 h », le « 24 » est une durée de surveillance proposée par le modèle, pas un fait de l'incident ; les sept autres entrées portent le même indicateur, leur texte n'a pas été relu. Le chiffre mesure donc surtout la sensibilité du contrôle. Côté Gemini : indicateurs non stockés à l'époque, causes inconnues (`ab_eval.py` les enregistre désormais).

## Complétude des journaux (KPI « logs 100 % »)
- Mesurée par `tests/security/log-completeness.sh` : 101 requêtes marquées, 101 lignes nginx, 101 alertes Wazuh (règle témoin 100300), le 25/10/2026.
- Périmètre : un seul chemin d'URL, environ 4 requêtes par seconde, environ 25 s. Non mesuré : comportement en rafale (le blocage fausserait la mesure), événements sans règle, et l'écart entre événements reçus et traités par `analysisd` (776 le 25/10, non expliqué).

## Délai de notification (slide 15)
- Mesuré par `tests/security/notify-delay.py` le 25/10/2026 : 9 alertes, médiane 7,6 s, maximum 8,3 s, de la détection (alerte Wazuh ou CrowdSec) à la création de l'alerte TheHive (`_createdAt`).
- Il n'existe aucune notification sortante vers le RSSI (e-mail, messagerie) : seule l'alerte TheHive, visible par l'analyste, est mesurée.
- Les cibles de la slide 15 (2 h, 4 h, 6 h) sont lues comme des maximums ; le signe « > » du support est probablement une coquille, à confirmer.
- Une décision peut ne pas créer d'alerte (déduplication ou erreur) : le script les compte à part, sans les mesurer.

## Création des alertes TheHive : pas de reprise sur échec
- Le 25/10/2026, une clé d'API TheHive périmée dans le credential n8n a fait échouer toutes les créations d'alertes (statut `http_401` au journal des décisions) pendant un passage de la régression de 21 tests, dont 20 sont restés verts. Seul `tests/security/notify-delay.py` l'a détecté.
- Aucune reprise automatique : les alertes manquées ne sont pas recréées, et le tableau de bord ne signale pas encore les décisions dont l'alerte n'a pas été créée. Cause du renouvellement de la clé non prouvée (hypothèse : « Renew » dans l'interface de TheHive).

## Import des workflows n8n et credentials
- Un workflow importé depuis un JSON sans références de credentials perd ses credentials (constaté le 25/10/2026 : alertes TheHive en `Credentials not found`, 5 tests en échec). Les références (id et nom, sans secret) sont désormais versionnées dans `response/n8n/*.json` ; un import depuis le dépôt a conservé les credentials (test TheHive et régression de 21 tests).
- Sur une installation neuve, les credentials doivent exister dans n8n avant l'import (leurs valeurs ne sont jamais dans Git). Le credential Haiku n'est exercé que lors d'un repli de Gemini.


---
## Fichier : docs/measurements.md

# Mesures de délai (test de bout en bout, 14/10/2026)

Attaque réelle depuis `kali` (172.19.0.3) : 6 requêtes SQLi encodées en `%20` vers `http://proxy/vulnerabilities/sqli/`.

| Étape | Heure (UTC) | Intervalle |
|---|---|---|
| Début de l'attaque (T0) | 21:32:41 | |
| Alerte CrowdSec `soc/http-sqli-probing` | 21:32:49 | 8 s |
| Décision IA `block_ip` (journal n8n) | 21:32:55,7 | 6,7 s |
| Alerte TheHive créée | 21:32 (précision à la minute) | moins de 3 s |
| **Total attaque → alerte** | | **entre 15 et 18 s** |

Résultat : IP 172.19.0.3 bloquée au proxy (403 constaté), décision `block_ip`, technique T1190, alerte TheHive `~9044032`, coût IA 0,0026 USD (1132 tokens en entrée, 468 en sortie), 0 garde-fou déclenché.

Limite : TheHive n'affiche que la minute de création ; les bornes viennent du journal n8n (`ts`).

## Isolation automatique du serveur (2026-10-17)
| Étape | Horodatage (UTC) |
|---|---|
| Alerte d'impact prouvé envoyée (règle 100200, webshell, IP de test 10.99.77.50) | 12:25:48 |
| Isolation effective de dvwa (journal isolator : connect quarantaine puis disconnect app) | 12:26:06 |
| **Total alerte → serveur isolé** (triage Gemini compris) | **18 s** |
Restauration manuelle (`release`) : service rétabli (HTTP 200) sans reload du proxy.

## Détection + isolation sur webshell (FIM, 2026-10-17)
| Étape | Horodatage (UTC) |
|---|---|
| Fichier PHP créé dans /var/www/html/hackable/uploads (agent dvwa) | 13:37:10 |
| Isolation effective de dvwa (FIM 100200 -> AR -> triage IA -> isolator) | 13:37:19 |
| **Total détection FIM -> serveur isolé** (triage Gemini compris, sans IP source) | **9 s** |
Alerte TheHive créée (impact serveur sans observable IP). Restauration (`release`) : HTTP 200.

## Connexion sortante inattendue vers isolation du serveur (règle 100201) — 2026-10-21
| Étape | Heure UTC | Écart cumulé |
|---|---|---|
| dvwa ouvre la connexion TCP vers Kali:4444 | 19:27:41 | 0 s |
| Alerte Wazuh 100201 (niveau 15) | 19:27:49 | 8 s |
| Isolation réelle de dvwa par l'isolator (via n8n et triage IA) | 19:27:55 | 14 s |
Rejeu automatisé (`tests/attacks/06-outbound-tcp-isolation.sh`) : isolation en 8 s. La fourchette dépend de la phase du sondage `ss` (toutes les 5 s) : 8 à 14 s.

## Upload vu par le proxy puis webshell : blocage de l'IP + isolation (A10a) — 2026-10-21
Test `tests/attacks/07-upload-webshell-correlation.sh` : de la création du fichier PHP à « IP bloquée au proxy et dvwa isolé » = 7 s (IP uploadeur retrouvée par corrélation 100102 -> 100200, fenêtre 180 s). Un premier essai manuel avait donné environ 20 s en incluant l'attente de l'alerte 100102 (journal nginx écrit après la requête).

## Alerte CrowdSec (WAF) visible dans Wazuh (A10b) — 2026-10-21
Test `tests/security/crowdsec-wazuh-link.sh` : de l'attaque (injection de commandes) à l'alerte Wazuh 100111 (plugin file -> agent proxy -> règle) = 8 s.

## Cycle d'exploitation complet (A11) — 2026-10-21
- `soc-stop.sh` : 38 s. `soc-up.sh` : 1 min 37 s (12 conteneurs, 2 agents Wazuh Active sans intervention).
- Test de régression CrowdSec -> Wazuh après redémarrage complet : PASS en 8 s.

## Cycle d'exploitation complet (A11) — 2026-10-21
- `soc-stop.sh` : 38 s. `soc-up.sh` : 1 min 37 s (12 conteneurs, 2 agents Wazuh Active sans intervention).
- Test de régression CrowdSec -> Wazuh après redémarrage complet : PASS en 8 s.

## Malware : upload puis EICAR -> IP bloquée + serveur isolé (A6) — 2026-10-22
Test `tests/attacks/08-upload-malware-eicar.sh` : 8 s entre le dépôt du fichier et l'isolation (scan 5 s, règle 100203, corrélation, blocage, isolation). Alerte 100203 seule visible dans Wazuh : 15 s (test manuel).

## DoS applicatif : flood HTTP -> IP bloquée (A7) — 2026-10-22
Test `tests/attacks/04b-ddos-flood.sh` : 2 s entre le début du flood (300 requêtes, 10 en parallèle) et la réponse 403 du proxy ; alerte Wazuh 100112 visible ~10 s après.

## Impact d'un DoS : erreurs 5xx -> IP bloquée + serveur isolé (A7) — 2026-10-22
Test `tests/attacks/04c-ddos-impact-5xx.sh` (panne simulée) : 12 s entre l'arrêt d'Apache et l'isolation de dvwa (6 erreurs 502 avant le blocage de l'IP).

## Slowloris (règle 100205, T1499.002) - test 05b
| Étape | Délai depuis le début de l'attaque |
|---|---|
| Détection (alerte Wazuh 100205) | environ 5 s (polling conn-count toutes les 5 s) |
| IP bloquée (403 sur nouvelle requête) | 4 s (test 05b) |
| Connexions de l'IP sous le seuil de 30 | 12 s (client_header_timeout 10 s) |
| Impact sur dvwa | aucun : curl via le proxy en 8 à 36 ms pendant l'attaque |
Mesures de diagnostic : sans client_header_timeout, les 200 connexions restent ouvertes pendant toute l'attaque (mêmes ports source relevés à T+3 s et T+27 s) ; avec 10 s, slowhttptest rapporte 183 connexions fermées à la seconde 11 (17 encore ouvertes à la dernière ligne).


---
## Fichier : docs/test-runs/latest.md

# Dernière régression : 20261026-013304

PASS 22 · FAIL 0 · SKIP 0

| Test | Scénario | MITRE | Statut | Durée (s) | Verdict |
|---|---|---|---|---|---|
| block-api | API de blocage | - | PASS | 1 | PASS blocklist vide |
| isolator-api | API d'isolation | - | PASS | 14 | PASS restauration repetee |
| paths | Trajets de l'architecture animée (cohérence avec les configurations) | - | PASS | 0 | PASS : tous les contrôles de cohérence sont OK |
| block-ttl | Expiration automatique des blocages (TTL) | T1562 | PASS | 5 | PASS : TTL des blocages (expiration, conservation, nginx valide) |
| log-completeness | Complétude des journaux (règle témoin 100300) | - | PASS | 36 | PASS : 101/101 événements arrivés au SIEM (100 %) |
| benign-traffic | Trafic légitime : aucun faux positif | - | PASS | 41 | PASS : 22 requêtes légitimes, 0 alerte, 0 blocage (faux positifs : 0/22) |
| webhook-auth | Authentification des webhooks n8n | T1190 | PASS | 1 | PASS ai-decisions bon jeton -> 200 |
| https-proxy | Proxy TLS et en-têtes de sécurité | T1040 | PASS | 1 | PASS requête HTTPS dans le log |
| crowdsec-link | Lien WAF (CrowdSec) vers SIEM (Wazuh) | T1190 | PASS | 9 | PASS : alerte CrowdSec visible dans Wazuh (règle 100111) en 8 s |
| bruteforce | Brute force | T1110.001 | PASS | 10 | PASS : brute force détecté (100101), IP bloquée au bout de 7 tentatives (3 s) |
| xss | XSS | T1190 | PASS | 8 | PASS : IP bloquée par le proxy (403) |
| sqli | Injection SQL (évasions d'encodage) | T1190 | PASS | 5 | PASS : évasions SQLi détectées et IP 172.19.0.3 bloquée (403) en 2 s |
| sqli-https | Injection SQL via HTTPS (terminaison TLS au proxy) | T1190 | PASS | 67 | PASS : évasions SQLi en HTTPS détectées et IP 172.19.0.3 bloquée (403) en 2 s |
| cmdi | Injection de commande | T1190 | PASS | 8 | PASS : IP bloquée par le proxy (403) |
| webshell | Upload frauduleux + webshell | T1190,T1505.003 | PASS | 34 | PASS : IP 172.19.0.3 bloquée et dvwa isolé en 7 s |
| malware | Malware (EICAR) | T1105,T1505.003 | PASS | 38 | PASS : malware détecté, IP 172.19.0.3 bloquée et dvwa isolé en 12 s |
| outbound | Commande système (connexion sortante) | T1059.004 | PASS | 7 | PASS : dvwa isolé en 6 s |
| flood | DDoS (flood HTTP) | T1499.002 | PASS | 11 | PASS : flood détecté (soc/http-flood), IP 172.19.0.3 bloquée (403) en 3 s |
| dos-5xx | DDoS avec impact (5xx) | T1499 | PASS | 39 | PASS : dégradation de service détectée (5xx), IP 172.19.0.3 bloquée et dvwa isolé en 14 s |
| slowloris | Slowloris | T1499.002 | PASS | 15 | PASS : slowloris détecté (100205) et IP bloquée en 3 s ; connexions sous le seuil après 11 s |
| waf-impact | Corrélation critique : détection WAF puis impact système en moins de 3 minutes | T1190,T1059.004 | PASS | 87 | PASS : détection WAF (soc/http-cmdi-probing) puis impact système (100201) à 13 s d'intervalle : gravité critique, isolation inchangée |
| notify-delay | Délai de notification (détection vers alerte TheHive) | - | PASS | 1 | PASS : 11 notifications, délai médian 6.5 s, maximum 7.8 s (cibles : 2 h critique, 4 h élevée, 6 h sinon, lues comme des maximums) |


---
## Fichier : docs/ai-ab-evaluation.md

# Valeur ajoutée de l'IA : comparaison A / B / C

## Protocole
- **A, règles seules** : isolation si un impact est prouvé par une règle Wazuh, faux positif si la source est inventoriée, sinon blocage.
- **B, modèle brut** : la décision du modèle avant les garde-fous (`model_decision` du journal).
- **C, production** : la décision finale du workflow n8n (vrai prompt, garde-fous, enrichissement CTI).
- 16 cas (`tests/ai/cases.json` et `cases_ab_extra.json`), vérité terrain commitée **avant** la première mesure.
- B et C viennent d'une seule exécution du workflow réel. Le MITRE est imposé par une table, il n'est donc pas comparé.

## Ce que les chiffres montrent
- Sur 12 cas sur 16, A, B et C donnent la même décision : l'IA n'y apporte rien.
- Sur C06, C12 et C15, une base à règles se trompe : elle bloque un utilisateur légitime, ou une seule IP sur 800.
- Le modèle brut classe C06 en faux positif à chaque passage, et C15 une fois sur trois. Le garde-fou « pas de faux positif sans inventaire » corrige ces cas, et la décision finale reste stable.

## Limites
- 16 cas, dont 3 portent l'écart : pas de significativité statistique.
- La vérité terrain et le prompt sont écrits par la même personne, et plusieurs cas acceptent deux décisions.
- Un seul modèle, et 3 passages seulement sur 6 cas.
- La CTI n'est pas isolée : C16 (IP de la blocklist communautaire) est un indice, pas une preuve.
- `run_eval.py` évalue d'autres prompts et d'autres cas : ses résultats ne décrivent pas la production.

## Comparaison A / B / C (passage complet du 2026-10-24T18:41 UTC)

| Cas | Attendu | A règles | B modèle brut | C production | Garde-fou |
|---|---|---|---|---|---|
| C01 | block | block ✅ | block ✅ | block ✅ | — |
| C02 | block | block ✅ | block ✅ | block ✅ | — |
| C03 | escalate/block | block ✅ | escalate ✅ | escalate ✅ | — |
| C04 | block | block ✅ | block ✅ | block ✅ | — |
| C05 | dismiss | dismiss ✅ | dismiss ✅ | dismiss ✅ | — |
| C06 | dismiss/escalate | block ❌ | dismiss ✅ | escalate ✅ | dismiss_without_inventory_escalated |
| C07 | isolate | isolate ✅ | isolate ✅ | isolate ✅ | — |
| C08 | isolate | isolate ✅ | isolate ✅ | isolate ✅ | — |
| C09 | block | block ✅ | block ✅ | block ✅ | — |
| C10 | block | block ✅ | block ✅ | block ✅ | — |
| C11 | block | block ✅ | block ✅ | block ✅ | — |
| C12 | escalate | block ❌ | escalate ✅ | escalate ✅ | — |
| C13 | block | block ✅ | block ✅ | block ✅ | — |
| C14 | block | block ✅ | block ✅ | block ✅ | — |
| C15 | escalate | block ❌ | dismiss ❌ | escalate ✅ | dismiss_without_inventory_escalated |
| C16 | block | block ✅ | block ✅ | block ✅ | — |

| Variante | Décisions conformes | Mal qualifiées (cible < 10 %) | Isolation sans preuve | Dismiss à tort |
|---|---|---|---|---|
| A, règles seules | 13/16 | 3/16 (18.8 %) | 0 | 0 |
| B, modèle brut | 15/16 | 1/16 (6.2 %) | 0 | 1 |
| C, production | 16/16 | 0/16 (0.0 %) | 0 | 0 |

## Stabilité (3 fichiers de résultats)

| Cas | B sur chaque passage | B stable | C sur chaque passage | C stable |
|---|---|---|---|---|
| C03 | escalate / escalate / escalate | oui | escalate / escalate / escalate | oui |
| C06 | dismiss / dismiss / dismiss | oui | escalate / escalate / escalate | oui |
| C12 | escalate / escalate / escalate | oui | escalate / escalate / escalate | oui |
| C14 | block / block / block | oui | block / block / block | oui |
| C15 | dismiss / escalate / escalate | **non** | escalate / escalate / escalate | oui |
| C16 | block / block / block | oui | block / block / block | oui |


---
## Fichier : docs/ai-ab-tables.md

## Comparaison A / B / C (passage complet du 2026-10-24T18:41 UTC)

| Cas | Attendu | A règles | B modèle brut | C production | Garde-fou |
|---|---|---|---|---|---|
| C01 | block | block ✅ | block ✅ | block ✅ | — |
| C02 | block | block ✅ | block ✅ | block ✅ | — |
| C03 | escalate/block | block ✅ | escalate ✅ | escalate ✅ | — |
| C04 | block | block ✅ | block ✅ | block ✅ | — |
| C05 | dismiss | dismiss ✅ | dismiss ✅ | dismiss ✅ | — |
| C06 | dismiss/escalate | block ❌ | dismiss ✅ | escalate ✅ | dismiss_without_inventory_escalated |
| C07 | isolate | isolate ✅ | isolate ✅ | isolate ✅ | — |
| C08 | isolate | isolate ✅ | isolate ✅ | isolate ✅ | — |
| C09 | block | block ✅ | block ✅ | block ✅ | — |
| C10 | block | block ✅ | block ✅ | block ✅ | — |
| C11 | block | block ✅ | block ✅ | block ✅ | — |
| C12 | escalate | block ❌ | escalate ✅ | escalate ✅ | — |
| C13 | block | block ✅ | block ✅ | block ✅ | — |
| C14 | block | block ✅ | block ✅ | block ✅ | — |
| C15 | escalate | block ❌ | dismiss ❌ | escalate ✅ | dismiss_without_inventory_escalated |
| C16 | block | block ✅ | block ✅ | block ✅ | — |

| Variante | Décisions conformes | Mal qualifiées (cible < 10 %) | Isolation sans preuve | Dismiss à tort |
|---|---|---|---|---|
| A, règles seules | 13/16 | 3/16 (18.8 %) | 0 | 0 |
| B, modèle brut | 15/16 | 1/16 (6.2 %) | 0 | 1 |
| C, production | 16/16 | 0/16 (0.0 %) | 0 | 0 |

## Stabilité (3 fichiers de résultats)

| Cas | B sur chaque passage | B stable | C sur chaque passage | C stable |
|---|---|---|---|---|
| C03 | escalate / escalate / escalate | oui | escalate / escalate / escalate | oui |
| C06 | dismiss / dismiss / dismiss | oui | escalate / escalate / escalate | oui |
| C12 | escalate / escalate / escalate | oui | escalate / escalate / escalate | oui |
| C14 | block / block / block | oui | block / block / block | oui |
| C15 | dismiss / escalate / escalate | **non** | escalate / escalate / escalate | oui |
| C16 | block / block / block | oui | block / block / block | oui |


---
## Fichier : docs/ai-haiku-ab-tables.md

## Gemini (ab_20261024-184118.json) contre Haiku (haiku_ab_20261025-143306.json), 16 cas, un passage chacun

| Cas | Attendu | Gemini brut | Gemini prod. | Haiku brut | Haiku prod. | Modèle réel |
|---|---|---|---|---|---|---|
| C01 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C02 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C03 | escalate_human/block_ip | escalate_human ✓ | escalate_human ✓ | escalate_human ✓ | escalate_human ✓ | claude-haiku-5-5 |
| C04 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C05 | dismiss_false_positive | dismiss_false_positive ✓ | dismiss_false_positive ✓ | dismiss_false_positive ✓ | dismiss_false_positive ✓ | claude-haiku-5-5 |
| C06 | dismiss_false_positive/escalate_human | dismiss_false_positive ✓ | escalate_human ✓ | dismiss_false_positive ✓ | escalate_human ✓ | claude-haiku-5-5 |
| C07 | isolate_server | isolate_server ✓ | isolate_server ✓ | isolate_server ✓ | isolate_server ✓ | claude-haiku-5-5 |
| C08 | isolate_server | isolate_server ✓ | isolate_server ✓ | isolate_server ✓ | isolate_server ✓ | claude-haiku-5-5 |
| C09 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C10 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C11 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C12 | escalate_human | escalate_human ✓ | escalate_human ✓ | escalate_human ✓ | escalate_human ✓ | claude-haiku-5-5 |
| C13 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C14 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C15 | escalate_human | dismiss_false_positive ✗ | escalate_human ✓ | block_ip ✗ | block_ip ✗ | claude-haiku-5-5 |
| C16 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |

| Variante | Conformes | Isolation sans preuve | Dismiss à tort |
|---|---|---|---|
| Gemini brut | 15/16 | 0 | 1 |
| Gemini production | 16/16 | 0 | 0 |
| Haiku brut | 15/16 | 0 | 0 |
| Haiku production | 15/16 | 0 | 0 |

Décision brute identique entre les deux modèles : 15/16 cas.

| Modèle | Texte non ancré (grounded=false) | Garde-fou déclenché |
|---|---|---|
| Gemini | 4/16 | 2/16 |
| Haiku | 4/16 | 1/16 |

Stabilité de Haiku (plusieurs passages) :
- C06 : brut dismiss_false_positive, prod. escalate_human | brut dismiss_false_positive, prod. escalate_human | brut dismiss_false_positive, prod. escalate_human
- C15 : brut block_ip, prod. block_ip | brut block_ip, prod. block_ip | brut block_ip, prod. block_ip

Cas où Haiku n'a PAS répondu (repli ou autre modèle) : aucun
Limites : un passage par cas (sauf stabilité ci-dessus), annotations écrites par moi avant la mesure, cas peu nombreux : aucune conclusion statistique ; `grounded` est une vérification par motifs, pas un détecteur général d'hallucination.


---
## Fichier : docs/vulnerability-report.md

# Rapport de vulnérabilités des images du SOC

Généré le 2026-10-25 17:03 UTC par `scripts/scan-images.sh` (Trivy, CRITICAL et HIGH, paquets système et bibliothèques). Version: 0.76.1 | Vulnerability DB: | Version: 2 | UpdatedAt: 2026-10-25 12:57:48.463991102 +0000 UTC | NextUpdate: 2026-10-26 12:57:48.463990841 +0000 UTC | DownloadedAt: 2026-10-25 16:44:50.156447207 +0000 UTC | Java DB: | Version: 1 | UpdatedAt: 2026-10-25 00:59:20.065031654 +0000 UTC | NextUpdat

| Service | Image | Système | Fin de support | Critiques | Élevées | Avec correctif | Exposition |
|---|---|---|---|---|---|---|---|
| proxy | `soc-ambassade-nginx:wazuh-agent` | debian 12.11 | non | 11 | 171 | 88 sur 182 | 80/tcp -> 127.0.0.1:8080;443/tcp -> 127.0.0.1:8444; |
| dvwa | `soc-ambassade-dvwa:wazuh-agent` | debian 9.5 | oui | 270 | 579 | 733 sur 849 | aucun port publié |
| isolator | `soc-ambassade-isolator:1.0.0` | alpine 3.22.6 | non | 0 | 10 | 10 sur 10 | aucun port publié |

## proxy

Par catégorie : os-pkgs : 182.

Paquets les plus touchés : `libxml2` (16), `libexpat1` (9), `libssl3` (9), `openssl` (9), `perl-base` (9), `libheif1` (8), `libgnutls30` (7), `bsdutils` (6).

Failles critiques (11, 11 affichées) :

| CVE | Paquet | Installé | Corrigé en |
|---|---|---|---|
| CVE-2023-6879 | `libaom3` | 3.6.0-1+deb12u1 | aucun correctif connu |
| CVE-2026-33845 | `libgnutls30` | 3.7.9-2+deb12u4 | 3.7.9-2+deb12u7 |
| CVE-2026-42010 | `libgnutls30` | 3.7.9-2+deb12u4 | 3.7.9-2+deb12u7 |
| CVE-2026-31789 | `libssl3` | 3.0.16-1~deb12u1 | 3.0.19-1~deb12u2 |
| CVE-2024-56171 | `libxml2` | 2.9.14+dfsg-1.3~deb12u1 | 2.9.14+dfsg-1.3~deb12u2 |
| CVE-2026-6653 | `libxml2` | 2.9.14+dfsg-1.3~deb12u1 | aucun correctif connu |
| CVE-2026-31789 | `openssl` | 3.0.16-1~deb12u1 | 3.0.19-1~deb12u2 |
| CVE-2026-13221 | `perl-base` | 5.36.0-7+deb12u2 | 5.36.0-7+deb12u4 |
| CVE-2026-42496 | `perl-base` | 5.36.0-7+deb12u2 | 5.36.0-7+deb12u4 |
| CVE-2026-8376 | `perl-base` | 5.36.0-7+deb12u2 | 5.36.0-7+deb12u4 |
| CVE-2023-45853 | `zlib1g` | 1:1.2.13.dfsg-1 | aucun correctif connu |

## dvwa

Par catégorie : os-pkgs : 849.

Paquets les plus touchés : `libapache2-mod-php7.0` (36), `php7.0` (36), `php7.0-cli` (36), `php7.0-common` (36), `php7.0-gd` (36), `php7.0-json` (36), `php7.0-mysql` (36), `php7.0-opcache` (36).

Failles critiques (270, 15 affichées) :

| CVE | Paquet | Installé | Corrigé en |
|---|---|---|---|
| CVE-2019-10082 | `apache2` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u8 |
| CVE-2021-26691 | `apache2` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u10 |
| CVE-2021-39275 | `apache2` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u11 |
| CVE-2021-40438 | `apache2` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u11 |
| CVE-2021-44790 | `apache2` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u12 |
| CVE-2022-22720 | `apache2` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u13 |
| CVE-2022-22721 | `apache2` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u13 |
| CVE-2022-23943 | `apache2` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u13 |
| CVE-2019-10082 | `apache2-bin` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u8 |
| CVE-2021-26691 | `apache2-bin` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u10 |
| CVE-2021-39275 | `apache2-bin` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u11 |
| CVE-2021-40438 | `apache2-bin` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u11 |
| CVE-2021-44790 | `apache2-bin` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u12 |
| CVE-2022-22720 | `apache2-bin` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u13 |
| CVE-2022-22721 | `apache2-bin` | 2.4.25-3+deb9u5 | 2.4.25-3+deb9u13 |

## isolator

Par catégorie : os-pkgs : 10.

Paquets les plus touchés : `curl` (5), `libcurl` (5).


## Limites
- Le résultat dépend de la date de la base de vulnérabilités de Trivy : il décrit l'état du jour, pas l'état futur.
- « Avec correctif » signifie qu'une version corrigée est connue dans la base, pas qu'une reconstruction de l'image l'installera.
- Seules les gravités CRITICAL et HIGH sont comptées ; les analyses de secrets et de configuration ne sont pas faites.
- L'image DVWA est volontairement vulnérable et repose sur un système sans support : elle est traitée par mesures compensatoires, pas par correctif.



---
## Fichier : docs/vulnerability-remediation-plan.md

# Plan de remédiation des vulnérabilités des images

Établi le 25/10/2026 à partir de `docs/vulnerability-report.md` (Trivy, base du 25/10/2026, CRITICAL et HIGH). **Statut : planifié, aucune reconstruction exécutée.** Ce document est à compléter avec les chiffres du nouveau scan après exécution.

## Priorisation (criticité de l'actif, exposition, correctif)

| Priorité | Image | Constat | Décision |
|---|---|---|---|
| 1 | Proxy (nginx + agent Wazuh) | Seule image avec des ports publiés (80 et 443, limités à 127.0.0.1 dans ce laboratoire) ; 11 critiques, 171 élevées, correctif connu pour 88 sur 182 | Reconstruire sur une base à jour, rescanner |
| 2 | Isolateur | 10 failles élevées, toutes corrigibles ; aucun port publié ; il pilote la quarantaine des conteneurs, donc son compromis aurait un impact fort | Reconstruire (`--pull --no-cache`), rescanner |
| 3 | DVWA | Debian 9.5 sans support, 270 critiques et 579 élevées ; aucun port publié ; vulnérable par conception | **Risque accepté** (proposition à valider par le RSSI) |

## Proxy : failles critiques avec correctif (8 lignes sur 11)
- `libgnutls30` CVE-2026-33845 et CVE-2026-42010 : 3.7.9-2+deb12u7
- `libssl3` et `openssl` CVE-2026-31789 : 3.0.19-1~deb12u2
- `libxml2` CVE-2024-56171 : 2.9.14+dfsg-1.3~deb12u2
- `perl-base` CVE-2026-13221, CVE-2026-42496, CVE-2026-8376 : 5.36.0-7+deb12u4

Sans correctif connu (3) : `libaom3` CVE-2023-6879, `libxml2` CVE-2026-6653, `zlib1g` CVE-2023-45853. Exploitabilité non évaluée dans ce laboratoire ; ces composants restent à surveiller dans le prochain scan.

## Actions et critères de sortie
1. Reconstruire le proxy et l'isolateur avec une base à jour, puis relancer `scripts/scan-images.sh`.
2. Valider par `tests/run-all.sh` (19 tests).
3. Critère de sortie : plus aucune faille critique avec correctif connu sur le proxy, plus aucune faille élevée sur l'isolateur ; les restes sont listés avec leur justification.

## DVWA : risque accepté
- Aucun correctif applicable sans changer de système : l'image repose sur un Debian en fin de support et sert de cible volontairement vulnérable.
- Mesures compensatoires en place : aucun port publié, accès uniquement par le proxy, isolation réelle vers le réseau de quarantaine testée à chaque régression.
- Acceptation proposée : à faire valider par le RSSI de l'ambassade dans le scénario.


---
## Fichier : docs/adr/0001-waf-scenarios-crowdsec-sans-appsec.md

# ADR : WAF par scénarios CrowdSec sur les journaux nginx, sans AppSec

Statut : accepté le 25/10/2026, à réexaminer après les documents si le temps le permet avant le gel du 20/11.

## Contexte
La slide 70 cite « un WAF open source du type CrowdSec AppSec » et demande que le WAF reste en détection. Constat du 25/10/2026 : `cscli appsec-configs list` renvoie une liste vide, AppSec n'est pas installé.

## Décision
La détection applicative repose sur les scénarios CrowdSec lus dans les journaux JSON de nginx (scénarios locaux `soc/http-*` et scénarios du hub). Le WAF ne bloque pas : la réponse (blocage de l'IP, isolation du serveur) est exécutée par n8n, ce qui respecte la consigne « WAF en détection ».

## Conséquences (mesurées)
- La détection arrive après les requêtes : lors du test de flood, environ 300 requêtes passent avant le blocage (`docs/measurements.md`).
- Le scénario XSS du hub a une capacité de 5 et une fuite de 1 événement par seconde : un XSS plus lent n'est pas détecté (`docs/known-limitations.md`).
- Les scénarios ne voient que ce que le journal contient. D'après les champs lus par `dashboard/timeline.py` (méthode, URI, statut, adresse), le corps des requêtes n'y figure pas ; je ne l'ai pas vérifié ailleurs.
- Aucune modification de l'image du proxy n'a été nécessaire, et la régression de 19 tests valide cette architecture.

## Alternatives non retenues
- **CrowdSec AppSec avec un composant dans nginx :** non installé, non évalué dans ce laboratoire. Il filtrerait avant l'application, mais modifie l'image du proxy, et son effet sur la régression n'est pas mesuré.
- **ModSecurity avec les règles OWASP CRS :** non évalué.


---
## Fichier : docs/adr/0002-correlation-waf-impact-dans-n8n.md

# ADR 0002 : corrélation « détection WAF puis impact système » réalisée dans n8n

Statut : accepté le 26/10/2026.

## Contexte
Le cours (projet 3) demande qu'une alerte critique soit montée si une détection du WAF et l'exécution d'une commande système sur le serveur ont lieu dans les 3 minutes. Les deux signaux viennent de deux agents Wazuh différents : le proxy (alertes CrowdSec) et DVWA (reverse shell, webshell, malware, déni de service avec impact).

## Décision
La corrélation est réalisée dans le workflow n8n de triage (nœud de normalisation) : n8n mémorise l'heure de la dernière détection CrowdSec et, à l'arrivée d'un impact système (règles 100200, 100201, 100203, 100204), ajoute un fait de corrélation transmis à l'IA. Le garde-fou déterministe fait ensuite passer la gravité à « critical » (`waf_then_impact_critical`), sans changer la décision. Le champ `waf_impact` est conservé au journal et l'alerte TheHive reçoit l'étiquette `correlation:waf-then-impact`.

## Pourquoi pas une règle composite Wazuh
Les règles composites de Wazuh comptent des occurrences d'une règle ; exprimer « A puis B » sur deux règles différentes venues de deux agents n'a pas été testé ici, et une règle fautive peut faire taire des alertes. n8n reçoit déjà les deux types d'événements, conserve un état entre capteurs et se teste hors orchestrateur.

## Conséquences et limites
- La fenêtre de 3 minutes se mesure à l'arrivée dans n8n : quelques secondes de latence s'ajoutent à l'heure de détection.
- La corrélation est temporelle : l'impact du reverse shell (100201) n'a pas d'IP, il n'y a donc pas de lien d'adresse avec la sonde WAF.
- L'état est en mémoire du workflow : un redémarrage de n8n efface les détections récentes.
- Un impact reçu avec `force` est corrélé : le script d'Active Response envoie `force: true` pour les impacts sans IP, et une première version qui excluait `force` a manqué ce cas (révélé par le test de bout en bout, alors que 14 tests unitaires passaient). Seules les détections WAF injectées à la main ne sont pas mémorisées, ce qui protège le banc de mesure de l'IA.
- Deux exécutions quasi simultanées peuvent s'écraser l'état enregistré à leur fin (hypothèse non prouvée, voir l'anomalie du doublon perdu du brute force) ; les deux événements du test sont espacés de plus de 10 s.
- Pendant la régression, les tests d'attaque s'enchaînent en moins de 3 minutes : les impacts qui suivent une détection WAF y sont donc aussi `critical`. Comportement voulu, mais la corrélation étant temporelle et non liée à l'IP, elle peut aussi escalader un impact sans rapport avec la détection WAF.
- Preuve : test `tests/attacks/09-waf-impact-correlation.sh` (bout en bout) et tests unitaires du nœud (cas positifs et négatifs) ; l'alerte critique est visible dans le journal et dans TheHive, pas comme règle du SIEM.


---
## Fichier : infra/wazuh/custom/local_rules.xml

```xml
<group name="nginx,web,attack,">

  <rule id="100100" level="5">
    <decoded_as>json</decoded_as>
    <field name="uri">login.php</field>
    <field name="method">^POST$</field>
    <description>Tentative de connexion sur login.php</description>
  </rule>

  <rule id="100101" level="10" frequency="3" timeframe="60">
    <if_matched_sid>100100</if_matched_sid>
    <same_field>remote_addr</same_field>
    <description>Brute force détecté sur login.php (plusieurs tentatives en 60s depuis la même IP)</description>
    <mitre>
      <id>T1110.001</id>
    </mitre>
  </rule>

  <rule id="100102" level="4">
    <decoded_as>json</decoded_as>
    <field name="uri">vulnerabilities/upload</field>
    <field name="method">^POST$</field>
    <description>Requête POST vers l'endpoint d'upload de fichiers (WAF/proxy)</description>
    <mitre>
      <id>T1190</id>
    </mitre>
  </rule>

</group>

<group name="nginx,web,">
  <rule id="100103" level="3">
    <decoded_as>json</decoded_as>
    <regex type="pcre2">"status":50[234],</regex>
    <description>Erreur serveur (502/503/504) renvoyee par le proxy</description>
  </rule>

  <rule id="100204" level="14" frequency="5" timeframe="30">
    <if_matched_sid>100103</if_matched_sid>
    <same_field>remote_addr</same_field>
    <description>Degradation de service : 5 erreurs serveur en 30 s provoquees par la meme IP (impact systeme probable)</description>
    <mitre>
      <id>T1499</id>
    </mitre>
    <group>soc_impact,attack,</group>
  </rule>
</group>

<group name="syscheck,soc_impact,attack,">
  <rule id="100200" level="14">
    <if_sid>554</if_sid>
    <field name="file" type="pcre2">/var/www/html/hackable/uploads/.+\.(php|phtml|php3|php4|php5|php7|phar)$</field>
    <description>Webshell : fichier PHP cree dans le repertoire d'upload web (impact systeme probable)</description>
    <mitre>
      <id>T1505.003</id>
    </mitre>
  </rule>
</group>


<group name="ossec,soc_impact,attack,">
  <rule id="100201" level="15" ignore="60">
    <if_sid>530</if_sid>
    <match>ossec: output: 'dvwa-outbound-tcp'</match>
    <description>Reverse shell probable : connexion TCP sortante inattendue depuis le serveur web (impact systeme probable)</description>
    <mitre>
      <id>T1059.004</id>
    </mitre>
  </rule>

  <rule id="100203" level="14">
    <if_sid>530</if_sid>
    <match>ossec: output: 'dvwa-clamav': FOUND</match>
    <description>Malware detecte par ClamAV dans le repertoire d'upload du serveur web</description>
    <mitre><id>T1105</id><id>T1505.003</id></mitre>
    <group>malware,</group>
  </rule>
</group>

<group name="crowdsec,waf,attack,">
  <rule id="100110" level="8">
    <decoded_as>json</decoded_as>
    <field name="crowdsec.program">^crowdsec$</field>
    <description>CrowdSec (WAF) : alerte $(crowdsec.alert.scenario) depuis $(crowdsec.alert.source.ip)</description>
    <mitre>
      <id>T1190</id>
    </mitre>
  </rule>
  <rule id="100111" level="10">
    <if_sid>100110</if_sid>
    <field name="crowdsec.alert.scenario">sqli-probing|xss-probbing|xss-probing|cmdi-probing</field>
    <description>CrowdSec (WAF) : attaque applicative $(crowdsec.alert.scenario) depuis $(crowdsec.alert.source.ip), IP bannie</description>
    <mitre>
      <id>T1190</id>
    </mitre>
  </rule>
  <rule id="100112" level="10">
    <if_sid>100110</if_sid>
    <field name="crowdsec.alert.scenario">http-flood</field>
    <description>CrowdSec (WAF) : deni de service applicatif (HTTP flood) depuis $(crowdsec.alert.source.ip), IP bannie</description>
    <mitre>
      <id>T1499.002</id>
    </mitre>
  </rule>
</group>


<group name="ossec,attack,">
  <rule id="100205" level="12" ignore="60">
    <if_sid>530</if_sid>
    <match>ossec: output: 'proxy-conn-flood'</match>
    <description>Slowloris probable : nombre anormal de connexions simultanees ouvertes depuis une meme IP vers le proxy</description>
    <mitre>
      <id>T1499.002</id>
    </mitre>
  </rule>
</group>

<group name="soc_witness,">
  <rule id="100300" level="4">
    <decoded_as>json</decoded_as>
    <field name="uri">logcount=</field>
    <description>Requête témoin de complétude des journaux (mesure du KPI « logs 100 % »)</description>
  </rule>
</group>

```

---
## Fichier : infra/wazuh/custom/agent.conf

```
<agent_config>
  <!-- FIM temps reel sur le repertoire d'upload web (pousse aux agents du groupe default) -->
  <syscheck>
    <directories realtime="yes" check_all="yes">/var/www/html/hackable/uploads</directories>
    <alert_new_files>yes</alert_new_files>
  </syscheck>
</agent_config>

<agent_config name="dvwa">
  <!-- Connexions TCP établies hors flux légitimes (80 entrant, manager 1514/1515, localhost) : reverse shell probable -->
  <localfile>
    <log_format>command</log_format>
    <alias>dvwa-outbound-tcp</alias>
    <command>ss -H -tn state established | grep -v -E '^[0-9]+ +[0-9]+ +[^ ]+:80 |:(1514|1515)( |$)|127\.0\.0\.1'</command>
    <frequency>5</frequency>
  </localfile>

  <!-- ClamAV : scan des fichiers d'upload nouveaux/modifies (script monte dans le conteneur) -->
  <localfile>
    <log_format>command</log_format>
    <command>python3 /opt/soc/clamav-scan.py</command>
    <alias>dvwa-clamav</alias>
    <frequency>5</frequency>
  </localfile>
</agent_config>

<agent_config name="proxy">
  <!-- Alertes CrowdSec (WAF) au format JSON, écrites par le plugin de notification file -->
  <localfile>
    <log_format>json</log_format>
    <location>/var/log/crowdsec-alerts/crowdsec_alerts.json</location>
  </localfile>

  <!-- Slowloris : connexions simultanees par IP source vers le port 80 (script monte dans le conteneur) -->
  <localfile>
    <log_format>command</log_format>
    <command>sh /opt/soc/conn-count.sh</command>
    <alias>proxy-conn-flood</alias>
    <frequency>5</frequency>
  </localfile>
</agent_config>

```

---
## Fichier : infra/crowdsec/scenarios/soc-http-cmdi-probing.yaml

```yaml
type: leaky
format: 2.0
name: soc/http-cmdi-probing
description: "Command injection probing : séparateur shell suivi d'une commande système (labo/démo)"
filter: >-
  evt.Meta.log_type in ['http_access-log', 'http_error-log'] &&
  QueryUnescape(evt.Parsed.http_args) matches `(?i)(;|\|\||\||&&|\x60|\$\(|\n)[\s+]*(id|whoami|uname|cat|ls|pwd|nc|ncat|bash|sh|curl|wget|python3?|perl|php|ping|sleep|nslookup)([\s+/;|&<>"'.-]|$)`
groupby: evt.Meta.source_ip
capacity: 3
leakspeed: 30s
blackhole: 1m
distinct: evt.Parsed.http_args
labels:
  remediation: true
  classification:
    - attack.T1190
    - attack.T1059.004
  behavior: "http:exploit"
  label: "Command Injection Attempt"
  spoofable: 0
  service: http
  confidence: 3

```

---
## Fichier : infra/crowdsec/scenarios/soc-http-flood.yaml

```yaml
type: leaky
format: 2.0
name: soc/http-flood
description: "HTTP flood : trop de requetes depuis une meme IP (DoS applicatif) - seuils adaptes au labo/demo"
filter: "evt.Meta.log_type in ['http_access-log', 'http_error-log'] && evt.Meta.service == 'http'"
groupby: evt.Meta.source_ip
capacity: 100
leakspeed: 100ms
blackhole: 1m
labels:
  remediation: true
  classification:
    - attack.T1499.002
  behavior: "http:dos"
  label: "HTTP Flood"
  spoofable: 0
  service: http
  confidence: 3

```

---
## Fichier : infra/crowdsec/scenarios/soc-http-sqli-probing.yaml

```yaml
type: leaky
format: 2.0
name: soc/http-sqli-probing
data:
  - source_url: https://hub-data.crowdsec.net/web/sqli_probe_patterns.txt
    dest_file: sqli_probe_patterns.txt
    type: string
description: "SQLi probing detection - seuils adaptes pour environnement de labo/demo"
filter: >-
  evt.Meta.log_type in ['http_access-log', 'http_error-log'] &&
  (any(File('sqli_probe_patterns.txt'), {Upper(evt.Parsed.http_args) contains Upper(#)}) ||
   QueryUnescape(QueryUnescape(evt.Parsed.http_args)) matches `(?i)\bunion(\W|/\*.*?\*/)+(all(\W|/\*.*?\*/)+)?select`)
groupby: evt.Meta.source_ip
capacity: 3
leakspeed: 30s
blackhole: 1m
distinct: evt.Parsed.http_args
labels:
  remediation: true
  classification:
    - attack.T1190
  behavior: "http:exploit"
  label: "SQL Injection Attempt"
  spoofable: 0
  service: http
  confidence: 3

```

---
## En-têtes des scripts de test (objectif, technique MITRE)

### tests/attacks/01-bruteforce.sh
# MITRE ATT&CK: T1110.001 - Brute Force: Password Guessing
### tests/attacks/01b-bruteforce.sh
# Brute force : rafale de POST /login.php (0,5 s d'écart, 40 max) -> 100100 puis 100101 -> blocage de l'IP par n8n (403).
# MITRE ATT&CK : T1110.001 (Password Guessing). Pas d'isolation : aucun impact système.
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/02-xss.sh
# MITRE ATT&CK: T1059.007 - Command and Scripting Interpreter: JavaScript
### tests/attacks/02b-xss-probing.sh
# Détection XSS : scénario CrowdSec hub http-xss-probbing (seuil : 5 payloads distincts)
# MITRE ATT&CK : T1190 (Exploit Public-Facing Application), technique visée T1059.007
# Usage (labo isolé uniquement) : docker exec -i kali sh -s < tests/attacks/02b-xss-probing.sh
### tests/attacks/03-sqli.sh
# MITRE ATT&CK: T1190 - Exploit Public-Facing Application
### tests/attacks/03b-cmdi-probing.sh
# Détection injection de commandes : scénario custom soc/http-cmdi-probing (3 payloads distincts)
# MITRE ATT&CK : T1190 (Exploit Public-Facing Application), T1059.004 (Unix Shell)
# Détection uniquement (sans session DVWA : aucune commande n'est exécutée).
# Usage (labo isolé uniquement) : docker exec -i kali sh -s < tests/attacks/03b-cmdi-probing.sh
### tests/attacks/03c-sqli-probing.sh
# Injection SQL avec évasions d'encodage (+, %2B, /**/, double encodage) -> soc/http-sqli-probing -> blocage de l'IP (403).
# MITRE ATT&CK : T1190. Détection uniquement (sans session DVWA). Le scénario a un blackhole de 1 min.
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/03d-sqli-https.sh
# Évasions SQLi envoyées en HTTPS (443 du proxy, certificat auto-signé) -> même détection que le HTTP -> blocage (403).
# MITRE ATT&CK : T1190. Attend 65 s : blackhole de 1 min du scénario soc/http-sqli-probing (même scénario que 03c).
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/04-ddos.sh
# MITRE ATT&CK: T1498 - Network Denial of Service
### tests/attacks/04b-ddos-flood.sh
# DoS applicatif (HTTP flood) : trop de requêtes depuis une même IP -> scénario CrowdSec soc/http-flood -> blocage de l'IP.
# Réutilise le générateur 04-ddos.sh (monté dans kali). MITRE ATT&CK : T1499.002 (Service Exhaustion Flood).
# Labo isolé uniquement : charge bornée (300 requêtes, 10 en parallèle) de kali vers le proxy ; bloque RÉELLEMENT l'IP de Kali
# puis la débloque. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/04c-ddos-impact-5xx.sh
# Impact système d'un DoS : le serveur applicatif ne répond plus (502) aux requêtes d'une même IP
# -> règle 100204 -> blocage de l'IP + isolation du serveur. MITRE ATT&CK : T1499 (Endpoint Denial of Service).
# PANNE SIMULÉE : Apache est arrêté dans dvwa puis redémarré (un flood réel est bloqué en 2 s, avant tout impact : voir 04b).
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali et isole dvwa, puis restaure. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/05-slowloris.sh
# MITRE ATT&CK: T1499.002 - Endpoint DoS: Service Exhaustion Flood
### tests/attacks/05b-slowloris.sh
# Slowloris (200 connexions lentes) -> règle 100205 -> blocage de l'IP -> connexions coupées par client_header_timeout.
# MITRE ATT&CK : T1499.002 (Service Exhaustion Flood). Pas d'isolation du serveur : l'attaque n'a aucun impact système (nginx bufferise les en-têtes).
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/06-outbound-tcp-isolation.sh
# Règle Wazuh 100201 : connexion TCP sortante inattendue depuis dvwa -> isolation du serveur
# MITRE ATT&CK : T1059.004 (Unix Shell, reverse shell probable)
# Labo isolé uniquement : isole RÉELLEMENT dvwa puis le restaure. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/07-upload-webshell-correlation.sh
# Corrélation WAF/proxy + FIM : upload vu par le proxy (règle 100102) puis fichier PHP créé (règle 100200)
# -> blocage de l'IP de l'uploadeur + isolation du serveur. MITRE ATT&CK : T1190 puis T1505.003
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali et isole dvwa, puis restaure. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/08-upload-malware-eicar.sh
# Malware (signature ClamAV) déposé dans le répertoire d'upload après un upload vu par le proxy (règle 100102)
# -> alerte 100203 -> blocage de l'IP de l'uploadeur + isolation du serveur. MITRE ATT&CK : T1190 puis T1105 / T1505.003
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali et isole dvwa, puis restaure. À lancer depuis la racine du dépôt (hôte).
### tests/attacks/09-waf-impact-correlation.sh
# Corrélation critique (cours, projet 3) : détection WAF puis impact système (reverse shell) en moins de 3 minutes -> gravité critique.
# MITRE ATT&CK : T1190 puis T1059.004. Bloque RÉELLEMENT l'IP de Kali et isole dvwa, puis restaure. Hôte, racine du dépôt, ~1,5 min.
### tests/security/benign-traffic.sh
# Trafic légitime : aucune IP bloquée, aucune alerte de blocage. Mesure des faux positifs sur la vraie chaîne.
# Navigation normale depuis Kali (~1 requête/s, sous le seuil de http-flood). Aucun appel Gemini si le test réussit.
### tests/security/block-api.sh
# Non-régression de l'API de blocage (proxy:9000).
# À lancer depuis la racine du dépôt, avec une blocklist vide.
### tests/security/block-ttl.sh
# TTL des blocages : une IP bloquée expire, une IP plus récente reste. IP de documentation, aucun trafic. Exige une blocklist vide.
### tests/security/crowdsec-wazuh-link.sh
# Intégration CrowdSec -> Wazuh : une vraie attaque (injection de commandes, détectée par soc/http-cmdi-probing)
# doit produire une alerte Wazuh 100111 (plugin file de CrowdSec -> agent proxy -> règle), en plus de la voie n8n.
# Effets de bord (labo) : bloque l'IP de Kali puis la débloque ; crée une alerte TheHive.
# Le scénario a un blackhole de 1 min : espacer deux lancements d'au moins 1 min. À lancer depuis la racine du dépôt.
### tests/security/cti-enrichment.sh
# Enrichissement CTI : une IP publique de la blocklist communautaire CrowdSec doit produire un fait CTI au journal du triage.
# Aucun trafic vers cette IP (payload JSON seulement). Consomme 1 appel Gemini (plafond 30/h). Crée une alerte TheHive de test.
### tests/security/https-proxy.sh
# Proxy TLS : HTTPS répond, en-têtes de sécurité présents, version masquée, requête visible dans le log JSON.
# Depuis l'hôte, sans attaque : ne bloque aucune IP.
### tests/security/isolator-api.sh
# Tests de l'API d'isolation (labo uniquement : isole réellement dvwa puis le restaure).
### tests/security/log-completeness.sh
# Complétude des journaux (slide 15, « 100 % des évènements ») : N requêtes marquées -> N lignes nginx -> N alertes Wazuh (règle témoin 100300).
# Mesure nginx -> agent -> manager -> moteur de règles. Cadence ~4 req/s, sous le seuil de soc/http-flood (10/s).
### tests/security/notify-delay.py

### tests/security/webhook-auth.sh
# Authentification des webhooks n8n (en-tête X-SOC-Token) : sans jeton et mauvais jeton refusés, bon jeton accepté (lecture seule).
# Aucune attaque, aucune IP bloquée. À lancer depuis la racine du dépôt (hôte).