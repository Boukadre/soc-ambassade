# Dernière régression : 20261024-020432

PASS 12 · FAIL 0 · SKIP 1

| Test | Scénario | MITRE | Statut | Durée (s) | Verdict |
|---|---|---|---|---|---|
| block-api | API de blocage | - | PASS | 1 | PASS blocklist vide |
| isolator-api | API d'isolation | - | PASS | 13 | PASS restauration repetee |
| crowdsec-link | Lien WAF (CrowdSec) vers SIEM (Wazuh) | T1190 | PASS | 10 | PASS : alerte CrowdSec visible dans Wazuh (règle 100111) en 8 s |
| bruteforce | Brute force | T1110.001 | PASS | 9 | PASS : brute force détecté (100101), IP bloquée au bout de 6 tentatives (3 s) |
| xss | XSS | T1190 | PASS | 9 | PASS : IP bloquée par le proxy (403) |
| sqli | Injection SQL | T1190 | SKIP | 0 | script à créer |
| cmdi | Injection de commande | T1190 | PASS | 8 | PASS : IP bloquée par le proxy (403) |
| webshell | Upload frauduleux + webshell | T1190,T1505.003 | PASS | 35 | PASS : IP 172.19.0.3 bloquée et dvwa isolé en 7 s |
| malware | Malware (EICAR) | T1105,T1505.003 | PASS | 37 | PASS : malware détecté, IP 172.19.0.3 bloquée et dvwa isolé en 11 s |
| outbound | Commande système (connexion sortante) | T1059.004 | PASS | 8 | PASS : dvwa isolé en 7 s |
| flood | DDoS (flood HTTP) | T1499.002 | PASS | 11 | PASS : flood détecté (soc/http-flood), IP 172.19.0.3 bloquée (403) en 3 s |
| dos-5xx | DDoS avec impact (5xx) | T1499 | PASS | 39 | PASS : dégradation de service détectée (5xx), IP 172.19.0.3 bloquée et dvwa isolé en 14 s |
| slowloris | Slowloris | T1499.002 | PASS | 15 | PASS : slowloris détecté (100205) et IP bloquée en 6 s ; connexions sous le seuil après 12 s |
