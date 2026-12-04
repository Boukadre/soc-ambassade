# SOC pour une ambassade

SOC de laboratoire qui protège des serveurs web contre les attaques applicatives : il **détecte**, **coupe l'IP de l'attaquant**, **isole le serveur** quand l'impact est prouvé, puis fait **qualifier l'alerte par une IA sous garde-fous** et ouvre un ticket.

Projet 3 du cours *SOC & Surveillance SSI* (M. Laurent Fries) · EFREI Paris · M2 Cybersécurité & IA · soutenu le 04/12/2026.

> ⚠️ **Laboratoire uniquement.** DVWA est vulnérable par conception et Kali lance de vraies attaques : ne jamais exposer cette pile sur Internet.

![Architecture](docs/diagrams/01-architecture-ensemble.jpeg)

## Résultats

Passage de régression de référence du 26/10/2026 (`docs/test-runs/run-20261026-013304.json`), rejoué sur la vraie chaîne :

| Indicateur | Mesuré | Engagement du cours |
|---|---|---|
| Tests de régression | **22 / 22** | — |
| Contenir l'attaque (blocage ou isolation) | **6 s** médiane, 14 s au plus | < 15 min |
| Faux positifs (trafic légitime) | **0 / 22** | < 20 % |
| Alertes mal qualifiées (banc IA) | **0 / 16** | < 10 % |
| Ticket TheHive créé | **6,5 s** médiane | 2 h à 6 h |
| Journaux traités | **101 / 101** | 100 % |

Valeur de l'IA, sur 16 cas dont la bonne décision est écrite avant la mesure : règles seules **13/16**, IA brute **15/16**, IA + garde-fous (production) **16/16**.

🎬 Vidéos de démonstration et rapport complet (67 pages) : voir la [Release v1.0.0](../../releases/tag/v1.0.0).

## Ce que fait la chaîne

```
Kali ──► Proxy Nginx ──► DVWA
            │  journaux        │ agent Wazuh (intégrité, ClamAV, connexions sortantes)
            ▼                  ▼
        CrowdSec (WAF) ──► Wazuh (SIEM) ──► n8n (SOAR)
                                              ├─ 1. bloque l'IP au proxy (403)
                                              ├─ 2. triage IA : Gemini 3.8 Flash, repli Haiku 5.5, garde-fous
                                              ├─ 3. isole DVWA en quarantaine si l'impact est prouvé
                                              └─ 4. ticket TheHive + journal des décisions ──► console
```

![Chaîne de réponse](docs/diagrams/02-chaine-reponse.jpeg)

Le blocage ne dépend jamais de l'IA : si le modèle est lent ou indisponible, l'attaquant est déjà coupé.

