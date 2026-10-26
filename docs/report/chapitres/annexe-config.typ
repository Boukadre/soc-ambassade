// Annexe : extraits de configuration, lus directement dans le dépôt par Typst (fonction `extrait`).
// Le texte affiché est celui des fichiers versionnés ; `contient` échoue à la compilation si le passage cité change.
// Sources : infra/nginx/nginx.conf, infra/wazuh/custom/*, infra/wazuh/config/wazuh_cluster/wazuh_manager.conf,
// infra/crowdsec/*. Aucun secret : les mots de passe et jetons sont des variables d'environnement hors dépôt.
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Extraits de configuration <ann-config>

Les captures et les tableaux du rapport montrent ce que fait la maquette ; cette annexe montre *comment*, avec les passages de configuration qui portent chaque contrôle. Les extraits ne sont pas recopiés : ils sont lus dans les fichiers du dépôt au moment de la génération du PDF, et les numéros de ligne sont ceux des fichiers. Les mots de passe et les jetons n'y figurent pas : ils sont fournis par des variables d'environnement, dans des fichiers ignorés par Git. Les extraits décrivent la configuration *versionnée* ; l'écart avec la configuration en service est contrôlé par `scripts/soc-audit.sh`.

== Point d'entrée : le reverse proxy

Le proxy est le seul composant joint par l'attaquant. Sa configuration porte quatre contrôles : le journal JSON avec l'adresse réelle du client (exigence B1), la liste de blocage, les délais qui bornent les connexions lentes et le chiffrement.

#extrait("/infra/nginx/nginx.conf", 1, 37, [Configuration complète du reverse proxy],
  contient: "geo $blocked_ip")

À lire dans cet extrait :
- *Lignes 5 et 6* : chaque requête est écrite en JSON avec `remote_addr`, l'adresse vue par le proxy, c'est-à-dire celle de l'attaquant. Sans ce journal, le serveur web ne voyait que l'adresse du proxy (@fig-ip-proxy).
- *Lignes 8 à 11 et 25 à 27* : la directive `geo` lit le fichier de blocage, alimenté par l'API de blocage ; une adresse qui y figure reçoit 403.
- *Lignes 3 et 4* : la lecture des en-têtes et du corps est bornée à 10 secondes, ce qui limite la durée de vie d'une connexion Slowloris.
- *Ligne 28* : le proxy résout le nom `dvwa` toutes les 5 secondes au lieu de le figer au démarrage ; il suit ainsi le serveur quand celui-ci est isolé puis restauré.

== Règles de détection Wazuh

Les règles personnalisées sont regroupées dans un seul fichier, monté dans le manager. Le @tab-regles en donne la liste ; les extraits ci-dessous montrent les trois mécanismes utilisés : la corrélation par fréquence, la surveillance d'intégrité et la lecture de la sortie de commandes planifiées.

#extrait("/infra/wazuh/custom/local_rules.xml", 3, 17, [Brute force : une règle unitaire, une règle de fréquence],
  lang: "xml", contient: "100101")

La règle 100100 reconnaît une tentative de connexion dans le journal JSON du proxy. La règle 100101 se déclenche quand 100100 se répète dans une fenêtre de 60 secondes pour la même valeur de `remote_addr` : c'est la corrélation par adresse source. Preuve : @fig-bf-correlation.

#extrait("/infra/wazuh/custom/local_rules.xml", 31, 47, [Impact d'un déni de service : erreurs serveur en série],
  lang: "xml", contient: "100204")

Une erreur 502, 503 ou 504 isolée ne déclenche qu'une règle de niveau 3. Cinq erreurs en 30 secondes provoquées par la même adresse déclenchent la règle 100204 de niveau 14, rangée dans le groupe `soc_impact` : c'est une preuve d'impact, qui justifie l'isolation (@fig-5xx-test).

#extrait("/infra/wazuh/custom/local_rules.xml", 49, 78, [Règles d'impact système : webshell, connexion sortante, logiciel malveillant],
  lang: "xml", contient: "100203")

Les trois règles d'impact s'appuient sur des règles natives de Wazuh. La règle 100200 hérite de la règle 554 (fichier ajouté, signalé par le contrôle d'intégrité) et ne retient que les extensions PHP dans le répertoire de dépôt. Les règles 100201 et 100203 héritent de la règle 530 (sortie d'une commande planifiée) et reconnaissent la sortie de la commande par son alias ; `ignore="60"` évite de répéter l'alerte pendant une minute. Preuves : @fig-webshell, @fig-outbound-isolation et @fig-clamav.

#extrait("/infra/wazuh/custom/local_rules.xml", 80, 105, [Alertes du WAF reprises dans le SIEM],
  lang: "xml", contient: "100112")

Les alertes de CrowdSec arrivent dans Wazuh sous forme de JSON (voir plus bas). La règle 100110 les reconnaît toutes ; 100111 et 100112 les classent selon le scénario, en attaque applicative (T1190) ou en déni de service (T1499.002). Preuve : @fig-crowdsec-wazuh.

== Collecte sur les serveurs : l'agent Wazuh

La configuration centralisée des agents est poussée par le manager. Elle définit ce que chaque serveur surveille, et donc ce que les règles précédentes peuvent voir.

#extrait("/infra/wazuh/custom/agent.conf", 1, 41, [Configuration centralisée des agents],
  lang: "xml", contient: "dvwa-outbound-tcp")

