## Mots de passe Wazuh indexer/dashboard

Le fichier `infra/wazuh/config/wazuh_indexer/internal_users.yml` contient des hash bcrypt
figés pour les comptes `admin` et `kibanaserver`, correspondant aux mots de passe par
défaut documentés publiquement par Wazuh (`SecretPassword`, `kibanaserver`).

Changer `WAZUH_INDEXER_PASSWORD`/`WAZUH_DASHBOARD_PASSWORD` dans `.env` ne suffit pas :
l'indexer vérifie contre ces hash, pas contre les variables d'environnement.

Pour un déploiement réel, il faudrait régénérer ces hash avec l'outil `securityadmin.sh`
fourni par Wazuh. Non fait ici par contrainte de temps : les mots de passe par défaut
sont utilisés uniquement pour `INDEXER_PASSWORD`/`DASHBOARD_PASSWORD`, le mot de passe
de l'API Wazuh (`API_PASSWORD`) reste personnalisé car il n'est pas concerné.

## Ajustement des seuils CrowdSec (scénario SQLi)

Le scénario officiel `crowdsecurity/http-sqli-probbing-detection` exige 10 payloads SQLi
distincts en moins d'1 seconde (`capacity: 10`, `leakspeed: 1s`), calibré pour un vrai
trafic de scan automatisé à haut débit. En environnement de test manuel, ce seuil est
difficile à atteindre de façon fiable.

Pour la démonstration et les tests du labo, ces seuils ont été ajustés localement
(`capacity: 3`, `leakspeed: 30s`) via un fichier de surcouche monté dans le conteneur,
sans modifier le scénario officiel du Hub CrowdSec. En production, les valeurs par
défaut seraient conservées.

## IA : réflexion non désactivable et cas ambigus

- `gemini-3.8-flash` ne permet pas de désactiver la réflexion (niveaux low/medium/high). Même en `low`, un cas ambigu consomme environ 700 tokens de réflexion (≈ 0,0035 USD par alerte contre ≈ 0,001 USD). La limite de sortie est fixée à 4096 tokens pour éviter les coupures (`MAX_TOKENS`), et le plafond est de 30 appels par heure.
- Sur un cas ambigu (requête isolée vers /setup.php, C15), le modèle choisit parfois `block_ip`, parfois `dismiss_false_positive`. Garde-fou : un classement en faux positif n'est jamais appliqué sans IP présente dans l'inventaire des sources légitimes connues.
## Identifiants par défaut
- Indexer Wazuh : hashes par défaut (internal_users.yml). Labo en écoute sur 127.0.0.1 uniquement. À changer avant tout passage du dépôt en public.

- Cassandra (TheHive) : identifiants par défaut. Aucun port publié sur l'hôte (réseau Docker interne `thehive-net`). À changer avant tout passage du dépôt en public.

## Détection : évasion par encodage des espaces

