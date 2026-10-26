# Sources d'architecture pour les diagrammes, générées le 2026-10-26 01:27 UTC par scripts/diagram-sources.py

Secrets masqués ; connexions n8n sans code. À croiser avec `docs/report/facts.json`.


---
## infra/docker-compose.yml

```yaml
name: soc-ambassade

services:
  proxy:
    build:
      context: ./nginx
    image: soc-ambassade-nginx:wazuh-agent
    container_name: proxy
    restart: unless-stopped
    hostname: proxy
    ports:
      - "${SOC_BIND_ADDR:-127.0.0.1}:8080:80"
      - "${SOC_BIND_ADDR:-127.0.0.1}:8444:443"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/nginx.conf:ro
      - ./nginx/blocklist.conf:/etc/nginx/blocklist.conf
      - ./nginx/tls:/etc/nginx/tls:ro
      - ../data/nginx-logs:/var/log/nginx
      - ../data/crowdsec-alerts:/var/log/crowdsec-alerts:ro
      - proxy_ossec_etc:/var/ossec/etc   # persiste client.keys
      - ./nginx/local_internal_options.conf:/var/ossec/etc/local_internal_options.conf:ro
      - ./nginx/conn-count.sh:/opt/soc/conn-count.sh:ro
    networks:
      - edge-net
      - app-net
    depends_on:
      - dvwa
    mem_limit: 128m
    environment:
      BLOCK_API_TOKEN: <masqué>
      NEVER_BLOCK: ${NEVER_BLOCK:-}

  dvwa:
    build:
      context: ./dvwa
    image: soc-ambassade-dvwa:wazuh-agent
    container_name: dvwa
    restart: unless-stopped
    hostname: dvwa
    volumes:
      - dvwa_ossec_etc:/var/ossec/etc   # persiste client.keys (pas de réinscription à chaque recréation)
      - ./dvwa/local_internal_options.conf:/var/ossec/etc/local_internal_options.conf:ro
      - ./dvwa/clamav-scan.py:/opt/soc/clamav-scan.py:ro
    networks:
      - app-net
    mem_limit: 512m

  clamav:
    image: clamav/clamav:stable@sha256:<empreinte d'image>
    container_name: clamav
    restart: unless-stopped
    environment:
      - FRESHCLAM_CHECKS=1          # 1 mise à jour de signatures par jour (limite les rechargements RAM)
    volumes:
      - clamav_db:/var/lib/clamav   # base de signatures persistée
    networks:
      - app-net
    mem_limit: 2g

  kali:
    build: ./kali
    container_name: kali
    profiles: ["attack"]
    networks:
      - edge-net
    volumes:
      - ../tests/attacks:/attacks:ro
    mem_limit: 768m

  n8n:
    image: n8nio/n8n:2.41.6
    container_name: n8n
    restart: unless-stopped
    ports:
      - "127.0.0.1:5678:5678"
    environment:
      - N8N_SECURE_COOKIE=false
      - NODE_OPTIONS=--max-old-space-size=768
    volumes:
      - n8n_data:/home/node/.n8n
    networks:
      - app-net
    mem_limit: 1024m

  crowdsec:
    image: crowdsecurity/crowdsec:v1.8.1
    container_name: crowdsec
    restart: unless-stopped
    environment:
      - COLLECTIONS=crowdsecurity/nginx
      - DISABLE_SCENARIOS=crowdsecurity/http-sqli-probing
      - DISABLE_PARSERS=crowdsecurity/whitelists
    volumes:
      - crowdsec_config:/etc/crowdsec
      - crowdsec_data:/var/lib/crowdsec/data
      - ../data/nginx-logs:/var/log/nginx:ro
      - ./crowdsec/acquis.yaml:/etc/crowdsec/acquis.yaml:ro
      - ./crowdsec/soc-nginx-json.yaml:/etc/crowdsec/parsers/s01-parse/soc-nginx-json.yaml:ro
      - ./crowdsec/scenarios/soc-http-sqli-probing.yaml:/etc/crowdsec/scenarios/soc-http-sqli-probing.yaml:ro
      - ./crowdsec/scenarios/soc-http-cmdi-probing.yaml:/etc/crowdsec/scenarios/soc-http-cmdi-probing.yaml:ro
      - ./crowdsec/scenarios/soc-http-flood.yaml:/etc/crowdsec/scenarios/soc-http-flood.yaml:ro
      - ./crowdsec/soc-whitelists.yaml:/etc/crowdsec/parsers/s02-enrich/soc-whitelists.yaml:ro
      - ./crowdsec/http-n8n.yaml:/etc/crowdsec/notifications/http.yaml:ro
      - ./crowdsec/profiles.yaml:/etc/crowdsec/profiles.yaml:ro
      - ./crowdsec/file.yaml:/etc/crowdsec/notifications/file.yaml:ro
      - ../data/crowdsec-alerts:/var/log/crowdsec-alerts
    networks:
      - app-net
    mem_limit: 256m

  ollama:
    image: ollama/ollama:latest
    container_name: ollama
    profiles: ["ai-eval"]   # docker compose --profile ai-eval up -d ollama
    ports:
      - "127.0.0.1:11434:11434"
    environment:
      - OLLAMA_NUM_PARALLEL=1
      - OLLAMA_MAX_LOADED_MODELS=1
    volumes:
      - ollama_models:/root/.ollama
    networks:
      - app-net
    mem_limit: 6g

  socket-proxy:
    image: tecnativa/docker-socket-proxy@sha256:<empreinte d'image>
    container_name: socket-proxy
    restart: unless-stopped
    environment:
      - NETWORKS=1
      - POST=1
      - CONTAINERS=0
      - EXEC=0
      - IMAGES=0
      - VOLUMES=0
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
    networks:
      - docker-api-net
    mem_limit: 64m

  isolator:
    build: ./isolator
    image: soc-ambassade-isolator:1.0.0
    container_name: isolator
    restart: unless-stopped
    environment:
      - ISOLATOR_API_TOKEN=<masqué>
      - ALLOWED_TARGETS=dvwa
      - APP_NET=soc-app-net
      - QUARANTINE_NET=soc-quarantine-net
      - DOCKER_API=http://socket-proxy:2375
    depends_on:
      - socket-proxy
    networks:
      - app-net
      - docker-api-net
    mem_limit: 64m

networks:
  edge-net:
    name: soc-edge-net
  app-net:
    name: soc-app-net
  docker-api-net:
    name: soc-docker-api-net
    internal: true

volumes:
  n8n_data:
    external: true
    name: soc-ambassade_n8n_data
  crowdsec_config:
    external: true
    name: soc-ambassade_crowdsec_config
  crowdsec_data:
    external: true
    name: soc-ambassade_crowdsec_data
  clamav_db:
  dvwa_ossec_etc:
    name: soc-ambassade_dvwa_ossec_etc
  proxy_ossec_etc:
    name: soc-ambassade_proxy_ossec_etc
  ollama_models:
```

