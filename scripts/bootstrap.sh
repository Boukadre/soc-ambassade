#!/usr/bin/env bash
# Prépare un clone neuf : fichiers locaux non versionnés (secret de l'API de blocage, état d'exécution).
# Idempotent : ne modifie rien d'existant.
set -euo pipefail
cd "$(dirname "$0")/.."
ENV=infra/.env
if [ ! -f "$ENV" ]; then
  umask 077
  { echo "BLOCK_API_TOKEN=$(openssl rand -hex 32)"
    echo "ISOLATOR_API_TOKEN=$(openssl rand -hex 32)"
    echo "NEVER_BLOCK=172.17.0.1 172.18.0.1 172.19.0.1   # à adapter : docker network inspect"; } > "$ENV"
  echo "créé $ENV (jeton généré)"
fi
[ -f infra/nginx/blocklist.conf ] || { : > infra/nginx/blocklist.conf; echo "créé infra/nginx/blocklist.conf"; }
IU=infra/wazuh/config/wazuh_indexer/internal_users.yml
if [ ! -f "$IU" ]; then
  cp "$IU.example" "$IU"
  echo "créé $IU (hachés PAR DÉFAUT : changer les mots de passe, voir infra/wazuh/README.md)"
fi
./scripts/gen-tls.sh
./scripts/gen-webhook-token.sh
./scripts/gen-cti-bouncer.sh
echo "bootstrap OK"
