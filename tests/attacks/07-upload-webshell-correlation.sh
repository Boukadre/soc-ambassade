#!/usr/bin/env bash
# Corrélation WAF/proxy + FIM : upload vu par le proxy (règle 100102) puis fichier PHP créé (règle 100200)
# -> blocage de l'IP de l'uploadeur + isolation du serveur. MITRE ATT&CK : T1190 puis T1505.003
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali et isole dvwa, puis restaure. À lancer depuis la racine du dépôt (hôte).
set -u
[ "$(docker inspect -f '{{.State.Running}}' kali 2>/dev/null)" = "true" ] || { echo "kali non démarré : docker compose -f infra/docker-compose.yml --profile attack up -d kali"; exit 2; }
KALI_IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "soc-edge-net").IPAddress}}' kali)
FILE=/var/www/html/hackable/uploads/webshell-corr-$(date +%s).php

release() {
  docker exec -e B='{"target":"dvwa","action":"release"}' isolator sh -c \
    'curl -s -m 20 -X POST -H "X-SOC-Token: $ISOLATOR_API_TOKEN" -H "Content-Type: application/json" --data "$B" http://127.0.0.1:9100/' >/dev/null
}
unblock() {
  docker exec proxy sh -c "grep -vxF '$KALI_IP 1;' /etc/nginx/blocklist.conf > /tmp/bl.new; cat /tmp/bl.new > /etc/nginx/blocklist.conf; nginx -s reload" >/dev/null 2>&1
}
cleanup() { release; sleep 3; docker exec dvwa rm -f "$FILE" 2>/dev/null; unblock; }
trap cleanup EXIT
# Après un changement de réseau de dvwa (isolation ou libération), l'agent met jusqu'à ~60 s à détecter la coupure puis à se
# reconnecter : les événements FIM créés pendant ce temps sont perdus. On attend donc un keepalive postérieur à la remise à zéro.
wait_agent_reconnect() {
  local aid t_ref ka
  aid=$(docker exec wazuh-wazuh.manager-1 /var/ossec/bin/agent_control -l | sed -n 's/.*ID: \([0-9]*\), Name: dvwa.*/\1/p')
  t_ref=$(date +%s)
  for i in $(seq 1 90); do
    ka=$(docker exec wazuh-wazuh.manager-1 /var/ossec/bin/agent_control -i "$aid" 2>/dev/null | awk '/Last keep alive/ {print $NF}')
    [ "${ka:-0}" -gt "$t_ref" ] && return 0
    sleep 1
  done
  echo "[!] agent dvwa non reconnecté après 90 s"; return 1
}
cleanup   # état propre au départ
wait_agent_reconnect || exit 1

docker exec kali curl -s -o /dev/null -X POST http://proxy/vulnerabilities/upload/ -F 'uploaded=@/etc/hostname'
sleep 3
T0=$(date +%s)
docker exec dvwa sh -c "echo '<?php /* demo SOC : fichier inoffensif */ ?>' > $FILE"
echo "[*] upload vu par le proxy puis fichier PHP créé à $(date -u +%T) UTC (IP uploadeur attendue : $KALI_IP)"

for i in $(seq 1 60); do
  nets=$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' dvwa)
  blocked=$(docker exec proxy grep -cxF "$KALI_IP 1;" /etc/nginx/blocklist.conf 2>/dev/null)
  if echo "$nets" | grep -q quarantine && ! echo "$nets" | grep -q app-net && [ "${blocked:-0}" -ge 1 ]; then
    echo "PASS : IP $KALI_IP bloquée et dvwa isolé en $(( $(date +%s) - T0 )) s"; exit 0
  fi
  sleep 1
done
echo "FAIL : blocage et isolation non constatés après 60 s"; exit 1