---
## infra/thehive/docker-compose.yml

```yaml
# TheHive 5.8.1 - profil labo allégé (sans Cortex ni Nginx).
# Inspiré de https://docs.strangebee.com/thehive/installation/docker/ (versions épinglées).
name: thehive
services:
  cassandra:
    image: cassandra:4.1.12
    container_name: thehive-cassandra
    restart: unless-stopped
    user: "${HIVE_UID}:${HIVE_GID}"
    environment:
      - CASSANDRA_CLUSTER_NAME=TheHive
      - CASSANDRA_AUTHENTICATOR=PasswordAuthenticator
      - CASSANDRA_NUM_TOKENS=<masqué>
      - MAX_HEAP_SIZE=1024M
      - HEAP_NEWSIZE=256M
    volumes:
      - ./cassandra/data:/var/lib/cassandra
      - ./cassandra/logs:/var/log/cassandra
    deploy: { resources: { limits: { memory: 2G } } }
    memswap_limit: 2G
    networks: [thehive-net]
    healthcheck:
      test: ["CMD-SHELL", "cqlsh -u cassandra -p cassandra -e 'describe keyspaces' || exit 1"]
      start_period: 120s
      interval: 10s
      timeout: 10s
      retries: 12

  elasticsearch:
    image: elasticsearch:8.19.23
    container_name: thehive-elasticsearch
    restart: unless-stopped
    user: "${HIVE_UID}:0"
    environment:
      - http.host=0.0.0.0
      - discovery.type=single-node
      - cluster.name=hive
      - thread_pool.search.queue_size=100000
      - thread_pool.write.queue_size=100000
      - bootstrap.memory_lock=true
      - xpack.security.enabled=true
      - ELASTIC_PASSWORD=<masqué>
      - ES_JAVA_OPTS=-Xms1G -Xmx1G
    volumes:
      - ./elasticsearch/data:/usr/share/elasticsearch/data
      - ./elasticsearch/logs:/usr/share/elasticsearch/logs
    ulimits: { nofile: { soft: 65536, hard: 65536 } }
    deploy: { resources: { limits: { memory: 2G } } }
    memswap_limit: 2G
    networks: [thehive-net]
    healthcheck:
      test: ["CMD-SHELL", "curl -f -s -u 'elastic:${elasticsearch_password}' http://localhost:9200/_cat/health || exit 1"]
      start_period: 40s
      interval: 10s
      timeout: 5s
      retries: 12

  thehive:
    image: strangebee/thehive:5.8.1
    container_name: thehive
    hostname: thehive
    restart: unless-stopped
    command: '--no-config --no-config-secret'
    user: "${HIVE_UID}:${HIVE_GID}"
    environment:
      - |
        JAVA_OPTS=
          -Xms1280M
          -Xmx1280M
          -XX:MaxMetaspaceSize=400m
          -XX:ReservedCodeCacheSize=250m
    volumes:
      - ./thehive/config:/etc/thehive:ro
      - ./thehive/data/files:/opt/thp/thehive/files
      - ./thehive/logs:/var/log/thehive
    deploy: { resources: { limits: { memory: 2G } } }
    memswap_limit: 2G
    networks: [thehive-net, soc-app-net]
    ports:
      - "127.0.0.1:9000:9000"
    healthcheck:
      test: ["CMD-SHELL", "curl -s -f localhost:9000/thehive/api/status || exit 1"]
      start_period: 120s
      interval: 10s
      timeout: 5s
      retries: 10
    depends_on:
      elasticsearch: { condition: service_healthy }
      cassandra: { condition: service_healthy }

networks:
  thehive-net:
  soc-app-net:
    external: true
```