| Évènement redouté | Détection | Réponse | MITRE ATT&CK |
|---|---|---|---|
| Brute force | Wazuh 100101 (journal du proxy) | Blocage IP | T1110.001 |
| Upload de webshell | Proxy 100102 puis intégrité 100200 | Blocage de l'uploadeur + isolation | T1190, T1505.003 |
| XSS | CrowdSec `http-xss-probbing` | Blocage IP | T1190 |
| Injection SQL | CrowdSec `soc/http-sqli-probing` (évasions d'encodage) | Blocage IP | T1190 |
| Injection de commande | CrowdSec `soc/http-cmdi-probing` | Blocage IP | T1190, T1059.004 |
| Malware | ClamAV, Wazuh 100203 | Blocage + isolation | T1105, T1505.003 |
| DDoS | CrowdSec `soc/http-flood` ; erreurs 5xx 100204 | Blocage ; isolation si impact | T1499.002, T1499 |
| Slowloris | Wazuh 100205 (comptage des connexions) | Blocage IP | T1499.002 |
| Connexion sortante (reverse shell) | Wazuh 100201 | Isolation | T1059.004 |

**Corrélation** (exigence du cours) : une détection WAF suivie d'un impact système en moins de 3 minutes passe en gravité **critique** (ADR 0002).

## Stack

| Rôle | Outil |
|---|---|
| Point d'entrée, TLS, blocage | Nginx (API de blocage interne, TTL 15 min) |
| WAF (détection seule) | CrowdSec 1.8.1, scénarios sur les journaux du proxy (ADR 0001) |
| SIEM / HIDS | Wazuh 4.14.8, 13 règles écrites pour le projet |
| Antivirus | ClamAV |
| SOAR | n8n 2.41.6 |
| Tickets | TheHive 5.8.1 |
| IA | Gemini 3.8 Flash, repli Claude Haiku 5.5, IP pseudonymisées avant envoi |
| Isolation | Isolateur dédié + proxy de socket Docker restreint aux réseaux |
| Cible / attaquant | DVWA / Kali (profil `attack`) |

Tout tourne en conteneurs Docker sur un hôte Linux ; les ports sont publiés sur `127.0.0.1` uniquement.

## Démarrage

Prérequis : Linux, Docker et Docker Compose v2. La pile est lourde (TheHive seul réserve jusqu'à 3 × 2 Go).

```bash
git clone <url-du-dépôt> soc-ambassade && cd soc-ambassade
cp .env.example .env                              # puis remplir les valeurs
cp infra/thehive/.env.example infra/thehive/.env  # idem
for f in secret index; do cp infra/thehive/thehive/config/$f.conf.example infra/thehive/thehive/config/$f.conf; done
./scripts/bootstrap.sh        # génère infra/.env, les jetons, le certificat TLS, la blocklist
./scripts/soc-up.sh --attack  # démarrage ordonné (Wazuh, TheHive, cœur, Kali)
./scripts/soc-audit.sh        # contrôle en lecture seule : santé, dérive, secrets
```

Puis, une seule fois :
1. **TheHive** : initialiser l'instance (`infra/thehive/`), créer un compte et une clé API, la reporter dans `.env`.
2. **n8n** (`http://127.0.0.1:5678`) : créer les credentials (Gemini, Anthropic, TheHive) **avant** d'importer les workflows de `response/n8n/`. Aucune valeur de credential n'est dans Git.

| Interface | Adresse |
|---|---|
| Application (via le proxy) | `http://127.0.0.1:8080` · `https://127.0.0.1:8444` |
| Wazuh | `https://127.0.0.1:8443` |
| n8n | `http://127.0.0.1:5678` |
| TheHive | `http://127.0.0.1:9000/thehive` |
| Console SOC (lecture seule) | `./scripts/soc-dashboard.sh` |

Exploitation courante :

```bash
./tests/run-all.sh             # régression complète, rapport dans docs/test-runs/
./scripts/soc-reset.sh         # remise à zéro du labo (blocages, isolation)
./scripts/soc-stop.sh          # arrêt propre
```

Attaquant distant (optionnel, labo uniquement) : copier `docker-compose.override.yml.example` en `docker-compose.override.yml`, y mettre l'adresse Tailscale de l'hôte, puis relancer le proxy avec `docker compose -f infra/docker-compose.yml -f docker-compose.override.yml up -d proxy`.

Espacer deux régressions d'au moins 10 minutes (déduplication des alertes).

## Sécurité du dépôt

- Aucun secret dans Git : fichiers `*.example` à copier, secrets générés localement par `bootstrap.sh`, historique vérifié avec gitleaks.
- Webhooks n8n authentifiés par jeton ; API de blocage et d'isolation à jeton, non publiées sur l'hôte.
- L'isolateur n'accepte qu'une cible (DVWA) et ne voit Docker qu'à travers un proxy limité aux réseaux.

## Organisation du dépôt

| Dossier | Contenu |
|---|---|
| `infra/` | Compose, Nginx, Wazuh, CrowdSec, TheHive, isolateur |
| `infra/wazuh/custom/` | Règles Wazuh du projet |
| `infra/crowdsec/scenarios/` | Scénarios CrowdSec du projet |
| `response/n8n/` | Workflows n8n exportés (sans secret) |
| `tests/attacks/`, `tests/security/` | Scripts d'attaque et de contrôle |
| `tests/ai/` | Banc de mesure de l'IA : cas, scripts, résultats |
| `docs/test-runs/` | Rapports de régression versionnés |
| `docs/adr/` | Décisions d'architecture |
| `docs/known-limitations.md` | Limites connues |
| `dashboard/` | Console SOC en lecture seule |

## Limites connues

Pas de sonde réseau ni d'EDR, pas de notification automatique du RSSI, corps des requêtes POST non lu, XSS très lent non détecté. Détail et mesures : [`docs/known-limitations.md`](docs/known-limitations.md).
