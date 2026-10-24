#!/usr/bin/env bash
# Jeton partagé des webhooks n8n (en-tête X-SOC-Token). Idempotent. Les fichiers générés sont ignorés par Git.
set -euo pipefail
cd "$(dirname "$0")/.."
ENV=infra/.env
grep -q '^N8N_WEBHOOK_TOKEN=' "$ENV" 2>/dev/null || { umask 077; echo "N8N_WEBHOOK_TOKEN=$(openssl rand -hex 32)" >> "$ENV"; echo "jeton webhook créé"; }
TOKEN=$(grep '^N8N_WEBHOOK_TOKEN=' "$ENV" | cut -d= -f2-)
umask 077
[ -f infra/wazuh/n8n-token ] || { printf '%s' "$TOKEN" > infra/wazuh/n8n-token; echo "créé infra/wazuh/n8n-token"; }
[ -f infra/crowdsec/http-n8n.yaml ] || { sed "s/__N8N_WEBHOOK_TOKEN__/$TOKEN/" infra/crowdsec/http-n8n.yaml.example > infra/crowdsec/http-n8n.yaml; echo "créé infra/crowdsec/http-n8n.yaml"; }