---
## infra/wazuh/docker-compose.yml

```yaml
# Wazuh App Copyright (C) 2017, Wazuh Inc. (License GPLv2)
services:
  wazuh.manager:
    image: wazuh/wazuh-manager:4.14.8
    hostname: wazuh.manager
    restart: unless-stopped
    networks:
      app-net: {}
      quarantine-net:
        aliases:
          - wazuh.manager
    ulimits:
      memlock:
        soft: -1
        hard: -1
      nofile:
        soft: 655360
        hard: 655360
    ports:
      - "127.0.0.1:1514:1514"
      - "127.0.0.1:1515:1515"
      - "127.0.0.1:514:514/udp"
      - "127.0.0.1:55000:55000"
    environment:
      - INDEXER_URL="https://wazuh.indexer:9200"
      - INDEXER_USERNAME=admin
      - INDEXER_PASSWORD=<masqué>
      - FILEBEAT_SSL_VERIFICATION_MODE=full
      - SSL_CERTIFICATE_AUTHORITIES=/etc/ssl/root-ca.pem
      - SSL_CERTIFICATE=/etc/ssl/filebeat.pem
      - SSL_KEY=<masqué>
      - API_USERNAME=wazuh-wui
      - API_PASSWORD=<masqué>
    volumes:
      - wazuh_api_configuration:/var/ossec/api/configuration
      - wazuh_etc:/var/ossec/etc
      - wazuh_logs:/var/ossec/logs
      - wazuh_queue:/var/ossec/queue
      - wazuh_var_multigroups:/var/ossec/var/multigroups
      - wazuh_integrations:/var/ossec/integrations
      - wazuh_active_response:/var/ossec/active-response/bin
      - wazuh_agentless:/var/ossec/agentless
      - wazuh_wodles:/var/ossec/wodles
      - filebeat_etc:/etc/filebeat
      - filebeat_var:/var/lib/filebeat
      - ./config/wazuh_indexer_ssl_certs/root-ca-manager.pem:/etc/ssl/root-ca.pem
      - ./config/wazuh_indexer_ssl_certs/wazuh.manager.pem:/etc/ssl/filebeat.pem
      - ./config/wazuh_indexer_ssl_certs/wazuh.manager-key.pem:/etc/ssl/filebeat.key
      - ./config/wazuh_cluster/wazuh_manager.conf:/wazuh-config-mount/etc/ossec.conf
      - ./custom/local_rules.xml:/var/ossec/etc/rules/local_rules.xml:ro
      - ./custom/agent.conf:/var/ossec/etc/shared/default/agent.conf:ro
      - ./active-response-n8n.sh:/var/ossec/active-response/bin/n8n-webhook.sh:ro
      - ./n8n-token:/etc/soc/n8n-token:ro

  wazuh.indexer:
    image: wazuh/wazuh-indexer:4.14.8
    hostname: wazuh.indexer
    restart: unless-stopped
    networks:
      - app-net
    ports:
      - "127.0.0.1:9200:9200"
    environment:
      - "OPENSEARCH_JAVA_OPTS=-Xms1g -Xmx1g"
    ulimits:
      memlock:
        soft: -1
        hard: -1
      nofile:
        soft: 65536
        hard: 65536
    volumes:
      - wazuh-indexer-data:/var/lib/wazuh-indexer
      - ./config/wazuh_indexer_ssl_certs/root-ca.pem:/usr/share/wazuh-indexer/config/certs/root-ca.pem
      - ./config/wazuh_indexer_ssl_certs/wazuh.indexer-key.pem:/usr/share/wazuh-indexer/config/certs/wazuh.indexer.key
      - ./config/wazuh_indexer_ssl_certs/wazuh.indexer.pem:/usr/share/wazuh-indexer/config/certs/wazuh.indexer.pem
      - ./config/wazuh_indexer_ssl_certs/admin.pem:/usr/share/wazuh-indexer/config/certs/admin.pem
      - ./config/wazuh_indexer_ssl_certs/admin-key.pem:/usr/share/wazuh-indexer/config/certs/admin-key.pem
      - ./config/wazuh_indexer/wazuh.indexer.yml:/usr/share/wazuh-indexer/config/opensearch.yml
      - ./config/wazuh_indexer/internal_users.yml:/usr/share/wazuh-indexer/config/opensearch-security/internal_users.yml

  wazuh.dashboard:
    image: wazuh/wazuh-dashboard:4.14.8
    hostname: wazuh.dashboard
    restart: unless-stopped
    networks:
      - app-net
    ports:
      - "127.0.0.1:8443:5601"
    environment:
      - INDEXER_USERNAME=admin
      - INDEXER_PASSWORD=<masqué>
      - WAZUH_API_URL=https://wazuh.manager
      - DASHBOARD_USERNAME=kibanaserver
      - DASHBOARD_PASSWORD=<masqué>
      - API_USERNAME=wazuh-wui
      - API_PASSWORD=<masqué>
    volumes:
      - ./config/wazuh_indexer_ssl_certs/wazuh.dashboard.pem:/usr/share/wazuh-dashboard/certs/wazuh-dashboard.pem
      - ./config/wazuh_indexer_ssl_certs/wazuh.dashboard-key.pem:/usr/share/wazuh-dashboard/certs/wazuh-dashboard-key.pem
      - ./config/wazuh_indexer_ssl_certs/root-ca.pem:/usr/share/wazuh-dashboard/certs/root-ca.pem
      - ./config/wazuh_dashboard/opensearch_dashboards.yml:/usr/share/wazuh-dashboard/config/opensearch_dashboards.yml
      - ./config/wazuh_dashboard/wazuh.yml:/usr/share/wazuh-dashboard/data/wazuh/config/wazuh.yml
      - wazuh-dashboard-config:/usr/share/wazuh-dashboard/data/wazuh/config
      - wazuh-dashboard-custom:/usr/share/wazuh-dashboard/plugins/wazuh/public/assets/custom
    depends_on:
      - wazuh.indexer
    links:
      - wazuh.indexer:wazuh.indexer
      - wazuh.manager:wazuh.manager

volumes:
  wazuh_api_configuration:
  wazuh_etc:
  wazuh_logs:
  wazuh_queue:
  wazuh_var_multigroups:
  wazuh_integrations:
  wazuh_active_response:
  wazuh_agentless:
  wazuh_wodles:
  filebeat_etc:
  filebeat_var:
  wazuh-indexer-data:
  wazuh-dashboard-config:
  wazuh-dashboard-custom:

networks:
  app-net:
    name: soc-app-net
    external: true
  quarantine-net:
    name: soc-quarantine-net
    external: true
```