- *Lignes 3 à 6* : contrôle d'intégrité en temps réel du répertoire de dépôt, avec alerte sur tout nouveau fichier (règle 100200).
- *Lignes 11 à 16* : toutes les 5 secondes, l'agent du serveur web liste les connexions TCP établies et retire les flux attendus (HTTP entrant, dialogue avec le manager, boucle locale). Toute ligne restante est une connexion inattendue (règle 100201). C'est la compensation partielle de l'EDR décrite au chapitre « Stratégie de sécurité ».
- *Lignes 19 à 24* : toutes les 5 secondes, un script soumet les fichiers nouveaux ou modifiés à ClamAV (règle 100203).
- *Lignes 29 à 40* : l'agent du proxy lit le fichier d'alertes de CrowdSec et compte les connexions simultanées par adresse (règle 100205).

== Réponse active : du SIEM vers n8n

#extrait("/infra/wazuh/config/wazuh_cluster/wazuh_manager.conf", 303, 317, [Déclenchement de la réponse par le manager Wazuh],
  lang: "xml", contient: "100200,100201,100203,100204,100205")

Le manager appelle le script `n8n-webhook.sh` pour le brute force et pour les cinq règles d'impact ou de déni de service. Ce script (`infra/wazuh/active-response-n8n.sh`) transmet l'alerte complète à n8n avec le jeton d'authentification : vers le workflow « SOC - Blacklist IP » quand une adresse est en cause, directement vers le triage IA pour un impact sans adresse (connexion sortante, ou fichier PHP sans dépôt récent vu par le proxy). Les alertes du WAF (100110 à 100112) n'y figurent pas : CrowdSec prévient n8n directement par sa propre notification (@fig-n8n-blacklist), et Wazuh ne garde ces alertes que pour la traçabilité.

== WAF : les scénarios CrowdSec

CrowdSec lit le même journal JSON que l'agent Wazuh. Un analyseur dédié en extrait l'adresse source, le chemin, la méthode, le statut et l'agent utilisateur.

#extrait("/infra/crowdsec/acquis.yaml", 1, 4, [Source lue par CrowdSec], lang: "yaml", contient: "access.json")

#extrait("/infra/crowdsec/soc-nginx-json.yaml", 1, 27, [Analyseur du journal JSON du proxy], lang: "yaml", contient: "remote_addr")

Les scénarios sont des « seaux qui fuient » : chaque requête suspecte d'une même adresse (`groupby`) remplit le seau, qui se vide d'un évènement toutes les `leakspeed`. Quand il reçoit plus de `capacity` évènements avant de s'être vidé, il déborde et produit une alerte ; `distinct` ne compte qu'une fois une même charge, et `blackhole` évite une nouvelle alerte pour la même adresse pendant une minute. Les seuils sont réglés pour le laboratoire (@tab-scenarios).

#extrait("/infra/crowdsec/scenarios/soc-http-sqli-probing.yaml", 1, 26, [Scénario d'injection SQL, robuste aux évasions d'encodage],
  lang: "yaml", contient: "QueryUnescape(QueryUnescape")

Le filtre combine deux tests : la liste de motifs du hub CrowdSec (ligne 11) et une expression régulière appliquée après un *double* décodage des paramètres (ligne 12). La seconde attrape les variantes `union select` écrites avec des commentaires `/**/` ou un double encodage, qui échappaient à la seule liste de motifs (@fig-sqli-evasion).

#extrait("/infra/crowdsec/scenarios/soc-http-cmdi-probing.yaml", 1, 12, [Scénario d'injection de commande (filtre et seuils)],
  lang: "yaml", contient: "whoami")

Une injection de commande est reconnue par un séparateur shell (`;`, `|`, `&&`, `$(`…) suivi d'une commande système courante dans les paramètres décodés (@fig-cmdi-thehive).

#extrait("/infra/crowdsec/scenarios/soc-http-flood.yaml", 1, 9, [Scénario d'inondation HTTP (filtre et seuils)],
  lang: "yaml", contient: "capacity: 100")

Toutes les requêtes comptent ici, sans filtre sur leur contenu : le seau de 100 évènements qui se vide d'un évènement toutes les 100 millisecondes déborde au-delà d'un rythme soutenu d'environ dix requêtes par seconde pour une même adresse (@fig-flood-test).

== WAF : décision et transmission des alertes

#extrait("/infra/crowdsec/profiles.yaml", 1, 10, [Profil de décision de CrowdSec], lang: "yaml", contient: "http_default")

Le profil envoie chaque alerte par deux notifications : `http_default` vers n8n, qui déclenche le blocage, et `file_default` vers le fichier lu par l'agent Wazuh du proxy. La décision `ban` de quatre heures reste interne à CrowdSec : il n'est pas sur le chemin des requêtes (ADR 0001). Le blocage effectif est celui du proxy, qui expire après 15 minutes.

#extrait("/infra/crowdsec/file.yaml", 4, 8, [Format des alertes écrites pour Wazuh], lang: "yaml", contient: "\"program\": \"crowdsec\"")

Chaque alerte est écrite sur une ligne JSON portant `"program": "crowdsec"`, le champ que reconnaît la règle 100110.

#extrait("/infra/crowdsec/soc-whitelists.yaml", 1, 6, [Liste blanche neutralisée pour le laboratoire], lang: "yaml", contient: "255.255.255.255")

CrowdSec ignore par défaut les adresses privées, or toutes celles du laboratoire le sont, attaquant compris : la liste blanche est remplacée par une entrée sans effet. En production, elle devrait au contraire contenir les adresses d'administration et de supervision de l'ambassade.
