# Dernière régression : 20261203-190716

PASS 22 · FAIL 0 · SKIP 0

| Test | Scénario | MITRE | Statut | Durée (s) | Verdict |
|---|---|---|---|---|---|
| block-api | API de blocage | - | PASS | 1 | PASS blocklist vide |
| isolator-api | API d'isolation | - | PASS | 14 | PASS restauration repetee |
| paths | Trajets de l'architecture animée (cohérence avec les configurations) | - | PASS | 0 | PASS : tous les contrôles de cohérence sont OK |
| block-ttl | Expiration automatique des blocages (TTL) | T1562 | PASS | 5 | PASS : TTL des blocages (expiration, conservation, nginx valide) |
| log-completeness | Complétude des journaux (règle témoin 100300) | - | PASS | 36 | PASS : 101/101 événements arrivés au SIEM (100 %) |
| benign-traffic | Trafic légitime : aucun faux positif | - | PASS | 41 | PASS : 22 requêtes légitimes, 0 alerte, 0 blocage (faux positifs : 0/22) |
| webhook-auth | Authentification des webhooks n8n | T1190 | PASS | 0 | PASS ai-decisions bon jeton -> 200 |
| https-proxy | Proxy TLS et en-têtes de sécurité | T1040 | PASS | 1 | PASS requête HTTPS dans le log |
| crowdsec-link | Lien WAF (CrowdSec) vers SIEM (Wazuh) | T1190 | PASS | 9 | PASS : alerte CrowdSec visible dans Wazuh (règle 100111) en 9 s |
| bruteforce | Brute force | T1110.001 | PASS | 8 | PASS : brute force détecté (100101), IP bloquée au bout de 5 tentatives (3 s) |
| xss | XSS | T1190 | PASS | 8 | PASS : IP bloquée par le proxy (403) |
| sqli | Injection SQL (évasions d'encodage) | T1190 | PASS | 6 | PASS : évasions SQLi détectées et IP 172.19.0.3 bloquée (403) en 3 s |
| sqli-https | Injection SQL via HTTPS (terminaison TLS au proxy) | T1190 | PASS | 71 | PASS : évasions SQLi en HTTPS détectées et IP 172.19.0.3 bloquée (403) en 3 s |
| cmdi | Injection de commande | T1190 | PASS | 8 | PASS : IP bloquée par le proxy (403) |
| webshell | Upload frauduleux + webshell | T1190,T1505.003 | PASS | 37 | PASS : IP 172.19.0.3 bloquée et dvwa isolé en 11 s |
| malware | Malware (EICAR) | T1105,T1505.003 | PASS | 39 | PASS : malware détecté, IP 172.19.0.3 bloquée et dvwa isolé en 13 s |
| outbound | Commande système (connexion sortante) | T1059.004 | PASS | 27 | PASS : dvwa isolé en 26 s |
| flood | DDoS (flood HTTP) | T1499.002 | PASS | 11 | PASS : flood détecté (soc/http-flood), IP 172.19.0.3 bloquée (403) en 2 s |
| dos-5xx | DDoS avec impact (5xx) | T1499 | PASS | 40 | PASS : dégradation de service détectée (5xx), IP 172.19.0.3 bloquée et dvwa isolé en 15 s |
| slowloris | Slowloris | T1499.002 | PASS | 15 | PASS : slowloris détecté (100205) et IP bloquée en 4 s ; connexions sous le seuil après 11 s |
| waf-impact | Corrélation critique : détection WAF puis impact système en moins de 3 minutes | T1190,T1059.004 | PASS | 99 | PASS : détection WAF (soc/http-cmdi-probing) puis impact système (100201) à 13 s d'intervalle : gravité critique, isolation inchangée |
| notify-delay | Délai de notification (détection vers alerte TheHive) | - | PASS | 1 | PASS : 7 notifications, délai médian 14.9 s, maximum 58.2 s (cibles : 2 h critique, 4 h élevée, 6 h sinon, lues comme des maximums) |