- Les motifs de `sqli_probe_patterns.txt` sont écrits en URL-encodé (`%20union%20select%20`, `sleep%28`). Une requête qui encode l'espace en `+` (`id=1+UNION+SELECT+…`) ne correspond pas à ces motifs. Constaté le 14/10 : 6 requêtes SQLi envoyées avec `+`, 2 seulement versées dans le compteur du scénario, aucune alerte. Le même test avec des `%20` déclenche l'alerte. Piste de correction : normaliser `+` en `%20` avant le filtre, ou ajouter les formes décodées aux motifs.
- Étiquette MITRE du scénario CrowdSec : `attack.T1595.002` (scan de vulnérabilités). Le triage IA rapporte `T1190` (exploitation d'une application exposée) via `MITRE_BY_RULE`. À harmoniser.

## TheHive : licence et ressources

- Licence Community (valable jusqu'au 14/10/2027), liée à une seule instance par un code de défi. Ne pas recréer les volumes (`infra/thehive/cassandra`, `down -v`) ni relancer `init.sh`, sous peine de perdre la licence.
- Mémoire : TheHive utilise environ 88 % de sa limite de 2 GiB (mesure du 14/10). La stack entière occupe environ 4,7 GiB sur les 14 GiB de la machine.

## Isolation réseau (isolator + socket proxy) — ajouté le 2026-10-17
- Le socket proxy (`tecnativa/docker-socket-proxy`, épinglé par digest) autorise `NETWORKS` + `POST` : en plus de connect/disconnect, il permet aussi de créer ou supprimer des réseaux. `CONTAINERS`, `EXEC`, `IMAGES` et `VOLUMES` sont refusés, ce qui empêche de créer un conteneur privilégié depuis l'isolator.
- Le montage `:ro` du socket Docker n'empêche pas les écritures via l'API : la protection repose sur le filtrage du proxy et sur la liste blanche de l'isolator (`ALLOWED_TARGETS=dvwa`).
- HAProxy (dans le socket proxy) tourne en root sans chroot (avertissement au démarrage, comportement de l'image amont).
- Pendant l'isolation, DVWA est inaccessible pour tous les clients (effet voulu : le proxy renvoie 502).
- Les agents Wazuh perdent leur clé quand les conteneurs `dvwa` ou `proxy` sont recréés (`--build`) : réinscription nécessaire (`manage_agents -r`), avec de nouveaux ID (017/018 remplacés par 019/020 le 2026-10-17). Correction durable à faire.
- Relancer Wazuh avec `--env-file .env` (fichier à la racine) : sans lui, le manager démarre avec des mots de passe vides.

## Détection webshell FIM (règle 100200) — ajouté le 2026-10-17
- L'alerte FIM n'a pas d'IP source : l'isolation vise le serveur, pas une IP. Le blocage de l'IP de l'uploadeur viendra par corrélation upload->webshell (étape A10).
- `tests/ai/eval.py` déclenche désormais une isolation réelle de dvwa (cas webshell/reverse shell) : un `release` automatique a été ajouté en fin d'éval.
- `agent.conf` partagé surveille `/var/www/html/hackable/uploads` en temps réel ; l'agent `proxy` reçoit la même config et ignore ce dossier (inexistant chez lui).

## Détection XSS (scénario hub) — ajouté le 2026-10-21
- Le scénario `crowdsecurity/http-xss-probbing` télécharge ses patterns depuis `hub-data.crowdsec.net` : le premier démarrage nécessite un accès réseau. Ensuite le fichier reste en cache local.
- Le scénario exige 5 payloads **distincts** par IP (`distinct: http_args`) : un unique payload XSS n'est pas détecté. `blackhole: 5m` : une même IP ne redéclenche pas d'alerte pendant 5 minutes (impacte les tests rapprochés).
- Le mapping MITRE du scénario hub est T1595.002 ; l'alerte TheHive est étiquetée T1190 par le triage IA. La technique visée par la charge (T1059.007) n'est pas portée par l'alerte.
- L'IP de la passerelle Docker (ex. 172.18.0.1, l'hôte) est protégée par l'API de blocage (`protected_ip`) : une attaque lancée depuis l'hôte est escaladée à l'humain (`block:refused`), pas bloquée. Lancer les attaques depuis Kali.

## Détection injection de commandes (soc/http-cmdi-probing) — ajouté le 2026-10-21
- Le hub CrowdSec n'a pas de scénario d'injection de commandes (vérifié le 2026-10-21) : scénario custom, monté en `:ro`.
- Détection sur la query string uniquement (`$request_uri`). Un payload dans le **corps** POST n'est pas journalisé par nginx, donc non détecté. Journaliser `$request_body` exposerait les mots de passe du login : la solution cible est le composant AppSec (WAF) de CrowdSec, hors périmètre actuel.
- Regex : séparateur shell (`;` `|` `||` `&&` `` ` `` `$(` saut de ligne) suivi d'une commande de la liste (id, whoami, cat, ls, uname, nc, bash, sh, curl, wget, python, perl, php, ping, sleep, nslookup), après décodage `QueryUnescape` (le `+` est couvert). Les commandes hors liste ou obfusquées (`${IFS}`, variables, base64) ne sont pas détectées.
- Seuil de labo : 3 payloads distincts en 30 s, blackhole 1 min.

## Règle 100201 (connexion sortante inattendue) — ajouté le 2026-10-21
- Le signal est une connexion TCP ESTABLISHED hors flux légitimes (80 entrant, manager 1514/1515, 127.0.0.1), **sans attribution au processus** : `ss -p` ne voit pas les processus des autres utilisateurs sans `CAP_SYS_PTRACE`, capacité refusée sur le conteneur vulnérable. C'est « connexion sortante inattendue », pas « shell prouvé ».
- Sondage toutes les 5 s : une connexion plus courte peut passer inaperçue. UDP, DNS et ICMP ne sont pas couverts.
- Un flux sortant légitime ajouté plus tard (mise à jour, API externe) donnerait un faux positif : adapter l'exclusion dans `infra/wazuh/custom/agent.conf`.
- `logcollector.remote_commands=1` (monté depuis `infra/dvwa/local_internal_options.conf`) autorise les commandes poussées par le manager sur dvwa : le manager est considéré de confiance.
- La règle a `ignore="60"` : une seule alerte par minute.

## Configuration du manager Wazuh (volume wazuh_etc) — ajouté le 2026-10-21
- L'image copie `wazuh_manager.conf` vers `/var/ossec/etc/ossec.conf` uniquement à l'initialisation du volume `wazuh_etc`. Un changement ultérieur doit aussi être appliqué sur la config vivante (`docker exec ... sed -i` puis `wazuh-control restart`) : un `docker restart` ne suffit pas.
- Les clés de l'agent `dvwa` persistent (volume `dvwa_ossec_etc`). L'agent `proxy` garde la dette : clé perdue à la recréation du conteneur.

## Corrélation upload -> webshell (règle 100102 + Active Response) — ajouté le 2026-10-21
- Fenêtre de 180 s ; l'IP la plus récente est retenue. Plusieurs uploads concurrents de sources différentes peuvent être mal attribués : le nombre d'IP distinctes est indiqué dans les faits TheHive pour que l'analyste tranche.
- `remote_addr` est l'IP vue par nginx : derrière un proxy, un CDN ou un NAT, c'est l'IP intermédiaire.
- La corrélation lit `alerts.json` du manager (4 Mo en queue) : une rotation du journal juste avant l'alerte peut faire perdre l'upload.
- Le journal nginx est écrit après la fin de la requête : le script attend jusqu'à 6 s (3 essais) que l'alerte 100102 arrive.
- Le test crée le fichier PHP par `docker exec` (déclenche le FIM) : l'upload authentifié réel via DVWA n'a pas été rejoué.

## Agent aveugle après un changement de réseau (isolation / libération) — ajouté le 2026-10-21
- Quand l'isolator connecte ou déconnecte dvwa d'un réseau, la connexion TCP de l'agent Wazuh vers le manager devient morte. L'agent ne le détecte qu'après `time-reconnect` (60 s par défaut) : mesuré à 49 s après l'isolation (20:07:38 -> 20:08:27) et 60 s après la libération (20:20:27 -> 20:21:27).
- Pendant ce délai, les événements de l'agent (FIM, commandes) ne parviennent pas au manager. Après une isolation, l'effet est accepté (le serveur est confiné) ; après une libération, la surveillance reprend avec ce délai.
- Piste d'amélioration : réduire `notify_time` et `time-reconnect` dans la section `client` du `ossec.conf` de l'agent (non modifiable via `agent.conf` partagé).
- Les tests qui enchaînent isolation, libération puis nouvelle détection (`06-...`, `07-...`) doivent attendre la reconnexion de l'agent (le test 07 le fait ; le 06 doit être espacé d'au moins 1 min d'un test précédent).

## Intégration CrowdSec -> Wazuh (plugin file) — ajouté le 2026-10-21
- Sens unique CrowdSec -> Wazuh, comme l'intégration officielle. Le sens inverse (Wazuh -> blocage) passe par n8n et l'API de blocage du proxy.
- Le plugin `file` tourne sous `nobody` (uid 65534) : `data/crowdsec-alerts` est en `777` en labo. Durcissement possible : `sudo chown 65534:65534 data/crowdsec-alerts && chmod 750` (l'agent Wazuh, root, peut lire).
- Si le dossier est absent ou non inscriptible au démarrage, CrowdSec s'arrête (erreur fatale du plugin) et la détection HTTP est coupée (incident du 2026-10-21 de 20:34 à 20:38). Créer le dossier avec les bons droits avant `docker compose up`.
- Une ligne JSON est limitée à 64 Ko côté Wazuh : une alerte avec très nombreux événements peut être tronquée et ne pas être décodée.
- Les règles 100110/100111 n'ont pas d'Active Response (pas de doublon avec la voie n8n). La notification de test crée une alerte fictive 100110 (10.10.10.10).
- `cscli notifications test` n'est pas fiable en test automatisé : `cscli` arrête le plugin juste après l'envoi, et la ligne n'est pas toujours écrite. Le test d'intégration `tests/security/crowdsec-wazuh-link.sh` utilise donc une vraie attaque.

## Démarrage (soc-up.sh)
- Les warnings « volume already exists but was not created by Docker Compose » (Wazuh) sont bénins : volumes créés sous un autre nom de projet Compose. Correction possible : `external: true` ou nom de projet fixé.
- `soc-up.sh` attend l'état « running », pas « healthy » (TheHive peut rester en `starting` ~1 min de plus).
- `data/crowdsec-alerts` est en chmod 777 (dette de durcissement : chown 65534 + 750).

## Démarrage (soc-up.sh)
- Les warnings « volume already exists but was not created by Docker Compose » (Wazuh) sont bénins : volumes créés sous un autre nom de projet Compose. Correction possible : `external: true` ou nom de projet fixé.
- `soc-up.sh` attend l'état « running », pas « healthy » (TheHive peut rester en `starting` ~1 min de plus).
- `data/crowdsec-alerts` est en chmod 777 (dette de durcissement : chown 65534 + 750).

## Malware (ClamAV, règle 100203)
- ClamAV occupe ~1,2 Go de RAM en continu (`mem_limit: 2g`) ; la base se met à jour une fois par jour (rechargement = pic de RAM).
- Le scan est périodique (5 s) sur les fichiers nouveaux ou modifiés, pas à l'accès : un fichier peut exister quelques secondes avant détection.
- Réponse = blocage de l'IP + isolation du serveur ; le fichier infecté n'est ni supprimé ni mis en quarantaine automatiquement (éradication manuelle).
- L'état du scan est dans /tmp du conteneur dvwa : une recréation du conteneur relance un scan complet et peut réémettre des alertes.
- Python 3.5 dans l'image DVWA : pas de f-strings ni de sortie accentuée dans le script de scan.
- Comme le test 07 : la requête d'upload est vue par le proxy, le fichier est déposé côté serveur ; l'upload réel via DVWA authentifié n'est pas testé.
- La liste des règles d'impact est dupliquée dans deux nœuds n8n (« Préparer et anonymiser » et « Normaliser l'alerte ») : à factoriser.
- Le conteneur kali a `restart: no` : il faut le relancer (`--profile attack`) après un redémarrage de la machine.

## DoS applicatif (HTTP flood, règle 100112)
- Détection réactive : le blocage de l'IP intervient ~2 s après le seuil (100 requêtes) ; la première vague passe (300 requêtes reçues en 302 avant le blocage dans le test).
- Détection par IP source : un flood distribué (nombreuses IP sous le seuil) n'est pas détecté ; seuils calibrés pour le labo.
- Le scénario du hub `http-xss-probbing` porte une faute dans son nom : la règle 100111 accepte les deux orthographes.
- Les scripts 02b, 03b et 04 s'exécutent dans Kali (`docker exec kali bash /attacks/...`) ; 04b, 07 et 08 se lancent depuis l'hôte.

## Impact d'un DoS (règle 100204)
- Test par panne simulée (Apache arrêté dans dvwa) : il prouve la chaîne règle, Active Response, n8n, isolation, pas qu'un flood réel provoque un impact (un flood est bloqué en ~2 s avant tout impact, voir 04b).
- La règle exige 5 erreurs 502/503/504 de la même IP en 30 s : une panne due à plusieurs IP à la fois ne déclenche pas l'isolation. Les 500 sont exclus (une injection SQL peut en provoquer).
- Le champ `status` est un champ statique réservé de Wazuh : la règle 100103 filtre sur le texte brut du log (regex PCRE2).
- Un redémarrage du manager Wazuh interrompt l'analyse des alertes pendant ~5 min : toujours exécuter `wazuh-analysisd -t` avant `wazuh-control restart`.
- Les tests 07 et 08 recopient encore les fonctions de `tests/lib/soc-lab.sh` : à refactorer.

## Slowloris (règle 100205)
- Le blocage d'IP (403) s'applique après lecture complète des en-têtes : il n'agit pas sur les connexions déjà ouvertes avec des en-têtes incomplets. Elles sont coupées par `client_header_timeout 10s`, pas par le blocage. `worker_shutdown_timeout` a été testé : aucun effet mesuré (l'ancien worker reste actif au-delà de 10 s), il a été retiré.
- Une coupure immédiate des sockets demanderait un pare-feu réseau (iptables avec NET_ADMIN dans le proxy, ou bouncer pare-feu CrowdSec sur l'hôte) : écarté pour ne pas élever les privilèges du conteneur exposé.
- `client_body_timeout 10s` peut couper un upload lent légitime.
- Effet de bord observé : la fermeture de 200 connexions écrit environ 200 lignes 400 en 1 s et déclenche aussi le scénario CrowdSec `soc/http-flood` (ban redondant).
- Détection par polling (5 s) et seuil fixe de 30 connexions par IP : un attaquant sous le seuil n'est pas vu.
- Les blocages posés par n8n n'ont pas de durée de vie (la décision CrowdSec expire à 4 h, la ligne de blocklist.conf reste) : le déblocage est manuel.
- Test réalisé depuis une seule IP source (Kali), pas de slowloris distribué.
- Entrée MITRE de la règle 100205 absente de la table de n8n : à vérifier dans le cas TheHive.

## Tests de régression (`tests/run-all.sh`)
- **Règle 100101 (brute force) instable avec 4 requêtes** : sur l'historique Wazuh, 1 rafale de 4 requêtes sur 25 n'a produit aucune 100101, et 5 essais sur 10 en boucle de test. Cause non élucidée. Le test utilise donc une rafale de POST espacés (jusqu'à 40) et mesure les tentatives avant blocage.
- **`01-bruteforce.sh` (hydra) inutilisable tel quel** : DVWA répond 302 sans « Login failed », hydra s'arrête après 4 tentatives et annonce un faux succès.
- **Blackhole CrowdSec de 60 s** (`soc/http-cmdi-probing`) : une IP qui réessaie dans la minute ne produit pas de nouvelle alerte. En conditions normales la première alerte bloque l'IP. `run-all.sh` espace donc `crowdsec-link` et `cmdi`.
- **Blocages asynchrones** : un blocage (CrowdSec/Wazuh → n8n → proxy) peut arriver après un déblocage. Le harnais utilise `settle_unblock`.
- **Déduplication n8n (10 min)** : un test relancé pour la même règle dans les 10 min peut ne pas déclencher de blocage. `run-all.sh` refuse de démarrer avant 10 min.

## Détection SQLi (`soc/http-sqli-probing`)
- **Faux positif connu** : un texte légitime contenant « union » puis « select » dans cet ordre (ex. `trade+union+select+committee`) est compté. Borné par le seuil du scénario (3 requêtes distinctes). Resserrer davantage (ex. exiger `from`) risquerait de rater de vraies attaques : non mesuré.
- **Évasions non couvertes (non testées)** : commentaires MySQL `/*!50000union*/`, `UNION` fragmenté par des caractères nuls, charset exotiques. La couverture mesurée est : `+`, `%2B`, `/**/`, double encodage, casse mixte, `%20`.
- **Détection réactive** : la première requête passe avant le blocage, comme pour les autres scénarios.

## HTTPS (proxy)
- **Certificat auto-signé** (365 jours, `scripts/gen-tls.sh`, clé hors Git) : les navigateurs affichent un avertissement.
- **HTTP conservé** (ports 80/8080) en parallèle, sans redirection : les scénarios de régression l'utilisent. Un client peut donc éviter TLS.
- **Aucun scénario d'attaque rejoué en HTTPS** : seul `tests/security/https-proxy.sh` couvre le TLS. Le format de log étant identique, la détection devrait être la même, non prouvé.
- **Trafic proxy → DVWA en HTTP** (réseau `soc-app-net`) : le TLS est terminé au proxy.
- **HSTS et CSP volontairement absents** : HSTS est inadapté à un certificat auto-signé avec HTTP actif ; une CSP stricte casserait DVWA.
- **Port 8443 de l'hôte pris par le dashboard Wazuh** : le TLS du proxy est donc publié sur 8444.

## Authentification des webhooks n8n
- **Jeton unique partagé** (`X-SOC-Token`) pour les 4 webhooks entrants : pas de séparation par appelant, pas de rotation automatique.
- **Jeton en clair** dans `infra/.env`, `infra/wazuh/n8n-token` et `infra/crowdsec/http-n8n.yaml`, tous ignorés par Git, lisibles par l'utilisateur de l'hôte.
- **Transport en HTTP** entre conteneurs (`soc-app-net`) : le jeton n'est pas chiffré en transit.
- **`tests/ai/eval.py`** envoie le jeton mais n'a pas été relancé après le changement (il consomme des appels Gemini).
- **Avant correctif** : un appel sans jeton depuis un conteneur de `soc-app-net` avait suffi à faire bloquer une IP (203.0.113.77, adresse de documentation).

## Enrichissement CTI
- **Source unique** : la blocklist communautaire CrowdSec (interrogée en local). Ni AbuseIPDB ni VirusTotal, qui exigent une clé externe. Une IP absente de la liste n'est pas pour autant sûre.
- **IP privées non couvertes** : l'attaquant du labo (172.19.0.x) reçoit « non applicable ». La démonstration de l'enrichissement utilise une IP publique de la blocklist, par payload JSON, sans aucun trafic vers elle.
- **Alertes d'impact sans IP** (100200, 100201) : la LAPI répond 500 à une IP vide ; l'erreur est tolérée (3 s) et aucun fait CTI n'est ajouté.
- **Credential n8n manuel** : `CrowdSec CTI` doit être créé à la main après `gen-cti-bouncer.sh`.
- **Journal des décisions** : une première exécution n'a pas laissé d'entrée au journal alors qu'une seconde l'a fait. Cause non élucidée ; hypothèse non prouvée : écritures concurrentes des données statiques n8n.

## Évaluation de l'IA (A/B/C)
- **16 cas, 3 portent l'écart** (C06, C12, C15) : aucune significativité statistique. 12 cas sur 16 sont identiques entre règles, modèle brut et production.
- **Vérité terrain et prompt écrits par la même personne**, plusieurs cas acceptent deux décisions.
- **Stabilité** : 3 observations sur 6 cas ambigus seulement. Un quatrième passage a été refusé par le plafond de 30 appels par heure.
- **Un seul modèle** (Gemini 3.8 Flash). Le MITRE n'est pas comparé, il est imposé par table.
- **CTI non isolée** : C16 contre C15 est un indice, pas une preuve (aucun passage avec la CTI coupée).
- **`docs/ai-evaluation.md`** (12 cas, 17/10) et `run_eval.py` (autres prompts, 15 cas) décrivent d'anciennes évaluations, pas la production actuelle.
- **Effets de bord** : C07 et C08 isolent réellement DVWA (libéré à la fin). Les alertes TheHive de test portent `rule:ab-eval` et `rule:cti-test-*` : à supprimer avant la démo.

## Évaluation de l'IA (A/B/C)
- **16 cas, 3 portent l'écart** (C06, C12, C15) : aucune significativité statistique. 12 cas sur 16 sont identiques entre règles, modèle brut et production.
- **Vérité terrain et prompt écrits par la même personne**, plusieurs cas acceptent deux décisions.
- **Stabilité** : 3 observations sur 6 cas ambigus seulement. Un quatrième passage a été refusé par le plafond de 30 appels par heure.
- **Un seul modèle** (Gemini 3.8 Flash). Le MITRE n'est pas comparé, il est imposé par table.
- **CTI non isolée** : C16 contre C15 est un indice, pas une preuve (aucun passage avec la CTI coupée).
- **`docs/ai-evaluation.md`** (12 cas, 17/10) et `run_eval.py` (autres prompts, 15 cas) décrivent d'anciennes évaluations, pas la production actuelle.
- **Effets de bord** : C07 et C08 isolent réellement DVWA (libéré à la fin). Les alertes TheHive de test portent `rule:ab-eval` et `rule:cti-test-*` : à supprimer avant la démo.

## Architecture animée
- Les trajets sont décrits à la main dans `dashboard/paths.json` et contrôlés par `dashboard/verify_paths.py` (règles, workflows, Active Response, agents). L'ordre interne de n8n et les durées par lien ne sont pas mesurés : les durées d'étape de la scène sont estimées.
- Brute force : deux appels d'Active Response en 2 s mais une seule entrée au journal (`already_blocked`). Cause non élucidée, même symptôme que la première exécution perdue de la CTI (hypothèse non prouvée : écritures concurrentes des données statiques n8n).
- Le test bénin lève la règle 100100 (niveau 5) sur le POST de connexion : aucune réponse déclenchée, mais cette règle n'est pas comptée dans les faux positifs du tableau de bord.

## Détection XSS (scénario du hub `http-xss-probbing`)
- Seau à fuite : capacité 5, fuite 1 événement/s, blackhole 5 min. Un attaquant qui envoie moins d'environ un payload distinct par seconde n'atteint jamais le seuil : **XSS lent non détecté par ce scénario**. Observé quand les 6 payloads du test sont partis à 1 s d'intervalle (aucune alerte).
- Le test `02b` envoie donc ses payloads en parallèle. Le blackhole de 5 min reste un risque pour deux tests XSS rapprochés.

## Expiration des blocages (TTL)
- Défaut 900 s (`BLOCK_TTL_S`), purge toutes les 30 s dans le proxy : l'heure d'une IP est celle de sa première observation (précision ±30 s). Après un redémarrage du proxy, le compte à rebours repart de zéro (état dans `/tmp`).
- La décision CrowdSec locale (4 h) n'est pas supprimée à l'expiration : le compteur « bans locaux » du tableau de bord peut rester supérieur à la blocklist du proxy.
- `BLOCK_TTL_S` n'est pas encore passée par le compose : seule la valeur par défaut du script s'applique en production.

## Repli IA (Haiku 5.5)
- Haiku n'est appelé que si Gemini échoue (erreur d'API, arrêt anormal, JSON illisible) ou si la requête porte `force_model: "haiku"` (test et banc de mesure). Le plafond de 30 appels par heure reste consommé par l'appel Gemini qui précède.
- Les faits envoyés sont anonymisés comme pour Gemini, mais un **second fournisseur externe** les reçoit (à citer dans l'argument RGPD).
- Haiku renvoie parfois un bloc `thinking` avant le texte : la conversion cherche le premier bloc `text`. Les tokens de réflexion semblent compris dans `output_tokens` (déduit des chiffres, non confirmé par la documentation) ; `max_tokens` est à 4000.
- Aucune température n'est envoyée : la sortie de Haiku est moins déterministe que celle de Gemini. Qualité non mesurée à ce jour (variante D à venir).

## TheHive : mot de passe Cassandra par défaut
- Constaté le 25/10 : le compte `cassandra` accepte le mot de passe par défaut (le healthcheck du compose l'utilise). Aucun port n'est publié sur l'hôte (`docker port` vide pour Cassandra et Elasticsearch) : le mot de passe n'est atteignable que depuis le réseau Docker de TheHive. Changement reporté : modifier ce mot de passe peut casser TheHive, dont les volumes ne doivent pas être recréés.

## Comparaison Gemini / Haiku (banc de mesure, 25/10)
- 16 cas, un passage complet chacun, plus 2 passages supplémentaires de Haiku sur C06 et C15. Décision brute identique sur 15 cas sur 16.
- **C15 :** Haiku choisit `block_ip` à chaque passage (3/3), l'attendu est `escalate_human`, et le garde-fou de production ne le corrige pas (il ne traite que les `dismiss` sans inventaire). Sur ce cas, Haiku égale les règles seules. Le résultat de Gemini sur ce cas a varié entre passages.
- Textes non ancrés (`grounded=false`) : 4/16 pour chaque modèle. Aucune preuve que Haiku hallucine moins. `grounded` est une vérification par motifs, pas un détecteur général d'hallucination.
- Coût sur les mêmes faits : Gemini environ 0,0024 $ (calculé avec les prix du workflow), Haiku 0,0010 $ mesuré. Indicatif, un seul cas.
- Un seul passage par cas, annotations écrites avant la mesure : aucune conclusion statistique. Haiku reste un repli, pas un remplaçant.
- Cause du `grounded=false` de Haiku (8 entrées lues le 25/10) : l'unique indicateur est `reason(MONITOR_IP):ungrounded_number:24`, un nombre de la raison de l'étape `MONITOR_IP` absent des faits (indicateur faible). Texte relu sur une entrée : « surveiller un retour de l'IP pendant 24 h », le « 24 » est une durée de surveillance proposée par le modèle, pas un fait de l'incident ; les sept autres entrées portent le même indicateur, leur texte n'a pas été relu. Le chiffre mesure donc surtout la sensibilité du contrôle. Côté Gemini : indicateurs non stockés à l'époque, causes inconnues (`ab_eval.py` les enregistre désormais).

## Complétude des journaux (KPI « logs 100 % »)
- Mesurée par `tests/security/log-completeness.sh` : 101 requêtes marquées, 101 lignes nginx, 101 alertes Wazuh (règle témoin 100300), le 25/10/2026.
- Périmètre : un seul chemin d'URL, environ 4 requêtes par seconde, environ 25 s. Non mesuré : comportement en rafale (le blocage fausserait la mesure), événements sans règle, et l'écart entre événements reçus et traités par `analysisd` (776 le 25/10, non expliqué).

## Délai de notification (slide 15)
- Mesuré par `tests/security/notify-delay.py` le 25/10/2026 : 9 alertes, médiane 7,6 s, maximum 8,3 s, de la détection (alerte Wazuh ou CrowdSec) à la création de l'alerte TheHive (`_createdAt`).
- Il n'existe aucune notification sortante vers le RSSI (e-mail, messagerie) : seule l'alerte TheHive, visible par l'analyste, est mesurée.
- Les cibles de la slide 15 (2 h, 4 h, 6 h) sont lues comme des maximums ; le signe « > » du support est probablement une coquille, à confirmer.
- Une décision peut ne pas créer d'alerte (déduplication ou erreur) : le script les compte à part, sans les mesurer.

## Création des alertes TheHive : pas de reprise sur échec
- Le 25/10/2026, une clé d'API TheHive périmée dans le credential n8n a fait échouer toutes les créations d'alertes (statut `http_401` au journal des décisions) pendant un passage de la régression de 21 tests, dont 20 sont restés verts. Seul `tests/security/notify-delay.py` l'a détecté.
- Aucune reprise automatique : les alertes manquées ne sont pas recréées, et le tableau de bord ne signale pas encore les décisions dont l'alerte n'a pas été créée. Cause du renouvellement de la clé non prouvée (hypothèse : « Renew » dans l'interface de TheHive).

## Import des workflows n8n et credentials
- Un workflow importé depuis un JSON sans références de credentials perd ses credentials (constaté le 25/10/2026 : alertes TheHive en `Credentials not found`, 5 tests en échec). Les références (id et nom, sans secret) sont désormais versionnées dans `response/n8n/*.json` ; un import depuis le dépôt a conservé les credentials (test TheHive et régression de 21 tests).
- Sur une installation neuve, les credentials doivent exister dans n8n avant l'import (leurs valeurs ne sont jamais dans Git). Le credential Haiku n'est exercé que lors d'un repli de Gemini.
