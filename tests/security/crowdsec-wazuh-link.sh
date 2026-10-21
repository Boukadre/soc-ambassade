#!/usr/bin/env bash
# Intégration CrowdSec -> Wazuh : une vraie attaque (injection de commandes, détectée par soc/http-cmdi-probing)
# doit produire une alerte Wazuh 100111 (plugin file de CrowdSec -> agent proxy -> règle), en plus de la voie n8n.
# Effets de bord (labo) : bloque l'IP de Kali puis la débloque ; crée une alerte TheHive.
# Le scénario a un blackhole de 1 min : espacer deux lancements d'au moins 1 min. À lancer depuis la racine du dépôt.
set -u
KALI_IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "soc-edge-net").IPAddress}}' kali)
cleanup() {
  docker exec proxy sh -c "grep -vxF '$KALI_IP 1;' /etc/nginx/blocklist.conf > /tmp/bl.new; cat /tmp/bl.new > /etc/nginx/blocklist.conf; nginx -s reload" >/dev/null 2>&1
  docker exec crowdsec cscli decisions delete --ip "$KALI_IP" >/dev/null 2>&1
}
trap cleanup EXIT
cleanup
T0=$(date -u +%s)
docker exec -i kali sh -s < tests/attacks/03b-cmdi-probing.sh >/dev/null 2>&1
echo "[*] attaque (injection de commandes) lancée depuis $KALI_IP à $(date -u +%T) UTC"

for i in $(seq 1 60); do
  last=$(docker exec wazuh-wazuh.manager-1 sh -c "grep '\"id\":\"100111\"' /var/ossec/logs/alerts/alerts.json | tail -1" | python3 -c "
import sys,json,datetime
l=sys.stdin.read().strip()
print(int(datetime.datetime.strptime(json.loads(l)['timestamp'],'%Y-%m-%dT%H:%M:%S.%f%z').timestamp()) if l else 0)")
  if [ "${last:-0}" -ge "$T0" ]; then echo "PASS : alerte CrowdSec visible dans Wazuh (règle 100111) en $(( $(date -u +%s) - T0 )) s"; exit 0; fi
  sleep 1
done
echo "FAIL : aucune alerte 100111 après 60 s"; exit 1
