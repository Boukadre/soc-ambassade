# Dernière régression : 20261024-023046

PASS 13 · FAIL 0 · SKIP 0

| Test | Scénario | MITRE | Statut | Durée (s) | Verdict |
|---|---|---|---|---|---|
| block-api | API de blocage | - | PASS | 1 | PASS blocklist vide |
| isolator-api | API d'isolation | - | PASS | 14 | PASS restauration repetee |
| crowdsec-link | Lien WAF (CrowdSec) vers SIEM (Wazuh) | T1190 | PASS | 9 | PASS : alerte CrowdSec visible dans Wazuh (règle 100111) en 9 s |
| bruteforce | Brute force | T1110.001 | PASS | 10 | PASS : brute force détecté (100101), IP bloquée au bout de 7 tentatives (3 s) |
| xss | XSS | T1190 | PASS | 9 | PASS : IP bloquée par le proxy (403) |
| sqli | Injection SQL (évasions d'encodage) | T1190 | PASS | 5 | PASS : évasions SQLi détectées et IP 172.19.0.3 bloquée (403) en 2 s |
| cmdi | Injection de commande | T1190 | PASS | 14 | PASS : IP bloquée par le proxy (403) |
| webshell | Upload frauduleux + webshell | T1190,T1505.003 | PASS | 32 | PASS : IP 172.19.0.3 bloquée et dvwa isolé en 6 s |
| malware | Malware (EICAR) | T1105,T1505.003 | PASS | 33 | PASS : malware détecté, IP 172.19.0.3 bloquée et dvwa isolé en 6 s |
| outbound | Commande système (connexion sortante) | T1059.004 | PASS | 11 | PASS : dvwa isolé en 9 s |
| flood | DDoS (flood HTTP) | T1499.002 | PASS | 11 | PASS : flood détecté (soc/http-flood), IP 172.19.0.3 bloquée (403) en 3 s |
| dos-5xx | DDoS avec impact (5xx) | T1499 | PASS | 39 | PASS : dégradation de service détectée (5xx), IP 172.19.0.3 bloquée et dvwa isolé en 13 s |
| slowloris | Slowloris | T1499.002 | PASS | 16 | PASS : slowloris détecté (100205) et IP bloquée en 5 s ; connexions sous le seuil après 11 s |
