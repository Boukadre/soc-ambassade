#!/usr/bin/env bash
# Audit en lecture seule du labo SOC : aucune modification, aucune attaque, aucun secret affiché.
cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 1
C(){ docker ps -a --format '{{.Names}}' | grep -m1 -E "$1"; }
S(){ printf '\n===== %s =====\n' "$*"; }
MGR=$(C 'wazuh.manager'); CS=$(C '^crowdsec$'); PX=$(C '^proxy$'); DV=$(C '^dvwa$')
N8N=$(C '^n8n'); CL=$(C 'clamav'); IS=$(C 'isolator')
echo "Audit SOC $(date -Is) | mgr=$MGR cs=$CS proxy=$PX dvwa=$DV n8n=$N8N clamav=$CL isolator=$IS"

S "1. Git"
git describe --tags --always --dirty; git log --oneline -5
git status --short | head -30
echo "Commits avec mention IA (attendu 0) : $(git log --all --format=%B | grep -ciE 'co-authored|claude')"
echo "-- Fichiers sensibles suivis par Git (attendu : vide)"
git ls-files | grep -E '\.deb$|\.pyc$|__pycache__|cassandra/|elasticsearch/|secret\.conf|\.env$|internal_users|ssl_certs' | head -20
echo "-- Statut .gitignore"
for p in infra/thehive/cassandra infra/thehive/elasticsearch infra/thehive/thehive/config/secret.conf infra/dvwa/cache infra/nginx/cache data tests/ai/__pycache__; do
  git check-ignore -q "$p" && echo "ignoré     : $p" || echo "NON IGNORÉ : $p"; done
echo "-- Fichiers suivis contenant un motif de secret (noms seulement)"
git ls-files -z | xargs -0 grep -lIiE '(api[_-]?key|x-soc-token|password|secret)[^:=]{0,4}[:=][[:space:]"]*[A-Za-z0-9_/+=-]{16,}' 2>/dev/null | head -20

S "2. Docker"
docker version --format 'Docker {{.Server.Version}}'; docker compose version
docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
for c in $(docker ps -a --format '{{.Names}}'); do
  printf '%-34s restart=%-15s health=%s\n' "$c" "$(docker inspect -f '{{.HostConfig.RestartPolicy.Name}}' "$c")" \
  "$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}}' "$c")"; done
for n in soc-edge-net soc-app-net soc-quarantine-net; do
  echo "-- $n (internal=$(docker network inspect -f '{{.Internal}}' "$n" 2>&1))"
  docker network inspect "$n" -f '{{range .Containers}}{{.Name}} {{.IPv4Address}}{{"\n"}}{{end}}' 2>&1; done
free -h; docker stats --no-stream --format 'table {{.Name}}\t{{.MemUsage}}\t{{.CPUPerc}}'

S "3. Wazuh"
docker exec "$MGR" /var/ossec/bin/agent_control -l
docker exec "$MGR" /var/ossec/bin/wazuh-analysisd -t && echo "analysisd -t : OK"
docker exec "$MGR" /var/ossec/bin/wazuh-control status
echo "Règles dépôt : $(grep -oE 'rule id="[0-9]+"' infra/wazuh/custom/local_rules.xml | grep -oE '[0-9]+' | tr '\n' ' ')"
echo "Règles live  : $(docker exec "$MGR" grep -oE 'rule id="[0-9]+"' /var/ossec/etc/rules/local_rules.xml | grep -oE '[0-9]+' | tr '\n' ' ')"
docker exec "$MGR" cat /var/ossec/etc/rules/local_rules.xml | diff -q - infra/wazuh/custom/local_rules.xml && echo "local_rules : dépôt = live"
echo "-- Active Response live / dépôt"
docker exec "$MGR" grep -A8 '<active-response>' /var/ossec/etc/ossec.conf | grep -E 'command|rules_id|location'
grep -A8 '<active-response>' infra/wazuh/config/wazuh_cluster/wazuh_manager.conf | grep -E 'command|rules_id|location'
docker exec "$MGR" ls -l /var/ossec/active-response/bin/n8n-webhook.sh
echo "-- Alertes custom aujourd'hui (nombre par règle)"
docker exec "$MGR" sh -c 'grep -oE "\"id\":\"100[12][0-9]{2}\"" /var/ossec/logs/alerts/alerts.json | sort | uniq -c'

S "4. CrowdSec"
docker exec "$CS" cscli version 2>&1 | head -3
docker exec "$CS" cscli scenarios list; docker exec "$CS" cscli parsers list
docker exec "$CS" cscli appsec-configs list; docker exec "$CS" cscli appsec-rules list 2>&1 | head -15
docker exec "$CS" cscli bouncers list; docker exec "$CS" cscli decisions list
docker exec "$CS" cscli alerts list -l 10
docker exec "$CS" cscli metrics 2>&1 | head -60
echo "-- Scénario SQLi (A4)"; cat infra/crowdsec/scenarios/soc-http-sqli-probing.yaml
echo "-- Parseur Nginx JSON"; cat infra/crowdsec/soc-nginx-json.yaml
echo "-- Acquisition"; cat infra/crowdsec/acquis.yaml

S "5. Proxy Nginx"
docker exec "$PX" nginx -t
docker exec "$PX" nginx -T 2>/dev/null | grep -nE 'listen|ssl_|timeout|limit_req|limit_conn|add_header|server_tokens|blocklist|proxy_pass'
docker port "$PX"
echo "IP bloquées : $(grep -c ' 1;' infra/nginx/blocklist.conf)"; cat infra/nginx/blocklist.conf
P=$(docker port "$PX" 80/tcp 2>/dev/null | head -1)
[ -n "$P" ] && echo "-- En-têtes HTTP (base A11)" && curl -sI "http://$P/login.php" | head -15
tail -n 3 data/nginx-logs/access.json

S "6. DVWA / isolation / ClamAV / n8n"
echo "Réseaux DVWA (attendu soc-app-net) : $(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$DV")"
docker exec "$DV" sh -c 'apache2 -v 2>/dev/null | head -1; php -v | head -1; cat /etc/debian_version'
docker logs --tail 5 "$IS" 2>&1 | cut -c1-200
docker exec "$CL" sh -c 'clamd --version 2>/dev/null || clamscan --version'
docker exec "$N8N" n8n --version; docker exec "$N8N" n8n list:workflow 2>&1 | tail -8

S "7. Dépôt"
ls tests/attacks tests/security tests/lib
echo "Captures : $(ls docs/screenshots | wc -l), dernières : $(ls docs/screenshots | sort -V | tail -2 | tr '\n' ' ')"
ls -d docs/adr docs/diagrams/prompts 2>&1
for f in response/n8n/*.json; do python3 -m json.tool "$f" >/dev/null && echo "JSON OK : $f"; done
echo "100205 dans le triage n8n : $(grep -c 100205 response/n8n/soc-ai-triage.json) occurrence(s)"
command -v shellcheck >/dev/null && shellcheck -S warning scripts/*.sh tests/attacks/*.sh tests/lib/*.sh infra/*/*.sh 2>&1 | tail -15 || echo "shellcheck absent"
head -25 CHANGELOG.md
echo; echo "Fin de l'audit $(date -Is)"
