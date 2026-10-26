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
- Les alertes injectées à la main (`force`) sont exclues, pour ne pas fausser le banc de mesure de l'IA.
- Preuve : test `tests/attacks/09-waf-impact-correlation.sh` (bout en bout) et tests unitaires du nœud (cas positifs et négatifs) ; l'alerte critique est visible dans le journal et dans TheHive, pas comme règle du SIEM.
