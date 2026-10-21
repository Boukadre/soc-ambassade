#!/usr/bin/env bash
# Arrête proprement la stack. Conteneurs conservés mais STOPPÉS :
# avec "restart: unless-stopped", ils ne redémarreront PAS au prochain boot.
set -euo pipefail
cd "$(dirname "$0")/.."; ROOT=$(pwd)
docker compose -f infra/thehive/docker-compose.yml stop
docker compose -f infra/docker-compose.yml stop
docker compose --env-file "$ROOT/.env" -f infra/wazuh/docker-compose.yml stop
echo "SOC arrêté. Relancer : ./scripts/soc-up.sh"
