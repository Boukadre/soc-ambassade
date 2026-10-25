# Dernière régression : 20261025-015813

PASS 17 · FAIL 0 · SKIP 0

| Test | Scénario | MITRE | Statut | Durée (s) | Verdict |
|---|---|---|---|---|---|
| block-api | API de blocage | - | PASS | 1 | PASS blocklist vide |
| isolator-api | API d'isolation | - | PASS | 13 | PASS restauration repetee |
| paths | Trajets de l'architecture animée (cohérence avec les configurations) | - | PASS | 0 | PASS : tous les contrôles de cohérence sont OK |
| benign-traffic | Trafic légitime : aucun faux positif | - | PASS | 42 | PASS : 22 requêtes légitimes, 0 alerte, 0 blocage (faux positifs : 0/22) |
| webhook-auth | Authentification des webhooks n8n | T1190 | PASS | 1 | PASS ai-decisions bon jeton -> 200 |
| https-proxy | Proxy TLS et en-têtes de sécurité | T1040 | PASS | 1 | PASS requête HTTPS dans le log |
| crowdsec-link | Lien WAF (CrowdSec) vers SIEM (Wazuh) | T1190 | PASS | 9 | PASS : alerte CrowdSec visible dans Wazuh (règle 100111) en 9 s |
| bruteforce | Brute force | T1110.001 | PASS | 9 | PASS : brute force détecté (100101), IP bloquée au bout de 6 tentatives (3 s) |
| xss | XSS | T1190 | PASS | 8 | PASS : IP bloquée par le proxy (403) |
| sqli | Injection SQL (évasions d'encodage) | T1190 | PASS | 6 | PASS : évasions SQLi détectées et IP 172.19.0.3 bloquée (403) en 2 s |
| cmdi | Injection de commande | T1190 | PASS | 8 | PASS : IP bloquée par le proxy (403) |
| webshell | Upload frauduleux + webshell | T1190,T1505.003 | PASS | 34 | PASS : IP 172.19.0.3 bloquée et dvwa isolé en 7 s |
| malware | Malware (EICAR) | T1105,T1505.003 | PASS | 35 | PASS : malware détecté, IP 172.19.0.3 bloquée et dvwa isolé en 8 s |
| outbound | Commande système (connexion sortante) | T1059.004 | PASS | 11 | PASS : dvwa isolé en 10 s |
| flood | DDoS (flood HTTP) | T1499.002 | PASS | 10 | PASS : flood détecté (soc/http-flood), IP 172.19.0.3 bloquée (403) en 2 s |
| dos-5xx | DDoS avec impact (5xx) | T1499 | PASS | 37 | PASS : dégradation de service détectée (5xx), IP 172.19.0.3 bloquée et dvwa isolé en 13 s |
| slowloris | Slowloris | T1499.002 | PASS | 15 | PASS : slowloris détecté (100205) et IP bloquée en 5 s ; connexions sous le seuil après 10 s |
