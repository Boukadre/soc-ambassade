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