---
## Conteneurs en cours d'exécution

```
proxy	soc-ambassade-nginx:wazuh-agent	127.0.0.1:8080->80/tcp, 127.0.0.1:8444->443/tcp
wazuh-wazuh.manager-1	wazuh/wazuh-manager:4.14.8	127.0.0.1:1514-1515->1514-1515/tcp, 127.0.0.1:514->514/udp, 127.0.0.1:55000->55000/tcp, 1516/tcp
wazuh-wazuh.dashboard-1	wazuh/wazuh-dashboard:4.14.8	443/tcp, 127.0.0.1:8443->5601/tcp
crowdsec	crowdsecurity/crowdsec:v1.8.1	
dvwa	soc-ambassade-dvwa:wazuh-agent	80/tcp
clamav	clamav/clamav:stable	3310/tcp, 7357/tcp
wazuh-wazuh.indexer-1	wazuh/wazuh-indexer:4.14.8	127.0.0.1:9200->9200/tcp
n8n	n8nio/n8n:2.41.6	127.0.0.1:5678->5678/tcp
isolator	soc-ambassade-isolator:1.0.0	9100/tcp
socket-proxy	1f5038b54f06	2375/tcp
thehive	strangebee/thehive:5.8.1	127.0.0.1:9000->9000/tcp
thehive-cassandra	cassandra:4.1.12	7000-7001/tcp, 7199/tcp, 9042/tcp, 9160/tcp
thehive-elasticsearch	elasticsearch:8.19.23	9200/tcp, 9300/tcp
kali	soc-ambassade-kali
```

