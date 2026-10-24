#!/usr/bin/env bash
# Clé de lecture CrowdSec pour l'enrichissement CTI (bouncer soc-cti). Idempotent. Clé stockée dans infra/.env (ignoré par Git).
# Le credential n8n « CrowdSec CTI » (Header Auth, X-Api-Key) reste à créer à la main avec cette valeur.
set -euo pipefail
cd "$(dirname "$0")/.."
ENV=infra/.env
grep -q '^CROWDSEC_CTI_KEY=' "$ENV" 2>/dev/null && { echo "CTI : clé déjà présente"; exit 0; }
[ "$(docker inspect -f '{{.State.Running}}' crowdsec 2>/dev/null)" = true ] || { echo "CTI : crowdsec arrêté, relancer ce script après le démarrage"; exit 0; }
docker exec crowdsec cscli bouncers list -o raw | grep -q '^soc-cti,' && { echo "CTI : le bouncer soc-cti existe sans clé locale. Supprimer à la main (cscli bouncers delete soc-cti) puis relancer."; exit 0; }
umask 077
printf 'CROWDSEC_CTI_KEY=%s\n' "$(docker exec crowdsec cscli bouncers add soc-cti -o raw)" >> "$ENV"
echo "CTI : bouncer créé, clé dans $ENV"
