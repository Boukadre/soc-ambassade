# Changelog
Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) — versions : [SemVer](https://semver.org/lang/fr/).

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