---
## Réseaux Docker et conteneurs attachés

- `soc-app-net` : interne=false | crowdsec wazuh-wazuh.indexer-1 clamav dvwa n8n proxy thehive wazuh-wazuh.manager-1 isolator wazuh-wazuh.dashboard-1
- `soc-docker-api-net` : interne=true | socket-proxy isolator
- `soc-edge-net` : interne=false | kali proxy
- `soc-quarantine-net` : interne=true | wazuh-wazuh.manager-1
- `thehive_thehive-net` : interne=false | thehive-elasticsearch thehive thehive-cassandra

---
## Trajets par scénario (dashboard/paths.json, contrôlés par dashboard/verify_paths.py)

Types de lien : traffic, detect, response, visibility. Les durées d'étape sont estimées ; seuls les délais de bout en bout sont mesurés.

### Attaque applicative web / Brute force (règles : 100100, 100101)
Mesuré : alerte → blocage 1 s · 2e appel d'AR 2 s plus tard, une seule entrée au journal
- étape 1 : Attaquant → Proxy Nginx (POST /login.php) [traffic]
- étape 2 : Proxy Nginx → DVWA (relais) [traffic]
- étape 2 : Proxy Nginx → Agent proxy (lecture access.json) [detect]
- étape 3 : Agent proxy → Wazuh (100100 ×3 puis 100101) [detect]
- étape 4 : Wazuh → Active Response (Active Response 100101) [response]
- étape 5 : Active Response → n8n · Blocage IP (webhook (jeton)) [response]
- étape 6 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 7 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 7 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 8 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 9 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 10 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 11 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 12 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 13 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Attaque applicative web / XSS (règles : crowdsecurity/http-xss-probbing, crowdsecurity/http-xss-probing)
Mesuré : alerte → blocage 1 s · blocage → journal 5 s
- étape 1 : Attaquant → Proxy Nginx (requêtes HTTP) [traffic]
- étape 2 : Proxy Nginx → DVWA (relais) [traffic]
- étape 2 : Proxy Nginx → CrowdSec (lecture access.json) [detect]
- étape 3 : CrowdSec → n8n · Blocage IP (notification HTTP (jeton)) [response]
- étape 3 : CrowdSec → Agent proxy (fichier crowdsec_alerts.json) [visibility]
- étape 3 : DVWA → Agent DVWA (journaux Apache lus par l'agent) [visibility]
- étape 4 : Agent proxy → Wazuh (règle 100111 (copie SIEM)) [visibility]
- étape 4 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 4 : Agent DVWA → Wazuh (règle intégrée 31105 observée (aucune réponse)) [visibility]
- étape 5 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 5 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 6 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 7 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 8 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 9 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 10 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 11 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Attaque applicative web / Injection SQL (règles : soc/http-sqli-probing)
Mesuré : alerte → blocage 1 s · blocage → journal 5 s
- étape 1 : Attaquant → Proxy Nginx (requêtes HTTP) [traffic]
- étape 2 : Proxy Nginx → DVWA (relais) [traffic]
- étape 2 : Proxy Nginx → CrowdSec (lecture access.json) [detect]
- étape 3 : CrowdSec → n8n · Blocage IP (notification HTTP (jeton)) [response]
- étape 3 : CrowdSec → Agent proxy (fichier crowdsec_alerts.json) [visibility]
- étape 3 : DVWA → Agent DVWA (journaux Apache lus par l'agent) [visibility]
- étape 4 : Agent proxy → Wazuh (règle 100111 (copie SIEM)) [visibility]
- étape 4 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 4 : Agent DVWA → Wazuh (règle intégrée 31103 observée (aucune réponse)) [visibility]
- étape 5 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 5 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 6 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 7 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 8 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 9 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 10 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 11 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Attaque applicative web / Injection de commande (règles : soc/http-cmdi-probing)
Mesuré : alerte → blocage 1 s · blocage → journal 5 s
- étape 1 : Attaquant → Proxy Nginx (requêtes HTTP) [traffic]
- étape 2 : Proxy Nginx → DVWA (relais) [traffic]
- étape 2 : Proxy Nginx → CrowdSec (lecture access.json) [detect]
- étape 3 : CrowdSec → n8n · Blocage IP (notification HTTP (jeton)) [response]
- étape 3 : CrowdSec → Agent proxy (fichier crowdsec_alerts.json) [visibility]
- étape 4 : Agent proxy → Wazuh (règle 100111 (copie SIEM)) [visibility]
- étape 4 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 5 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 5 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 6 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 7 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 8 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 9 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 10 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 11 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Impact sur le serveur / Upload + webshell (règles : 100200)
Mesuré : alerte → blocage 0 s · blocage → isolation 5 s
- étape 1 : Attaquant → Proxy Nginx (POST upload (fichier anodin : sert seulement à la corrélation)) [traffic]
- étape 2 : Proxy Nginx → DVWA (upload) [traffic]
- étape 2 : Proxy Nginx → Agent proxy (lecture access.json) [detect]
- étape 3 : Agent proxy → Wazuh (100102 (upload vu)) [detect]
- étape 3 : DVWA → Agent DVWA (FIM temps réel (fichier créé directement par le test)) [detect]
- étape 4 : Agent DVWA → Wazuh (règle 100200) [detect]
- étape 5 : Wazuh → Active Response (Active Response 100200) [response]
- étape 6 : Active Response → Wazuh (lecture locale d'alerts.json : uploadeur des 180 s précédentes (si trouvé)) [visibility]
- étape 7 : Active Response → n8n · Blocage IP (webhook (jeton)) [response]
- étape 8 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 9 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 9 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 10 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 11 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 12 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 13 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 14 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 15 : n8n · Triage IA → Isolateur (API :9100 (jeton) · isolation imposée par la règle d'impact) [response]
- étape 16 : Isolateur → Quarantaine (réseau de quarantaine) [response]
- étape 16 : Isolateur → n8n · Triage IA (réponse API : serveur isolé) [response]
- étape 17 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Impact sur le serveur / Malware (EICAR) (règles : 100203)
Mesuré : alerte → blocage 1 s · blocage → isolation 5 s
- étape 1 : Attaquant → Proxy Nginx (POST upload (fichier anodin : sert seulement à la corrélation)) [traffic]
- étape 2 : Proxy Nginx → DVWA (upload) [traffic]
- étape 2 : Proxy Nginx → Agent proxy (lecture access.json) [detect]
- étape 3 : Agent proxy → Wazuh (100102 (upload vu)) [detect]
- étape 3 : DVWA → Agent DVWA (EICAR écrit dans DVWA par le test ; scan planifié (5 s)) [detect]
- étape 4 : Agent DVWA → ClamAV (INSTREAM :3310 (5 s)) [detect]
- étape 4 : Agent DVWA → Wazuh (FIM : fichier ajouté (règle 554, aucune réponse)) [visibility]
- étape 5 : ClamAV → Agent DVWA (verdict FOUND) [detect]
- étape 6 : Agent DVWA → Wazuh (règle 100203) [detect]
- étape 7 : Wazuh → Active Response (Active Response 100203) [response]
- étape 8 : Active Response → Wazuh (lecture locale d'alerts.json : uploadeur des 180 s précédentes (si trouvé)) [visibility]
- étape 9 : Active Response → n8n · Blocage IP (webhook (jeton)) [response]
- étape 10 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 11 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 11 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 12 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 13 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 14 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 15 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 16 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 17 : n8n · Triage IA → Isolateur (API :9100 (jeton) · isolation imposée par la règle d'impact) [response]
- étape 18 : Isolateur → Quarantaine (réseau de quarantaine) [response]
- étape 18 : Isolateur → n8n · Triage IA (réponse API : serveur isolé) [response]
- étape 19 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Impact sur le serveur / Reverse shell (règles : 100201)
Mesuré : alerte → isolation 5 s (pas de blocage : aucune IP)
- étape 1 : DVWA → Attaquant (connexion sortante :4444 (provoquée par le test)) [traffic]
- étape 2 : DVWA → Agent DVWA (ss toutes les 5 s) [detect]
- étape 3 : Agent DVWA → Wazuh (règle 100201) [detect]
- étape 4 : Wazuh → Active Response (Active Response 100201) [response]
- étape 5 : Active Response → n8n · Triage IA (webhook ai-triage (sans IP)) [response]
- étape 6 : n8n · Triage IA → CTI CrowdSec (appel avec IP vide) [detect]
- étape 7 : CTI CrowdSec → n8n · Triage IA (erreur 500 tolérée, aucun fait CTI) [detect]
- étape 8 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 9 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 10 : n8n · Triage IA → Isolateur (API :9100 (jeton) · isolation imposée par la règle d'impact) [response]
- étape 11 : Isolateur → Quarantaine (réseau de quarantaine) [response]
- étape 11 : Isolateur → n8n · Triage IA (réponse API : serveur isolé) [response]
- étape 12 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Déni de service / Flood HTTP (règles : soc/http-flood, 100112)
Mesuré : alerte → blocage 1 s · blocage → journal 6 s
- étape 1 : Attaquant → Proxy Nginx (requêtes HTTP) [traffic]
- étape 2 : Proxy Nginx → DVWA (relais) [traffic]
- étape 2 : Proxy Nginx → CrowdSec (lecture access.json) [detect]
- étape 3 : CrowdSec → n8n · Blocage IP (notification HTTP (jeton)) [response]
- étape 3 : CrowdSec → Agent proxy (fichier crowdsec_alerts.json) [visibility]
- étape 4 : Agent proxy → Wazuh (règle 100112 (copie SIEM)) [visibility]
- étape 4 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 5 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 5 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 6 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 7 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 8 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 9 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 10 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 11 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Déni de service / Slowloris (règles : 100205)
Mesuré : alerte → blocage 1 s · 2e blocage 6 s plus tard (alerte flood redondante)
- étape 1 : Attaquant → Proxy Nginx (connexions lentes) [traffic]
- étape 2 : Proxy Nginx → Agent proxy (conn-count.sh (5 s)) [detect]
- étape 3 : Agent proxy → Wazuh (règle 100205) [detect]
- étape 4 : Wazuh → Active Response (Active Response 100205) [response]
- étape 5 : Active Response → n8n · Blocage IP (webhook (jeton)) [response]
- étape 6 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 7 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 7 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 8 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 8 : Proxy Nginx → CrowdSec (rafale de 400/408 à la coupure des connexions) [detect]
- étape 9 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 9 : CrowdSec → n8n · Blocage IP (notification HTTP : blocage redondant (aucune entrée au journal ensuite : déduplication probable)) [response]
- étape 9 : CrowdSec → Agent proxy (fichier crowdsec_alerts.json) [visibility]
- étape 10 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 10 : Agent proxy → Wazuh (règle 100112 (copie SIEM)) [visibility]
- étape 11 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 12 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 13 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Déni de service / DoS avec impact (5xx) (règles : 100204, 100103)
Mesuré : alerte → blocage 0 s · blocage → isolation 5 s
- étape 1 : Attaquant → Proxy Nginx (requêtes HTTP) [traffic]
- étape 2 : Proxy Nginx → DVWA (502 si Apache arrêté) [traffic]
- étape 2 : Proxy Nginx → Agent proxy (lecture access.json) [detect]
- étape 3 : Agent proxy → Wazuh (100103 puis 100204) [detect]
- étape 4 : Wazuh → Active Response (Active Response 100204) [response]
- étape 5 : Active Response → n8n · Blocage IP (webhook (jeton)) [response]
- étape 6 : n8n · Blocage IP → API de blocage (API :9000 (jeton)) [response]
- étape 7 : API de blocage → Proxy Nginx (rechargement nginx : 403) [response]
- étape 7 : API de blocage → n8n · Blocage IP (résultat du blocage) [response]
- étape 8 : n8n · Blocage IP → n8n · Triage IA (webhook ai-triage (résultat du blocage inclus)) [response]
- étape 9 : n8n · Triage IA → CTI CrowdSec (API locale CrowdSec) [detect]
- étape 10 : CTI CrowdSec → n8n · Triage IA (décision communautaire ou aucune) [detect]
- étape 11 : n8n · Triage IA → Gemini (externe) (faits anonymisés) [response]
- étape 12 : Gemini (externe) → n8n · Triage IA (décision JSON, puis garde-fous) [response]
- étape 13 : n8n · Triage IA → Isolateur (API :9100 (jeton) · isolation imposée par la règle d'impact) [response]
- étape 14 : Isolateur → Quarantaine (réseau de quarantaine) [response]
- étape 14 : Isolateur → n8n · Triage IA (réponse API : serveur isolé) [response]
- étape 15 : n8n · Triage IA → TheHive (journal des décisions, puis alerte enrichie) [response]

### Trafic légitime / Navigation normale (règles : aucune)
- étape 1 : Attaquant → Proxy Nginx (navigation normale) [traffic]
- étape 2 : Proxy Nginx → DVWA (relais) [traffic]
- étape 2 : Proxy Nginx → CrowdSec (lue, aucune alerte) [visibility]
- étape 2 : Proxy Nginx → Agent proxy (lu : le POST de connexion produit la règle 100100 (niveau 5), aucune réponse) [visibility]
- étape 3 : Agent proxy → Wazuh (règle 100100 (niveau 5)) [visibility]

---
## Connexions des workflows n8n (noms des nœuds seulement)

### soc-ai-triage (response/n8n/soc-ai-triage.json)
- Webhook ai-triage → [["Normaliser l'alerte"]]
- Préparer et anonymiser → [["Plafond d'appels"]]
- Plafond d'appels → [['Plafond atteint ?']]
- Plafond atteint ? → [['Garde-fous'], ['Construire requête Gemini']]
- Construire requête Gemini → [['Appel Gemini']]
- Appel Gemini → [['Décider repli']]
- Garde-fous → [['Aiguiller la décision']]
- Aiguiller la décision → [["Action : bloquer l'IP"], ['Action : escalader à un analyste'], ['Action : classer en faux positif'], ['Appel isolator']]
- Action : bloquer l'IP → [['Journal des décisions']]
- Action : escalader à un analyste → [['Journal des décisions']]
- Action : classer en faux positif → [['Journal des décisions']]
- Action : isoler le serveur → [['Journal des décisions']]
- Webhook ai-decisions → [['Lire le journal']]
- Normaliser l'alerte → [['Enrichir CTI']]
- Journal des décisions → [['Préparer alerte TheHive']]
- Préparer alerte TheHive → [['Créer alerte TheHive']]
- Créer alerte TheHive → [['Résultat TheHive']]
- Appel isolator → [['Action : isoler le serveur']]
- Enrichir CTI → [['Ajouter fait CTI']]
- Ajouter fait CTI → [['Préparer et anonymiser']]
- Gemini a échoué ? → [['Appel Haiku'], ['Garde-fous']]
- Appel Haiku → [['Convertir Haiku']]
- Convertir Haiku → [['Garde-fous']]
- Décider repli → [['Gemini a échoué ?']]

### SOC - Blacklist IP (response/n8n/soc-blacklist-ip.json)
- Webhook Wazuh → [['Normaliser Wazuh']]
- Webhook CrowdSec → [['Normaliser CrowdSec']]
- Normaliser Wazuh → [['Bloquer IP']]
- Normaliser CrowdSec → [['Bloquer IP']]
- Bloquer IP → [['Résultat blocage']]
- Résultat blocage → [['Triage IA']]
