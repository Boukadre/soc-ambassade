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
