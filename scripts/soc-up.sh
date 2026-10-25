#!/usr/bin/env bash
# Démarre toute la stack SOC dans le bon ordre, puis attend qu'elle soit prête.
set -euo pipefail
cd "$(dirname "$0")/.."; ROOT=$(pwd)
[ -f "$ROOT/.env" ] || { echo "ERREUR : .env absent (copier .env.example)"; exit 1; }

wait_running() {  # $1=conteneur $2=timeout(s)
  local t=0
  until [ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" = "true" ]; do
    sleep 2; t=$((t+2)); [ $t -ge "$2" ] && { echo "TIMEOUT : $1"; return 1; }
  done
}

echo "== Prérequis"
# Dossier écrit par CrowdSec (nobody:65534) et lu par l'agent Wazuh du proxy.
mkdir -p data/crowdsec-alerts
[ "$(stat -c %u data/crowdsec-alerts)" = 65534 ] && [ "$(stat -c %a data/crowdsec-alerts)" = 755 ] || sudo sh -c 'chown 65534:65534 data/crowdsec-alerts && chmod 755 data/crowdsec-alerts'
echo "== Réseaux";  ./scripts/create-networks.sh
echo "== Wazuh";    docker compose --env-file "$ROOT/.env" -f infra/wazuh/docker-compose.yml up -d
echo "== TheHive";  docker compose -f infra/thehive/docker-compose.yml up -d
echo "== Cœur";     docker compose -f infra/docker-compose.yml up -d

if [ "${1:-}" = "--attack" ]; then   # ./scripts/soc-up.sh --attack : démarre aussi Kali (profil attack)
  echo "== Kali"; docker compose -f infra/docker-compose.yml --profile attack up -d kali
fi
echo "== Attente des services"
for c in wazuh-wazuh.manager-1 thehive n8n proxy crowdsec dvwa isolator clamav; do
  wait_running "$c" 180 && echo "  OK $c"
done
echo "== Agents Wazuh (peuvent mettre ~60 s à se reconnecter)"
for i in $(seq 1 12); do
  n=$(docker exec wazuh-wazuh.manager-1 /var/ossec/bin/agent_control -l 2>/dev/null | grep -c 'Active' || true)
  [ "$n" -ge 3 ] && break; sleep 10   # 3 = manager + dvwa + proxy
done
docker exec wazuh-wazuh.manager-1 /var/ossec/bin/agent_control -l | grep -E 'ID:' || true
echo "== État"; docker ps --format 'table {{.Names}}\t{{.Status}}' | grep -v supabase
